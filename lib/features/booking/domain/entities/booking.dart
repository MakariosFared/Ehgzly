import 'package:equatable/equatable.dart';

enum BookingStatus {
  pending,
  confirmed,
  cancelled,
  completed;

  String get dbValue => name;

  String get arabicLabel => switch (this) {
        BookingStatus.pending => 'قيد الانتظار',
        BookingStatus.confirmed => 'مؤكد',
        BookingStatus.cancelled => 'ملغي',
        BookingStatus.completed => 'مكتمل',
      };

  /// Returns true if this booking occupies its time slot (only `cancelled` frees it).
  bool get isActive => this != BookingStatus.cancelled;

  static BookingStatus fromString(String value) {
    return switch (value) {
      'confirmed' => BookingStatus.confirmed,
      'cancelled' => BookingStatus.cancelled,
      'completed' => BookingStatus.completed,
      _ => BookingStatus.pending,
    };
  }
}

enum BookingSource {
  app,
  manual;

  String get dbValue => name;

  String get arabicLabel => switch (this) {
        BookingSource.app => 'من التطبيق',
        BookingSource.manual => 'حجز يدوي',
      };

  static BookingSource fromString(String value) {
    return value == 'manual' ? BookingSource.manual : BookingSource.app;
  }
}

class Booking extends Equatable {
  const Booking({
    required this.id,
    required this.venueId,
    required this.bookingDate,
    required this.startHour,
    required this.endHour,
    required this.customerName,
    required this.customerPhone,
    required this.source,
    required this.status,
    required this.totalPrice,
    required this.createdAt,
    required this.updatedAt,
    this.venueName,
    this.venueLocation,
    this.clientToken,
    this.notes,
  });

  final String id;
  final String venueId;
  final String? venueName;
  final String? venueLocation;
  final DateTime bookingDate;
  final int startHour;
  final int endHour;
  final String customerName;
  final String customerPhone;
  final String? clientToken;
  final BookingSource source;
  final BookingStatus status;
  final double totalPrice;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
        id,
        venueId,
        venueName,
        venueLocation,
        bookingDate,
        startHour,
        endHour,
        customerName,
        customerPhone,
        clientToken,
        source,
        status,
        totalPrice,
        notes,
        createdAt,
        updatedAt,
      ];
}
