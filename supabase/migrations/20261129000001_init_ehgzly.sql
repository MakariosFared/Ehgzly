-- ============================================================================
-- Ehgzly (احجزلي) - Initial Schema, Concurrency-Safe Booking Engine & Seed Data
-- Target: Supabase (PostgreSQL 15+)
-- ============================================================================

-- 1. VENUES TABLE
create table if not exists public.venues (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null check (category in ('football_5v5', 'padel')),
  description text not null,
  location text not null,
  image_url text,
  price_per_hour numeric(10, 2) not null check (price_per_hour > 0),
  open_hour smallint not null default 18 check (open_hour >= 0 and open_hour < 24),
  close_hour smallint not null default 24 check (close_hour > open_hour and close_hour <= 24),
  amenities text[] not null default '{}',
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

comment on table public.venues is 'Sports venues available for hourly booking (5-a-side football pitches & padel courts).';

-- 2. BOOKINGS TABLE (Single Source of Truth for App & Manual Bookings)
create table if not exists public.bookings (
  id uuid primary key default gen_random_uuid(),
  venue_id uuid not null references public.venues(id) on delete restrict,
  booking_date date not null,
  start_hour smallint not null check (start_hour >= 0 and start_hour < 24),
  end_hour smallint not null generated always as (start_hour + 1) stored,
  customer_name text not null check (char_length(trim(customer_name)) >= 2),
  customer_phone text not null check (char_length(trim(customer_phone)) >= 8),
  client_token text,
  source text not null default 'app' check (source in ('app', 'manual')),
  status text not null default 'pending' check (status in ('pending', 'confirmed', 'cancelled', 'completed')),
  total_price numeric(10, 2) not null check (total_price >= 0),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.bookings is 'Single source of truth for both customer app bookings and owner manual bookings.';

-- 3. CORE CONCURRENCY GUARD (Partial Unique Index)
-- Guarantees at the PostgreSQL B-Tree level that NO TWO active bookings
-- (pending or confirmed) can ever occupy the same (venue_id, booking_date, start_hour).
-- Cancelled bookings do not block the slot, automatically freeing it for new requests.
create unique index if not exists idx_bookings_unique_active_slot
  on public.bookings (venue_id, booking_date, start_hour)
  where status in ('pending', 'confirmed');

-- Supporting query indexes
create index if not exists idx_bookings_venue_date
  on public.bookings (venue_id, booking_date);

create index if not exists idx_bookings_client_token
  on public.bookings (client_token, created_at desc)
  where client_token is not null;

create index if not exists idx_bookings_status_created
  on public.bookings (status, created_at desc);

-- 4. AUTO-UPDATE `updated_at` TRIGGER
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_bookings_set_updated_at on public.bookings;
create trigger trg_bookings_set_updated_at
  before update on public.bookings
  for each row
  execute function public.set_updated_at();

-- 5. ATOMIC RPC: CREATE BOOKING (Server-Side Validation + Race-Condition Proof)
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
declare
  v_venue public.venues%rowtype;
  v_booking public.bookings%rowtype;
  v_today_cairo date;
  v_initial_status text;
  v_clean_name text;
  v_clean_phone text;
begin
  -- Sanitize inputs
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

  -- Verify venue exists and is active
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

  -- Validate date is not in the past (Africa/Cairo local date)
  v_today_cairo := (now() at time zone 'Africa/Cairo')::date;
  if p_booking_date < v_today_cairo then
    return jsonb_build_object(
      'success', false,
      'error_code', 'PAST_DATE',
      'message', 'لا يمكن الحجز في تاريخ سابق.'
    );
  end if;

  -- Validate requested hour is within venue operating hours
  if p_start_hour < v_venue.open_hour or p_start_hour >= v_venue.close_hour then
    return jsonb_build_object(
      'success', false,
      'error_code', 'OUTSIDE_OPERATING_HOURS',
      'message', 'الموعد المختار خارج ساعات عمل الملعب.'
    );
  end if;

  -- Manual bookings added by the owner are immediately confirmed;
  -- Customer app requests start as pending until owner confirms.
  v_initial_status := case when p_source = 'manual' then 'confirmed' else 'pending' end;

  -- Atomic insert guarded by idx_bookings_unique_active_slot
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
    p_start_hour,
    v_clean_name,
    v_clean_phone,
    nullif(trim(coalesce(p_client_token, '')), ''),
    p_source,
    v_initial_status,
    v_venue.price_per_hour,
    nullif(trim(coalesce(p_notes, '')), '')
  )
  returning * into v_booking;

  return jsonb_build_object(
    'success', true,
    'booking', to_jsonb(v_booking)
  );

exception
  when unique_violation then
    return jsonb_build_object(
      'success', false,
      'error_code', 'SLOT_ALREADY_BOOKED',
      'message', 'عذراً، هذا الموعد محجوز بالفعل أو تم حجزه للتو. يرجى اختيار موعد آخر.'
    );
end;
$$;

-- 6. ATOMIC RPC: UPDATE BOOKING STATUS (Enforces Valid State Machine Transitions)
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

  -- Lock row inside transaction to prevent concurrent status races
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

  -- Enforce strict state transitions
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
  when unique_violation then
    return jsonb_build_object(
      'success', false,
      'error_code', 'SLOT_ALREADY_BOOKED',
      'message', 'تعذر تحديث الحالة لأن الموعد محجوز بالفعل.'
    );
end;
$$;

-- 7. ROW-LEVEL SECURITY (RLS)
-- All writes are restricted to the validated SECURITY DEFINER RPC functions above.
alter table public.venues enable row level security;
alter table public.bookings enable row level security;

drop policy if exists "Public can view active venues" on public.venues;
create policy "Public can view active venues"
  on public.venues
  for select
  to anon, authenticated
  using (is_active = true);

drop policy if exists "Public can view bookings for availability and demo modes" on public.bookings;
create policy "Public can view bookings for availability and demo modes"
  on public.bookings
  for select
  to anon, authenticated
  using (true);

-- Grant RPC execution to anon & authenticated roles
grant execute on function public.create_booking(uuid, date, smallint, text, text, text, text, text) to anon, authenticated;
grant execute on function public.update_booking_status(uuid, text) to anon, authenticated;

-- 8. REALTIME PUBLICATION
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'bookings'
  ) then
    alter publication supabase_realtime add table public.bookings;
  end if;
