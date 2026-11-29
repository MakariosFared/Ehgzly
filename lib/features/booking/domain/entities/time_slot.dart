import 'package:equatable/equatable.dart';

import 'booking.dart';

/// Represents a single 1-hour slot for a venue on a specific date.
class TimeSlot extends Equatable {
  const TimeSlot({
    required this.startHour,
    required this.endHour,
    required this.isAvailable,
    this.isPast = false,
    this.blockingStatus,
    this.blockingSource,
  });

  final int startHour;
  final int endHour;
  final bool isAvailable;
  final bool isPast;
  final BookingStatus? blockingStatus;
  final BookingSource? blockingSource;

  @override
  List<Object?> get props => [
        startHour,
        endHour,
        isAvailable,
        isPast,
        blockingStatus,
        blockingSource,
      ];
}
