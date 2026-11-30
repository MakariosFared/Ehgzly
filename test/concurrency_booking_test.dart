import 'package:ehgzly/core/error/failures.dart';
import 'package:ehgzly/core/services/client_token_service.dart';
import 'package:ehgzly/core/utils/formatters.dart';
import 'package:ehgzly/features/booking/domain/entities/booking.dart';
import 'package:ehgzly/features/booking/domain/repositories/booking_repository.dart';
import 'package:ehgzly/features/booking/presentation/cubit/venue_booking_cubit.dart';
import 'package:ehgzly/features/booking/presentation/cubit/venue_booking_state.dart';
import 'package:ehgzly/features/venues/domain/entities/venue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// In-memory repository mirroring the exact PostgreSQL Partial Unique Index
/// `idx_bookings_unique_active_slot (venue_id, booking_date, start_hour)
///  WHERE status IN ('pending', 'confirmed')` and atomic RPC semantics.
class AtomicFakeBookingRepository implements BookingRepository {
  final List<Booking> _bookings = [];
  int _idCounter = 1;

  bool _hasActiveConflict(String venueId, DateTime date, int startHour) {
    final isoDate = AppFormatters.toIsoDate(date);
    return _bookings.any(
      (b) =>
          b.venueId == venueId &&
          AppFormatters.toIsoDate(b.bookingDate) == isoDate &&
          b.startHour == startHour &&
          b.status.isActive,
    );
  }

  @override
  Future<Booking> createBooking(CreateBookingParams params) async {
    // Simulate async network latency before the atomic DB commit point
    await Future<void>.delayed(const Duration(milliseconds: 25));

    // Atomic check-and-insert (mirrors PostgreSQL B-Tree unique index lock)
    if (_hasActiveConflict(params.venueId, params.bookingDate, params.startHour)) {
      throw const AppFailure(
        code: 'SLOT_ALREADY_BOOKED',
        message:
            'عذراً، هذا الموعد محجوز بالفعل أو تم حجزه للتو. يرجى اختيار موعد آخر.',
      );
    }

    final now = DateTime.now();
    final booking = Booking(
      id: 'booking-${_idCounter++}',
      venueId: params.venueId,
      bookingDate: params.bookingDate,
      startHour: params.startHour,
      endHour: params.startHour + 1,
      customerName: params.customerName,
      customerPhone: params.customerPhone,
      clientToken: params.clientToken,
      source: params.source,
      status: params.source == BookingSource.manual
          ? BookingStatus.confirmed
          : BookingStatus.pending,
      totalPrice: 350,
      notes: params.notes,
      createdAt: now,
      updatedAt: now,
    );

    _bookings.add(booking);
    return booking;
  }

  @override
  Future<List<Booking>> createBookingRange(CreateBookingParams params) async {
    await Future<void>.delayed(const Duration(milliseconds: 25));

    // Atomic check across the entire requested range (mirrors PG subtransaction rollback)
    for (int h = params.startHour; h < params.endHour; h++) {
      if (_hasActiveConflict(params.venueId, params.bookingDate, h)) {
        throw const AppFailure(
          code: 'SLOT_ALREADY_BOOKED',
          message:
              'عذراً، أحد المواعيد في الفترة المختارة محجوز بالفعل أو تم حجزه للتو. يرجى اختيار فترة أخرى.',
        );
      }
    }

    final now = DateTime.now();
    final created = <Booking>[];
    for (int h = params.startHour; h < params.endHour; h++) {
      final booking = Booking(
        id: 'booking-${_idCounter++}',
        venueId: params.venueId,
        bookingDate: params.bookingDate,
        startHour: h,
        endHour: h + 1,
        customerName: params.customerName,
        customerPhone: params.customerPhone,
        clientToken: params.clientToken,
        source: params.source,
        status: params.source == BookingSource.manual
            ? BookingStatus.confirmed
            : BookingStatus.pending,
        totalPrice: 350,
        notes: params.notes,
        createdAt: now,
        updatedAt: now,
      );
      _bookings.add(booking);
      created.add(booking);
    }
    return created;
  }

