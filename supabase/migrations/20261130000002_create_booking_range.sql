-- ============================================================================
-- Ehgzly (احجزلي) - Atomic Multi-Hour Range Booking RPC
-- Allows booking a custom contiguous time range (e.g., 8:00 PM -> 10:00 PM)
-- inside a SINGLE atomic PostgreSQL subtransaction. If ANY hour in the range
-- conflicts with an existing active/completed booking, ALL hours roll back.
-- ============================================================================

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
  v_bookings jsonb := '[]'::jsonb;
  v_today_cairo date;
  v_initial_status text;
  v_clean_name text;
  v_clean_phone text;
  v_hour smallint;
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

  v_initial_status := case when p_source = 'manual' then 'confirmed' else 'pending' end;

  -- Atomic subtransaction: inserting every hour in [p_start_hour, p_end_hour).
  -- If ANY hour violates idx_bookings_unique_active_slot, PostgreSQL rolls back
  -- every insert made in this block automatically.
  begin
    for v_hour in p_start_hour .. (p_end_hour - 1) loop
      insert into public.bookings (
        venue_id,
        booking_date,
        start_hour,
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
        v_hour,
        v_clean_name,
        v_clean_phone,
        nullif(trim(coalesce(p_client_token, '')), ''),
        p_source,
        v_initial_status,
        v_venue.price_per_hour,
        nullif(trim(coalesce(p_notes, '')), '')
      )
      returning * into v_booking;

      v_bookings := v_bookings || jsonb_build_array(to_jsonb(v_booking));
    end loop;
  exception
    when unique_violation then
      return jsonb_build_object(
        'success', false,
        'error_code', 'SLOT_ALREADY_BOOKED',
        'message', 'عذراً، أحد المواعيد في الفترة المختارة محجوز بالفعل أو تم حجزه للتو. يرجى اختيار فترة أخرى.'
      );
  end;

  return jsonb_build_object(
    'success', true,
    'bookings', v_bookings
  );
end;
$$;

grant execute on function public.create_booking_range(uuid, date, smallint, smallint, text, text, text, text, text) to anon, authenticated;
