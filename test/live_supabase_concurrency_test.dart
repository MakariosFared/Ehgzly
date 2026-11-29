import 'package:ehgzly/core/constants/app_config.dart';
import 'package:ehgzly/core/error/failures.dart';
import 'package:ehgzly/features/booking/data/repositories/booking_repository_impl.dart';
import 'package:ehgzly/features/booking/domain/entities/booking.dart';
import 'package:ehgzly/features/booking/domain/repositories/booking_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live PostgreSQL concurrency integration test.
///
/// Run once the SQL migration is applied to Supabase:
/// `flutter test test/live_supabase_concurrency_test.dart --dart-define=RUN_LIVE_TESTS=true`
void main() {
  const runLive = bool.fromEnvironment('RUN_LIVE_TESTS', defaultValue: false);

  test(
    'LIVE Supabase PostgreSQL race-condition test: 2 concurrent RPC calls -> 1 success, 1 SLOT_ALREADY_BOOKED',
    () async {
      final client = SupabaseClient(
        AppConfig.supabaseUrl,
        AppConfig.supabasePublishableKey,
      );
      final repo = BookingRepositoryImpl(client);

      const demoVenueId = '11111111-1111-4111-8111-111111111101';
      final futureDate = DateTime.now().add(const Duration(days: 30));

      Future<Object> fireBooking(String name, String phone) async {
        try {
          return await repo.createBooking(
            CreateBookingParams(
              venueId: demoVenueId,
              bookingDate: futureDate,
              startHour: 23,
              customerName: name,
              customerPhone: phone,
              source: BookingSource.app,
              notes: 'Automated live concurrency test',
            ),
          );
        } on AppFailure catch (e) {
          return e;
        }
      }

      final results = await Future.wait([
        fireBooking('اختبار تزامن 1', '01000000001'),
        fireBooking('اختبار تزامن 2', '01000000002'),
      ]);

      final successes = results.whereType<Booking>().toList();
      final failures = results.whereType<AppFailure>().toList();

      // Clean up the winning test booking so the slot stays free
      for (final b in successes) {
        await repo.updateBookingStatus(
          bookingId: b.id,
          newStatus: BookingStatus.cancelled,
        );
      }

      expect(successes.length, 1);
      expect(failures.length, 1);
      expect(failures.first.code, 'SLOT_ALREADY_BOOKED');
    },
    skip: !runLive
        ? 'Pass --dart-define=RUN_LIVE_TESTS=true after applying the SQL migration to Supabase.'
        : false,
  );
}