  @override
  Future<Booking> updateBookingStatus({
    required String bookingId,
    required BookingStatus newStatus,
  }) async {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx == -1) {
      throw const AppFailure(
        code: 'BOOKING_NOT_FOUND',
        message: 'الحجز غير موجود.',
      );
    }
    final old = _bookings[idx];
    final updated = Booking(
      id: old.id,
      venueId: old.venueId,
      bookingDate: old.bookingDate,
      startHour: old.startHour,
      endHour: old.endHour,
      customerName: old.customerName,
      customerPhone: old.customerPhone,
      clientToken: old.clientToken,
      source: old.source,
      status: newStatus,
      totalPrice: old.totalPrice,
      notes: old.notes,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );
    _bookings[idx] = updated;
    return updated;
  }

  @override
  Future<List<Booking>> getActiveBookingsForVenueDate({
    required String venueId,
    required DateTime date,
  }) async {
    final isoDate = AppFormatters.toIsoDate(date);
    return _bookings
        .where(
          (b) =>
              b.venueId == venueId &&
              AppFormatters.toIsoDate(b.bookingDate) == isoDate &&
              b.status.isActive,
        )
        .toList();
  }

  @override
  Future<List<Booking>> getActiveBookingsForDate(DateTime date) async {
    final isoDate = AppFormatters.toIsoDate(date);
    return _bookings
        .where(
          (b) =>
              AppFormatters.toIsoDate(b.bookingDate) == isoDate &&
              b.status.isActive,
        )
        .toList();
  }

  @override
  Future<List<Booking>> getClientBookings(String clientToken) async {
    return _bookings.where((b) => b.clientToken == clientToken).toList();
  }

  @override
  Future<List<Booking>> getOwnerBookings({
    String? venueId,
    BookingStatus? status,
  }) async {
    return _bookings.toList();
  }

  @override
  UnsubscribeCallback subscribeToBookings({
    required String channelName,
    required void Function() onChanged,
  }) {
    return () async {};
  }
}