end $$;

-- 9. SEED DATA: 3 DEMO VENUES (2x 5-a-side Football + 1x Padel)
insert into public.venues (id, name, category, description, location, image_url, price_per_hour, open_hour, close_hour, amenities)
values
  (
    '11111111-1111-4111-8111-111111111101',
    'ملعب النجوم الخماسي',
    'football_5v5',
    'ملعب خماسي بنجيل صناعي تركي معتمد وإضاءة ليلية LED قوية، مناسب للمباريات الودية والبطولات اليومية.',
    'مدينة نصر، القاهرة',
    'https://images.unsplash.com/photo-1575361204480-aadea25e6e68?auto=format&fit=crop&w=1000&q=80',
    350.00,
    18,
    24,
    array['إضاءة LED ليلية', 'نجيل صناعي تركي', 'غرف تغيير ملابس', 'كافتيريا']
  ),
  (
    '11111111-1111-4111-8111-111111111102',
    'ملعب الأبطال الخماسي',
    'football_5v5',
    'ملعب خماسي حديث بأرضية مريحة للمفاصل مع كرات ومرايل مجانية وموقف سيارات خاص للزوار.',
    'التجمع الخامس، القاهرة الجديدة',
    'https://images.unsplash.com/photo-1529900748604-07564a03e7a6?auto=format&fit=crop&w=1000&q=80',
    400.00,
    18,
    24,
    array['كرات ومرايل مجانية', 'موقف سيارات خاص', 'منطقة جلوس للمشجعين', 'مياه مبردة']
  ),
  (
    '11111111-1111-4111-8111-111111111103',
    'بادل أرينا كلوب',
    'padel',
    'ملعب بادل بانورامي زجاجي بمواصفات دولية وأرضية زرقاء احترافية، مع إمكانية استئجار المضارب والكرات.',
    'الشيخ زايد، الجيزة',
    'https://images.unsplash.com/photo-1622279457486-62dcc4a431d6?auto=format&fit=crop&w=1000&q=80',
    500.00,
    18,
    24,
    array['زجاج بانورامي دولي', 'مضارب وكرات متوفرة', 'إضاءة احترافية', 'كافيه واستراحة']
  )
on conflict (id) do nothing;
