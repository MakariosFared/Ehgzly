import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../booking/domain/entities/booking.dart';
import '../../../booking/domain/repositories/booking_repository.dart';
import '../../domain/entities/venue.dart';
import '../../domain/repositories/venues_repository.dart';
import 'venues_state.dart';

class VenuesCubit extends Cubit<VenuesState> {
  VenuesCubit({
    required this._venuesRepository,
    required this._bookingRepository,
  }) : super(const VenuesState());

  final VenuesRepository _venuesRepository;
  final BookingRepository _bookingRepository;
  UnsubscribeCallback? _unsubscribe;

  Future<void> loadVenues({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(status: VenuesStatus.loading, errorMessage: null));
    }

    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      final results = await Future.wait([
        _venuesRepository.getActiveVenues(),
        _bookingRepository.getActiveBookingsForDate(today),
      ]);

      final venues = results[0] as List<Venue>;
      final todayBookings = results[1] as List<Booking>;

      final Map<String, Set<int>> bookedHoursByVenue = {};
      for (final b in todayBookings) {
        final set = bookedHoursByVenue.putIfAbsent(b.venueId, () => <int>{});
        for (int h = b.startHour; h < b.endHour; h++) {
          set.add(h);
        }
      }

      final Map<String, int> availableMap = {};
      for (final venue in venues) {
        final booked = bookedHoursByVenue[venue.id] ?? const <int>{};
        int available = 0;
        for (int hour = venue.openHour; hour < venue.closeHour; hour++) {
          final isPast = hour <= now.hour;
          if (!isPast && !booked.contains(hour)) {
            available++;
          }
        }
        availableMap[venue.id] = available;
      }

      if (isClosed) return;
      emit(
        state.copyWith(
          status: VenuesStatus.loaded,
          venues: venues,
          todayAvailableSlotsByVenue: availableMap,
        ),
      );

      _ensureRealtimeSubscribed();
    } on AppFailure catch (e) {
      if (isClosed) return;
      emit(state.copyWith(status: VenuesStatus.error, errorMessage: e.message));
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: VenuesStatus.error,
          errorMessage: AppFailure.fromException(e).message,
        ),
      );
    }
  }

  void _ensureRealtimeSubscribed() {
    if (_unsubscribe != null) return;
    _unsubscribe = _bookingRepository.subscribeToBookings(
      channelName: 'venues-today-availability',
      onChanged: () {
        if (!isClosed) {
          loadVenues(silent: true);
        }
      },
    );
  }

  void selectCategory(VenueCategory? category) {
    if (category == null) {
      emit(state.copyWith(clearCategory: true));
    } else {
      emit(state.copyWith(selectedCategory: category));
    }
  }

  @override
  Future<void> close() async {
    await _unsubscribe?.call();
    return super.close();
  }
}
