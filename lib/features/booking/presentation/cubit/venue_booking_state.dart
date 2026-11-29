import 'package:equatable/equatable.dart';

import '../../domain/entities/booking.dart';
import '../../domain/entities/time_slot.dart';

enum SlotsStatus { initial, loading, loaded, error }

enum SubmitBookingStatus { idle, submitting, success, failure }

class VenueBookingState extends Equatable {
  const VenueBookingState({
    required this.selectedDate,
    this.slotsStatus = SlotsStatus.initial,
    this.slots = const [],
    this.selectedHour,
    this.slotsError,
    this.submitStatus = SubmitBookingStatus.idle,
    this.submitMessage,
    this.isConflictError = false,
    this.createdBooking,
  });

  final DateTime selectedDate;
  final SlotsStatus slotsStatus;
  final List<TimeSlot> slots;
  final int? selectedHour;
  final String? slotsError;

  final SubmitBookingStatus submitStatus;
  final String? submitMessage;
  final bool isConflictError;
  final Booking? createdBooking;

  int get availableCount => slots.where((s) => s.isAvailable).length;

  VenueBookingState copyWith({
    DateTime? selectedDate,
    SlotsStatus? slotsStatus,
    List<TimeSlot>? slots,
    int? selectedHour,
    bool clearSelectedHour = false,
    String? slotsError,
    SubmitBookingStatus? submitStatus,
    String? submitMessage,
    bool? isConflictError,
    Booking? createdBooking,
  }) {
    return VenueBookingState(
      selectedDate: selectedDate ?? this.selectedDate,
      slotsStatus: slotsStatus ?? this.slotsStatus,
      slots: slots ?? this.slots,
      selectedHour:
          clearSelectedHour ? null : (selectedHour ?? this.selectedHour),
      slotsError: slotsError,
      submitStatus: submitStatus ?? this.submitStatus,
      submitMessage: submitMessage,
      isConflictError: isConflictError ?? this.isConflictError,
      createdBooking: createdBooking ?? this.createdBooking,
    );
  }

  @override
  List<Object?> get props => [
        selectedDate,
        slotsStatus,
        slots,
        selectedHour,
        slotsError,
        submitStatus,
        submitMessage,
        isConflictError,
        createdBooking,
      ];
}
