import 'package:equatable/equatable.dart';

import '../../../booking/domain/entities/booking.dart';
import '../../../venues/domain/entities/venue.dart';

enum OwnerBookingsStatus { initial, loading, loaded, error }

class OwnerBookingsState extends Equatable {
  const OwnerBookingsState({
    this.status = OwnerBookingsStatus.initial,
    this.allBookings = const [],
    this.venues = const [],
    this.selectedVenueId,
    this.selectedStatus,
    this.updatingBookingId,
    this.isCreatingManual = false,
    this.errorMessage,
    this.feedbackMessage,
    this.feedbackIsError = false,
  });

  final OwnerBookingsStatus status;
  final List<Booking> allBookings;
  final List<Venue> venues;
  final String? selectedVenueId;
  final BookingStatus? selectedStatus;
  final String? updatingBookingId;
  final bool isCreatingManual;
  final String? errorMessage;
  final String? feedbackMessage;
  final bool feedbackIsError;

  List<Booking> get filteredBookings {
    return allBookings.where((b) {
      final matchesVenue =
          selectedVenueId == null || b.venueId == selectedVenueId;
      final matchesStatus =
          selectedStatus == null || b.status == selectedStatus;
      return matchesVenue && matchesStatus;
    }).toList();
  }

  int get pendingCount =>
      allBookings.where((b) => b.status == BookingStatus.pending).length;

  int get confirmedCount =>
      allBookings.where((b) => b.status == BookingStatus.confirmed).length;

  int get manualCount =>
      allBookings.where((b) => b.source == BookingSource.manual).length;

  OwnerBookingsState copyWith({
    OwnerBookingsStatus? status,
    List<Booking>? allBookings,
    List<Venue>? venues,
    String? selectedVenueId,
    bool clearVenueFilter = false,
    BookingStatus? selectedStatus,
    bool clearStatusFilter = false,
    String? updatingBookingId,
    bool clearUpdatingId = false,
    bool? isCreatingManual,
    String? errorMessage,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? feedbackIsError,
  }) {
    return OwnerBookingsState(
      status: status ?? this.status,
      allBookings: allBookings ?? this.allBookings,
      venues: venues ?? this.venues,
      selectedVenueId: clearVenueFilter
          ? null
          : (selectedVenueId ?? this.selectedVenueId),
      selectedStatus: clearStatusFilter
          ? null
          : (selectedStatus ?? this.selectedStatus),
      updatingBookingId: clearUpdatingId
          ? null
          : (updatingBookingId ?? this.updatingBookingId),
      isCreatingManual: isCreatingManual ?? this.isCreatingManual,
      errorMessage: errorMessage,
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      feedbackIsError: feedbackIsError ?? this.feedbackIsError,
    );
  }

  @override
  List<Object?> get props => [
        status,
        allBookings,
        venues,
        selectedVenueId,
        selectedStatus,
        updatingBookingId,
        isCreatingManual,
        errorMessage,
        feedbackMessage,
        feedbackIsError,
      ];
}
