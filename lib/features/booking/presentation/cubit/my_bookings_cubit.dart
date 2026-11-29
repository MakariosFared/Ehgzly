import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/services/client_token_service.dart';
import '../../domain/entities/booking.dart';
import '../../domain/repositories/booking_repository.dart';
import 'my_bookings_state.dart';

class MyBookingsCubit extends Cubit<MyBookingsState> {
  MyBookingsCubit({
    required this._bookingRepository,
    required this._clientTokenService,
  }) : super(const MyBookingsState());

  final BookingRepository _bookingRepository;
  final ClientTokenService _clientTokenService;
  UnsubscribeCallback? _unsubscribe;

  Future<void> init() async {
    await loadBookings();
    _unsubscribe?.call();
    _unsubscribe = _bookingRepository.subscribeToBookings(
      channelName: 'client-my-bookings',
      onChanged: () {
        if (!isClosed) {
          loadBookings(silent: true);
        }
      },
    );
  }

  Future<void> loadBookings({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(status: MyBookingsStatus.loading, errorMessage: null));
    }

    try {
      final token = await _clientTokenService.getOrCreateToken();
      final bookings = await _bookingRepository.getClientBookings(token);
      if (isClosed) return;
      emit(
        state.copyWith(
          status: MyBookingsStatus.loaded,
          bookings: bookings,
          clearFeedback: true,
        ),
      );
    } on AppFailure catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: MyBookingsStatus.error,
          errorMessage: e.message,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: MyBookingsStatus.error,
          errorMessage: AppFailure.fromException(e).message,
        ),
      );
    }
  }

  Future<void> cancelBooking(String bookingId) async {
    emit(state.copyWith(cancellingId: bookingId, clearFeedback: true));
    try {
      await _bookingRepository.updateBookingStatus(
        bookingId: bookingId,
        newStatus: BookingStatus.cancelled,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          clearCancellingId: true,
          actionFeedback: 'تم إلغاء الحجز وفتح الموعد للحجز مجدداً.',
        ),
      );
      await loadBookings(silent: true);
    } on AppFailure catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          clearCancellingId: true,
          actionFeedback: e.message,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _unsubscribe?.call();
    return super.close();
  }
}
