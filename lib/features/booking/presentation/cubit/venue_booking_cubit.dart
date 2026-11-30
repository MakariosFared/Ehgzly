import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/services/client_token_service.dart';
import '../../../venues/domain/entities/venue.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/time_slot.dart';
import '../../domain/repositories/booking_repository.dart';
import 'venue_booking_state.dart';

class VenueBookingCubit extends Cubit<VenueBookingState> {
  VenueBookingCubit({
    required this._bookingRepository,
    required this._clientTokenService,
  }) : super(VenueBookingState(selectedDate: _todayDate()));

  final BookingRepository _bookingRepository;
  final ClientTokenService _clientTokenService;

  Venue? _venue;
  UnsubscribeCallback? _unsubscribe;

  static DateTime _todayDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  String? get savedCustomerName => _clientTokenService.lastCustomerName;
  String? get savedCustomerPhone => _clientTokenService.lastCustomerPhone;

  Future<void> init(Venue venue) async {
    _venue = venue;
    await loadSlots();
    _unsubscribe?.call();
    _unsubscribe = _bookingRepository.subscribeToBookings(
      channelName: 'venue-slots-${venue.id}',
      onChanged: () {
        if (!isClosed) {
          loadSlots(silent: true);
        }
      },
    );
  }

  Future<void> selectDate(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    emit(
      state.copyWith(
        selectedDate: normalized,
        clearSelectedHour: true,
        submitStatus: SubmitBookingStatus.idle,
      ),
    );
    await loadSlots();
  }

  void selectHour(int hour) {
    emit(
      state.copyWith(
        selectedHour: hour,
        selectedEndHour: hour + 1,
        submitStatus: SubmitBookingStatus.idle,
      ),
    );
  }

  void selectRange(int startHour, int endHour) {
    emit(
      state.copyWith(
        selectedHour: startHour,
        selectedEndHour: endHour,
        submitStatus: SubmitBookingStatus.idle,
      ),
    );
  }

  void clearSelection() {
    emit(
      state.copyWith(
        clearSelectedHour: true,
        submitStatus: SubmitBookingStatus.idle,
      ),
    );
  }

  Future<void> loadSlots({bool silent = false}) async {
    final venue = _venue;
    if (venue == null) return;

    if (!silent) {
      emit(state.copyWith(slotsStatus: SlotsStatus.loading, slotsError: null));
    }

    try {
      final activeBookings =
          await _bookingRepository.getActiveBookingsForVenueDate(
        venueId: venue.id,
        date: state.selectedDate,
      );

      final Map<int, Booking> bookedMap = {
        for (final b in activeBookings) b.startHour: b,
      };

      final now = DateTime.now();
      final isToday = state.selectedDate.year == now.year &&
          state.selectedDate.month == now.month &&
          state.selectedDate.day == now.day;

      final List<TimeSlot> generated = [];
      for (int hour = venue.openHour; hour < venue.closeHour; hour++) {
        final blocking = bookedMap[hour];
        final isPast = isToday && hour <= now.hour;
        generated.add(
          TimeSlot(
            startHour: hour,
            endHour: hour + 1,
            isAvailable: blocking == null && !isPast,
            isPast: isPast,
            blockingStatus: blocking?.status,
            blockingSource: blocking?.source,
          ),
        );
      }

      if (isClosed) return;

      // Clear selection if any hour in the currently selected range was just taken
      bool selectedTaken = false;
      if (state.selectedHour != null) {
        for (int h = state.selectedHour!; h < state.effectiveEndHour; h++) {
          if (bookedMap.containsKey(h)) {
            selectedTaken = true;
            break;
          }
        }
      }

      emit(
        state.copyWith(
          slotsStatus: SlotsStatus.loaded,
          slots: generated,
          clearSelectedHour: selectedTaken,
        ),
      );
    } on AppFailure catch (e) {
      if (isClosed) return;
      emit(state.copyWith(slotsStatus: SlotsStatus.error, slotsError: e.message));
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          slotsStatus: SlotsStatus.error,
          slotsError: AppFailure.fromException(e).message,
        ),
      );
    }
  }

  Future<bool> submitBooking({
    required String customerName,
    required String customerPhone,
    String? notes,
  }) async {
    final venue = _venue;
    final startHour = state.selectedHour;
    if (venue == null || startHour == null) return false;
    final endHour = state.effectiveEndHour;

    emit(
      state.copyWith(
        submitStatus: SubmitBookingStatus.submitting,
        submitMessage: null,
        isConflictError: false,
      ),
    );

    try {
      final clientToken = await _clientTokenService.getOrCreateToken();
      final params = CreateBookingParams(
        venueId: venue.id,
        bookingDate: state.selectedDate,
        startHour: startHour,
        endHour: endHour,
        customerName: customerName,
        customerPhone: customerPhone,
        source: BookingSource.app,
        clientToken: clientToken,
        notes: notes,
      );

      final Booking booking;
      if (endHour - startHour > 1) {
        final created = await _bookingRepository.createBookingRange(params);
        booking = created.first;
      } else {
        booking = await _bookingRepository.createBooking(params);
      }

      await _clientTokenService.saveLastCustomerInfo(
        name: customerName,
        phone: customerPhone,
      );

      if (isClosed) return true;

      emit(
        state.copyWith(
          submitStatus: SubmitBookingStatus.success,
          createdBooking: booking,
          clearSelectedHour: true,
          submitMessage:
              'تم إرسال طلب حجزك بنجاح! يمكنك متابعة حالته لحظياً من شاشة حجوزاتي.',
        ),
      );

      await loadSlots(silent: true);
      return true;
    } on AppFailure catch (e) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          submitStatus: SubmitBookingStatus.failure,
          submitMessage: e.message,
          isConflictError: e.isSlotConflict,
          clearSelectedHour: e.isSlotConflict,
        ),
      );
      if (e.isSlotConflict) {
        await loadSlots(silent: true);
      }
      return false;
    } catch (e) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          submitStatus: SubmitBookingStatus.failure,
          submitMessage: AppFailure.fromException(e).message,
        ),
      );
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _unsubscribe?.call();
    return super.close();
  }
}