void main() {
  const testVenue = Venue(
    id: '11111111-1111-4111-8111-111111111101',
    name: 'ملعب النجوم الخماسي',
    category: VenueCategory.football5v5,
    description: 'ملعب خماسي تجريبي',
    location: 'مدينة نصر، القاهرة',
    pricePerHour: 350,
    openHour: 18,
    closeHour: 24,
    amenities: ['إضاءة LED'],
  );

  group('Booking Concurrency & Race-Condition Protection', () {
    test(
      'two simultaneous requests for the exact same slot: exactly 1 succeeds and 1 fails with SLOT_ALREADY_BOOKED',
      () async {
        final repo = AtomicFakeBookingRepository();
        final targetDate = DateTime.now().add(const Duration(days: 2));

        Future<Object> attempt(String name, String phone) async {
          try {
            return await repo.createBooking(
              CreateBookingParams(
                venueId: testVenue.id,
                bookingDate: targetDate,
                startHour: 20,
                customerName: name,
                customerPhone: phone,
              ),
            );
          } on AppFailure catch (failure) {
            return failure;
          }
        }

        final results = await Future.wait([
          attempt('أحمد علي', '01011111111'),
          attempt('محمد حسن', '01022222222'),
        ]);

        final successes = results.whereType<Booking>().toList();
        final failures = results.whereType<AppFailure>().toList();

        expect(successes.length, 1);
        expect(failures.length, 1);
        expect(failures.first.isSlotConflict, isTrue);
        expect(failures.first.code, 'SLOT_ALREADY_BOOKED');
        expect(failures.first.message, contains('محجوز بالفعل'));
      },
    );

    test(
      'manual owner booking immediately locks the slot against customer app bookings (Single Source of Truth)',
      () async {
        final repo = AtomicFakeBookingRepository();
        final targetDate = DateTime.now().add(const Duration(days: 3));

        final manualBooking = await repo.createBooking(
          CreateBookingParams(
            venueId: testVenue.id,
            bookingDate: targetDate,
            startHour: 21,
            customerName: 'عميل هاتفي',
            customerPhone: '01033333333',
            source: BookingSource.manual,
          ),
        );

        expect(manualBooking.status, BookingStatus.confirmed);
        expect(manualBooking.source, BookingSource.manual);

        await expectLater(
          () => repo.createBooking(
            CreateBookingParams(
              venueId: testVenue.id,
              bookingDate: targetDate,
              startHour: 21,
              customerName: 'عميل تطبيق',
              customerPhone: '01044444444',
              source: BookingSource.app,
            ),
          ),
          throwsA(
            isA<AppFailure>().having((f) => f.isSlotConflict, 'conflict', true),
          ),
        );
      },
    );

    test(
      'cancelling an active booking automatically frees the slot for a new booking',
      () async {
        final repo = AtomicFakeBookingRepository();
        final targetDate = DateTime.now().add(const Duration(days: 4));

        final first = await repo.createBooking(
          CreateBookingParams(
            venueId: testVenue.id,
            bookingDate: targetDate,
            startHour: 19,
            customerName: 'عميل أول',
            customerPhone: '01055555555',
          ),
        );

        await repo.updateBookingStatus(
          bookingId: first.id,
          newStatus: BookingStatus.cancelled,
        );

        final second = await repo.createBooking(
          CreateBookingParams(
            venueId: testVenue.id,
            bookingDate: targetDate,
            startHour: 19,
            customerName: 'عميل ثاني',
            customerPhone: '01066666666',
          ),
        );

        expect(second.id, isNot(first.id));
        expect(second.startHour, 19);
      },
    );

    test(
      'marking a confirmed booking as completed keeps the slot locked against new bookings',
      () async {
        final repo = AtomicFakeBookingRepository();
        final targetDate = DateTime.now().add(const Duration(days: 5));

        final first = await repo.createBooking(
          CreateBookingParams(
            venueId: testVenue.id,
            bookingDate: targetDate,
            startHour: 20,
            customerName: 'عميل مؤكد',
            customerPhone: '01099999991',
          ),
        );

        await repo.updateBookingStatus(
          bookingId: first.id,
          newStatus: BookingStatus.confirmed,
        );
        await repo.updateBookingStatus(
          bookingId: first.id,
          newStatus: BookingStatus.completed,
        );

        await expectLater(
          () => repo.createBooking(
            CreateBookingParams(
              venueId: testVenue.id,
              bookingDate: targetDate,
              startHour: 20,
              customerName: 'عميل جديد',
              customerPhone: '01099999992',
            ),
          ),
          throwsA(
            isA<AppFailure>().having((f) => f.isSlotConflict, 'conflict', true),
          ),
        );
      },
    );

    test(
      'VenueBookingCubit surfaces conflict error, clears selection, and refreshes slots',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final tokenService = ClientTokenService(prefs);
        final repo = AtomicFakeBookingRepository();

        final cubit = VenueBookingCubit(
          bookingRepository: repo,
          clientTokenService: tokenService,
        );
        await cubit.init(testVenue);
        // Select tomorrow so the test is deterministic regardless of the current hour
        await cubit.selectDate(DateTime.now().add(const Duration(days: 1)));

        // Customer selects 22:00 while it is still available
        cubit.selectHour(22);
        expect(cubit.state.selectedHour, 22);

        // Meanwhile, someone else books 22:00 before customer hits submit
        await repo.createBooking(
          CreateBookingParams(
            venueId: testVenue.id,
            bookingDate: cubit.state.selectedDate,
            startHour: 22,
            customerName: 'حاجز أسرع',
            customerPhone: '01077777777',
          ),
        );

        final succeeded = await cubit.submitBooking(
          customerName: 'عميل متأخر',
          customerPhone: '01088888888',
        );

        expect(succeeded, isFalse);
        expect(cubit.state.submitStatus, SubmitBookingStatus.failure);
        expect(cubit.state.isConflictError, isTrue);
        expect(cubit.state.selectedHour, isNull);
        expect(
          cubit.state.slots.firstWhere((s) => s.startHour == 22).isAvailable,
          isFalse,
        );

        await cubit.close();
      },
    );

    test(
      'multi-hour manual range booking (20:00 -> 22:00) rolls back atomically if 21:00 is already booked',
      () async {
        final repo = AtomicFakeBookingRepository();
        final targetDate = DateTime.now().add(const Duration(days: 6));

        // Pre-book 21:00
        await repo.createBooking(
          CreateBookingParams(
            venueId: testVenue.id,
            bookingDate: targetDate,
            startHour: 21,
            customerName: 'عميل مسبق',
            customerPhone: '01012340001',
          ),
        );

        // Attempt 2-hour booking 20:00 -> 22:00
        await expectLater(
          () => repo.createBookingRange(
            CreateBookingParams(
              venueId: testVenue.id,
              bookingDate: targetDate,
              startHour: 20,
              endHour: 22,
              customerName: 'عميل ساعتين',
              customerPhone: '01012340002',
            ),
          ),
          throwsA(
            isA<AppFailure>().having((f) => f.isSlotConflict, 'conflict', true),
          ),
        );

        // Verify 20:00 was NOT partially booked (atomic rollback!)
        final active = await repo.getActiveBookingsForVenueDate(
          venueId: testVenue.id,
          date: targetDate,
        );
        expect(active.map((b) => b.startHour).toList(), [21]);
      },
    );
  });
}
