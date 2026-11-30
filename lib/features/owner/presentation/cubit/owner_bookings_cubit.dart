import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../booking/domain/entities/booking.dart';
import '../../../booking/domain/repositories/booking_repository.dart';
import '../../../venues/domain/repositories/venues_repository.dart';
import 'owner_bookings_state.dart';

class OwnerBookingsCubit extends Cubit<OwnerBookingsState> {
  OwnerBookingsCubit({
    required this._bookingRepository,
    required this._venuesRepository,
  }) : super(const OwnerBookingsState());

  final BookingRepository _bookingRepository;
  final VenuesRepository _venuesRepository;
  UnsubscribeCallback? _unsubscribe;

  Future<void> init() async {
    await loadDashboard();
    _unsubscribe?.call();
    _unsubscribe = _bookingRepository.subscribeToBookings(
      channelName: 'owner-dashboard-bookings',
      onChanged: () {
        if (!isClosed) {
          loadDashboard(silent: true);
        }
      },
    );
  }

  Future<void> loadDashboard({bool silent = false}) async {
    if (!silent) {
      emit(
        state.copyWith(
          status: OwnerBookingsStatus.loading,
          errorMessage: null,
          clearFeedback: true,
        ),
      );
    }

    try {
      final results = await Future.wait([
        _venuesRepository.getActiveVenues(),
        _bookingRepository.getOwnerBookings(),
      ]);

      if (isClosed) return;
      emit(
        state.copyWith(
          status: OwnerBookingsStatus.loaded,
          venues: results[0] as dynamic,
          allBookings: results[1] as dynamic,
          clearFeedback: silent ? false : true,
        ),
      );
    } on AppFailure catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: OwnerBookingsStatus.error,
          errorMessage: e.message,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: OwnerBookingsStatus.error,
          errorMessage: AppFailure.fromException(e).message,
        ),
      );
    }
  }

  void filterByVenue(String? venueId) {
    if (venueId == null) {
      emit(state.copyWith(clearVenueFilter: true, clearFeedback: true));
    } else {
      emit(state.copyWith(selectedVenueId: venueId, clearFeedback: true));
    }
  }

  void filterByStatus(BookingStatus? status) {
    if (status == null) {
      emit(state.copyWith(clearStatusFilter: true, clearFeedback: true));
    } else {
      emit(state.copyWith(selectedStatus: status, clearFeedback: true));
    }
  }

  Future<void> updateStatus({
    required String bookingId,
    required BookingStatus newStatus,
  }) async {
    emit(state.copyWith(updatingBookingId: bookingId, clearFeedback: true));
    try {
      await _bookingRepository.updateBookingStatus(
        bookingId: bookingId,
        newStatus: newStatus,
      );
      if (isClosed) return;
      final msg = switch (newStatus) {
        BookingStatus.confirmed => 'تم تأكيد الحجز بنجاح.',
        BookingStatus.completed => 'تم تحديد الحجز كمكتمل بنجاح.',
        BookingStatus.cancelled => 'تم إلغاء الحجز وفتح الموعد للحجز مجدداً.',
        BookingStatus.pending => 'تم تحديث حالة الحجز.',
      };
      emit(
        state.copyWith(
          clearUpdatingId: true,
          feedbackMessage: msg,
          feedbackIsError: false,
        ),
      );
      await loadDashboard(silent: true);
    } on AppFailure catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          clearUpdatingId: true,
          feedbackMessage: e.message,
          feedbackIsError: true,
        ),
      );
    }
  }

  /// Fetches active booked hours for a venue on a given date for the manual booking sheet.
  Future<Set<int>> getBookedHours({
    required String venueId,
    required DateTime date,
  }) async {
    final active = await _bookingRepository.getActiveBookingsForVenueDate(
      venueId: venueId,
      date: date,
    );
    final booked = <int>{};
    for (final b in active) {
      for (int h = b.startHour; h < b.endHour; h++) {
        booked.add(h);
      }
    }
    return booked;
  }

  /// Creates a manual booking (`source = manual`, immediately `confirmed`).
  /// Returns `null` on success, or an Arabic error message on failure/conflict.
  Future<String?> createManualBooking({
    required String venueId,
    required DateTime bookingDate,
    required int startHour,
    required String customerName,
    required String customerPhone,
    String? notes,
  }) async {
    emit(state.copyWith(isCreatingManual: true, clearFeedback: true));
    try {
      await _bookingRepository.createBooking(
        CreateBookingParams(
          venueId: venueId,
          bookingDate: bookingDate,
          startHour: startHour,
          customerName: customerName,
          customerPhone: customerPhone,
          source: BookingSource.manual,
          notes: notes,
        ),
      );
      if (isClosed) return null;
      emit(
        state.copyWith(
          isCreatingManual: false,
          feedbackMessage: 'تمت إضافة الحجز اليدوي وتثبيت الموعد فوراً.',
          feedbackIsError: false,
        ),
      );
      await loadDashboard(silent: true);
      return null;
    } on AppFailure catch (e) {
      if (isClosed) return e.message;
      emit(state.copyWith(isCreatingManual: false));
      return e.message;
    } catch (e) {
      final failure = AppFailure.fromException(e);
      if (!isClosed) {
        emit(state.copyWith(isCreatingManual: false));
      }
      return failure.message;
    }
  }

  @override
  Future<void> close() async {
    await _unsubscribe?.call();
    return super.close();
  }
}
