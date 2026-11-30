-- ============================================================================
-- Ehgzly (احجزلي) - Single-Row Multi-Hour Bookings with PostgreSQL GiST Exclusion
--
-- Instead of splitting a multi-hour booking (e.g., 8:00 PM -> 10:00 PM) into
-- multiple 1-hour rows, each booking is stored as ONE single row with
-- (start_hour, end_hour) and total_price = price_per_hour * (end_hour - start_hour).
--
-- Concurrency & overlap prevention is mathematically guaranteed at the
-- PostgreSQL engine level using an EXCLUDE USING gist constraint on
-- int4range(start_hour, end_hour, '[)') WHERE (status <> 'cancelled').
-- ============================================================================

create extension if not exists btree_gist;

-- 1. Drop old constraints/indexes idempotently
alter table public.bookings
  drop constraint if exists excl_bookings_no_overlapping_slots;

drop index if exists public.idx_bookings_unique_active_slot;

-- 2. Convert `end_hour` from generated column to regular editable column (idempotent)
do $$
begin
  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'bookings'
      and column_name = 'end_hour'
      and is_generated = 'ALWAYS'
  ) then
    alter table public.bookings drop column end_hour;
    alter table public.bookings add column end_hour smallint;
    update public.bookings set end_hour = start_hour + 1 where end_hour is null;
    alter table public.bookings alter column end_hour set not null;
  end if;
end $$;

alter table public.bookings
  drop constraint if exists chk_bookings_valid_hour_range;

alter table public.bookings
  add constraint chk_bookings_valid_hour_range
  check (end_hour > start_hour and end_hour <= 24);

-- 3. Add PostgreSQL Range Exclusion Constraint (Race-Condition Proof for 1h & Multi-Hour)
-- Half-open range '[)' means 20..22 and 22..23 do NOT overlap, while 20..22 and 21..22 DO overlap.
alter table public.bookings
  drop constraint if exists excl_bookings_no_overlapping_slots;

alter table public.bookings
  add constraint excl_bookings_no_overlapping_slots
  exclude using gist (
    venue_id with =,
    booking_date with =,
    int4range(start_hour, end_hour, '[)') with &&
  )
  where (status <> 'cancelled');

