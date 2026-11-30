import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/booking.dart';
import '../../domain/repositories/booking_repository.dart';
import '../models/booking_model.dart';

class BookingRepositoryImpl implements BookingRepository {
  BookingRepositoryImpl(this._client);

  final SupabaseClient _client;

  static const String _selectWithVenue =
      'id, venue_id, booking_date, start_hour, end_hour, customer_name, customer_phone, '
      'client_token, source, status, total_price, notes, created_at, updated_at, '
      'venue:venues(id, name, location)';

  @override
  Future<List<Booking>> getActiveBookingsForVenueDate({
    required String venueId,
    required DateTime date,
  }) async {
    try {
      final response = await _client
          .from('bookings')
          .select(_selectWithVenue)
          .eq('venue_id', venueId)
          .eq('booking_date', AppFormatters.toIsoDate(date))
          .neq('status', 'cancelled')
          .order('start_hour', ascending: true);

      final list = response as List<dynamic>;
      return list
          .map((item) => BookingModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  @override
  Future<List<Booking>> getActiveBookingsForDate(DateTime date) async {
    try {
      final response = await _client
          .from('bookings')
          .select(_selectWithVenue)
          .eq('booking_date', AppFormatters.toIsoDate(date))
          .neq('status', 'cancelled');

      final list = response as List<dynamic>;
      return list
          .map((item) => BookingModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  @override
  Future<List<Booking>> getClientBookings(String clientToken) async {
    try {
      final response = await _client
          .from('bookings')
          .select(_selectWithVenue)
          .eq('client_token', clientToken)
          .order('created_at', ascending: false)
          .limit(50);

      final list = response as List<dynamic>;
      return list
          .map((item) => BookingModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  @override
  Future<List<Booking>> getOwnerBookings({
    String? venueId,
    BookingStatus? status,
  }) async {
    try {
      var query = _client.from('bookings').select(_selectWithVenue);

      if (venueId != null && venueId.isNotEmpty) {
        query = query.eq('venue_id', venueId);
      }
      if (status != null) {
        query = query.eq('status', status.dbValue);
      }

      final response = await query
          .order('created_at', ascending: false)
          .limit(100);

      final list = response as List<dynamic>;
      return list
          .map((item) => BookingModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  @override
  Future<Booking> createBooking(CreateBookingParams params) async {
    try {
      final raw = await _client.rpc(
        'create_booking',
        params: {
          'p_venue_id': params.venueId,
          'p_booking_date': AppFormatters.toIsoDate(params.bookingDate),
          'p_start_hour': params.startHour,
          'p_customer_name': params.customerName.trim(),
          'p_customer_phone': params.customerPhone.trim(),
          'p_source': params.source.dbValue,
          'p_client_token': params.clientToken,
          'p_notes': params.notes?.trim(),
        },
      );

      final map = Map<String, dynamic>.from(raw as Map);
      final success = map['success'] == true;
      if (!success) {
        throw AppFailure(
          code: map['error_code']?.toString(),
          message: map['message']?.toString() ?? 'تعذر إتمام الحجز.',
        );
      }

      final bookingJson = Map<String, dynamic>.from(map['booking'] as Map);
      return BookingModel.fromJson(bookingJson);
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  @override
  Future<List<Booking>> createBookingRange(CreateBookingParams params) async {
    try {
      final raw = await _client.rpc(
        'create_booking_range',
        params: {
          'p_venue_id': params.venueId,
          'p_booking_date': AppFormatters.toIsoDate(params.bookingDate),
          'p_start_hour': params.startHour,
          'p_end_hour': params.endHour,
          'p_customer_name': params.customerName.trim(),
          'p_customer_phone': params.customerPhone.trim(),
          'p_source': params.source.dbValue,
          'p_client_token': params.clientToken,
          'p_notes': params.notes?.trim(),
        },
      );

      final map = Map<String, dynamic>.from(raw as Map);
      final success = map['success'] == true;
      if (!success) {
        throw AppFailure(
          code: map['error_code']?.toString(),
          message: map['message']?.toString() ?? 'تعذر إتمام الحجز.',
        );
      }

      final bookingsList = map['bookings'] as List<dynamic>;
      return bookingsList
          .map((item) => BookingModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  @override
  Future<Booking> updateBookingStatus({
    required String bookingId,
    required BookingStatus newStatus,
  }) async {
    try {
      final raw = await _client.rpc(
        'update_booking_status',
        params: {
          'p_booking_id': bookingId,
          'p_new_status': newStatus.dbValue,
        },
      );

      final map = Map<String, dynamic>.from(raw as Map);
      final success = map['success'] == true;
      if (!success) {
        throw AppFailure(
          code: map['error_code']?.toString(),
          message: map['message']?.toString() ?? 'تعذر تحديث حالة الحجز.',
        );
      }

      final bookingJson = Map<String, dynamic>.from(map['booking'] as Map);
      return BookingModel.fromJson(bookingJson);
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  @override
  UnsubscribeCallback subscribeToBookings({
    required String channelName,
    required void Function() onChanged,
  }) {
    final channel = _client.channel(channelName).onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'bookings',
          callback: (_) => onChanged(),
        );
    channel.subscribe();

    return () async {
      await _client.removeChannel(channel);
    };
  }
}
