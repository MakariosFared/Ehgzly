import '../entities/booking.dart';

class CreateBookingParams {
  const CreateBookingParams({
    required this.venueId,
    required this.bookingDate,
    required this.startHour,
    int? endHour,
    required this.customerName,
    required this.customerPhone,
    this.source = BookingSource.app,
    this.clientToken,
    this.notes,
  }) : endHour = endHour ?? (startHour + 1);

  final String venueId;
  final DateTime bookingDate;
  final int startHour;
  final int endHour;
  final String customerName;
  final String customerPhone;
  final BookingSource source;
  final String? clientToken;
  final String? notes;

  int get durationHours => endHour - startHour;
}

/// Callback signature for unsubscribing from realtime booking changes.
typedef UnsubscribeCallback = Future<void> Function();

abstract interface class BookingRepository {
  /// Returns active (`pending` or `confirmed`) bookings for a venue on a date.
  Future<List<Booking>> getActiveBookingsForVenueDate({
    required String venueId,
    required DateTime date,
  });

  /// Returns active (`pending` or `confirmed`) bookings across all venues on a date.
  Future<List<Booking>> getActiveBookingsForDate(DateTime date);

  /// Returns all bookings belonging to the current device's [clientToken].
  Future<List<Booking>> getClientBookings(String clientToken);

  /// Returns all bookings for the owner dashboard with optional filters.
  Future<List<Booking>> getOwnerBookings({
    String? venueId,
    BookingStatus? status,
  });

  /// Calls the atomic PostgreSQL `create_booking` RPC (race-condition safe).
  Future<Booking> createBooking(CreateBookingParams params);

  /// Calls the atomic PostgreSQL `create_booking_range` RPC for single-row multi-hour bookings.
  Future<Booking> createBookingRange(CreateBookingParams params);

  /// Calls the atomic PostgreSQL `update_booking_status` RPC (`FOR UPDATE`).
  Future<Booking> updateBookingStatus({
    required String bookingId,
    required BookingStatus newStatus,
  });

  /// Subscribes to realtime `bookings` table changes and returns an unsubscribe handle.
  UnsubscribeCallback subscribeToBookings({
    required String channelName,
    required void Function() onChanged,
  });
}
