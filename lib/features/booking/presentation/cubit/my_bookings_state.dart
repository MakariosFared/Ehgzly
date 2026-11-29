import 'package:equatable/equatable.dart';

import '../../domain/entities/booking.dart';

enum MyBookingsStatus { initial, loading, loaded, error }

class MyBookingsState extends Equatable {
  const MyBookingsState({
    this.status = MyBookingsStatus.initial,
    this.bookings = const [],
    this.errorMessage,
    this.cancellingId,
    this.actionFeedback,
  });

  final MyBookingsStatus status;
  final List<Booking> bookings;
  final String? errorMessage;
  final String? cancellingId;
  final String? actionFeedback;

  MyBookingsState copyWith({
    MyBookingsStatus? status,
    List<Booking>? bookings,
    String? errorMessage,
    String? cancellingId,
    bool clearCancellingId = false,
    String? actionFeedback,
    bool clearFeedback = false,
  }) {
    return MyBookingsState(
      status: status ?? this.status,
      bookings: bookings ?? this.bookings,
      errorMessage: errorMessage,
      cancellingId:
          clearCancellingId ? null : (cancellingId ?? this.cancellingId),
      actionFeedback:
          clearFeedback ? null : (actionFeedback ?? this.actionFeedback),
    );
  }

  @override
  List<Object?> get props => [
        status,
        bookings,
        errorMessage,
        cancellingId,
        actionFeedback,
      ];
}
