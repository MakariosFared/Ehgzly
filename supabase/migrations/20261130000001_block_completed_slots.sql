-- ============================================================================
-- Ehgzly (احجزلي) - Keep Completed Slots Locked
-- Only `cancelled` bookings should free a time slot for re-booking.
-- Active (`pending`, `confirmed`) AND `completed` bookings all keep the slot locked.
-- ============================================================================

drop index if exists public.idx_bookings_unique_active_slot;

create unique index idx_bookings_unique_active_slot
  on public.bookings (venue_id, booking_date, start_hour)
  where status <> 'cancelled';