-- 4. Update `create_booking_range` to insert ONE single row for the entire range
create or replace function public.create_booking_range(
  p_venue_id uuid,
  p_booking_date date,
  p_start_hour smallint,
  p_end_hour smallint,
  p_customer_name text,
  p_customer_phone text,
  p_source text default 'app',
  p_client_token text default null,
  p_notes text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_venue public.venues%rowtype;
  v_booking public.bookings%rowtype;
  v_today_cairo date;
  v_initial_status text;
  v_clean_name text;
  v_clean_phone text;
  v_duration smallint;
begin
  v_clean_name := trim(coalesce(p_customer_name, ''));
  v_clean_phone := trim(coalesce(p_customer_phone, ''));

  if char_length(v_clean_name) < 2 then
    return jsonb_build_object(
      'success', false,
      'error_code', 'INVALID_CUSTOMER_NAME',
      'message', 'يرجى إدخال اسم صحيح لا يقل عن حرفين.'
    );
  end if;

  if char_length(v_clean_phone) < 8 then
    return jsonb_build_object(
      'success', false,
      'error_code', 'INVALID_CUSTOMER_PHONE',
      'message', 'يرجى إدخال رقم هاتف صحيح.'
    );
  end if;

  if p_source not in ('app', 'manual') then
    return jsonb_build_object(
      'success', false,
      'error_code', 'INVALID_SOURCE',
      'message', 'مصدر الحجز غير صالح.'
    );
  end if;

  select *
  into v_venue
  from public.venues
  where id = p_venue_id
    and is_active = true;

  if not found then
    return jsonb_build_object(
      'success', false,
      'error_code', 'VENUE_NOT_FOUND',
      'message', 'الملعب غير موجود أو غير متاح حالياً.'
    );
  end if;

  v_today_cairo := (now() at time zone 'Africa/Cairo')::date;
  if p_booking_date < v_today_cairo then
    return jsonb_build_object(
      'success', false,
      'error_code', 'PAST_DATE',
      'message', 'لا يمكن الحجز في تاريخ سابق.'
    );
  end if;

  if p_end_hour <= p_start_hour
     or p_start_hour < v_venue.open_hour
     or p_end_hour > v_venue.close_hour then
    return jsonb_build_object(
      'success', false,
      'error_code', 'OUTSIDE_OPERATING_HOURS',
      'message', 'الفترة المختارة غير صالحة أو خارج ساعات عمل الملعب.'
    );
  end if;

  v_duration := p_end_hour - p_start_hour;
  v_initial_status := case when p_source = 'manual' then 'confirmed' else 'pending' end;

  -- Serialize concurrent inserts for the same (venue, date) within this transaction
  -- so GiST exclusion checks never deadlock (40P01) under identical-millisecond races.
  perform pg_advisory_xact_lock(
    hashtext(p_venue_id::text || ':' || p_booking_date::text)
  );

  insert into public.bookings (
    venue_id,
    booking_date,
    start_hour,
    end_hour,
    customer_name,
    customer_phone,
    client_token,
    source,
    status,
    total_price,
    notes
  )
  values (
    p_venue_id,
    p_booking_date,
    p_start_hour,
    p_end_hour,
    v_clean_name,
    v_clean_phone,
    nullif(trim(coalesce(p_client_token, '')), ''),
    p_source,
    v_initial_status,
    v_venue.price_per_hour * v_duration,
    nullif(trim(coalesce(p_notes, '')), '')
  )
  returning * into v_booking;

  return jsonb_build_object(
    'success', true,
    'booking', to_jsonb(v_booking)
  );

exception
  when unique_violation or exclusion_violation or deadlock_detected then
    return jsonb_build_object(
      'success', false,
      'error_code', 'SLOT_ALREADY_BOOKED',
      'message', 'عذراً، هذا الموعد أو جزء من الفترة المختارة محجوز بالفعل أو تم حجزه للتو. يرجى اختيار موعد آخر.'
    );
end;
$$;

-- 5. Keep `create_booking` (1-hour RPC) delegating cleanly to `create_booking_range`
create or replace function public.create_booking(
  p_venue_id uuid,
  p_booking_date date,
  p_start_hour smallint,
  p_customer_name text,
  p_customer_phone text,
  p_source text default 'app',
  p_client_token text default null,
  p_notes text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  return public.create_booking_range(
    p_venue_id := p_venue_id,
    p_booking_date := p_booking_date,
    p_start_hour := p_start_hour,
    p_end_hour := (p_start_hour + 1)::smallint,
    p_customer_name := p_customer_name,
    p_customer_phone := p_customer_phone,
    p_source := p_source,
    p_client_token := p_client_token,
    p_notes := p_notes
  );
end;
$$;

-- 6. Update `update_booking_status` to catch `exclusion_violation` as well
create or replace function public.update_booking_status(
  p_booking_id uuid,
  p_new_status text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_booking public.bookings%rowtype;
begin
  if p_new_status not in ('confirmed', 'cancelled', 'completed') then
    return jsonb_build_object(
      'success', false,
      'error_code', 'INVALID_STATUS',
      'message', 'حالة الحجز المطلوبة غير صالحة.'
    );
  end if;

  select *
  into v_booking
  from public.bookings
  where id = p_booking_id
  for update;

  if not found then
    return jsonb_build_object(
      'success', false,
      'error_code', 'BOOKING_NOT_FOUND',
      'message', 'الحجز غير موجود.'
    );
  end if;

  if v_booking.status = p_new_status then
    return jsonb_build_object(
      'success', true,
      'booking', to_jsonb(v_booking)
    );
  end if;

  if v_booking.status in ('cancelled', 'completed') then
    return jsonb_build_object(
      'success', false,
      'error_code', 'INVALID_TRANSITION',
      'message', 'لا يمكن تعديل حالة حجز ملغي أو مكتمل.'
    );
  end if;

  if v_booking.status = 'pending' and p_new_status = 'completed' then
    return jsonb_build_object(
      'success', false,
      'error_code', 'INVALID_TRANSITION',
      'message', 'يجب تأكيد الحجز أولاً قبل تحويله لمكتمل.'
    );
  end if;

  update public.bookings
  set status = p_new_status
  where id = p_booking_id
  returning * into v_booking;

  return jsonb_build_object(
    'success', true,
    'booking', to_jsonb(v_booking)
  );

exception
  when unique_violation or exclusion_violation or deadlock_detected then
    return jsonb_build_object(
      'success', false,
      'error_code', 'SLOT_ALREADY_BOOKED',
      'message', 'تعذر تحديث الحالة لأن الموعد محجوز بالفعل.'
    );
end;
$$;
