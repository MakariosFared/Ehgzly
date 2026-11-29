import '../../../../core/utils/formatters.dart';
import '../../domain/entities/booking.dart';

class BookingModel extends Booking {
  const BookingModel({
    required super.id,
    required super.venueId,
    required super.bookingDate,
    required super.startHour,
    required super.endHour,
    required super.customerName,
    required super.customerPhone,
    required super.source,
    required super.status,
    required super.totalPrice,
    required super.createdAt,
    required super.updatedAt,
    super.venueName,
    super.venueLocation,
    super.clientToken,
    super.notes,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['total_price'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;

    final startHour = (json['start_hour'] as num?)?.toInt() ?? 18;
    final endHour = (json['end_hour'] as num?)?.toInt() ?? (startHour + 1);

    String? venueName;
    String? venueLocation;
    final venueRelation = json['venue'];
    if (venueRelation is Map<String, dynamic>) {
      venueName = venueRelation['name']?.toString();
      venueLocation = venueRelation['location']?.toString();
    }

    return BookingModel(
      id: json['id'].toString(),
      venueId: json['venue_id'].toString(),
      venueName: venueName,
      venueLocation: venueLocation,
      bookingDate: AppFormatters.parseIsoDate(
        json['booking_date']?.toString() ?? '',
      ),
      startHour: startHour,
      endHour: endHour,
      customerName: json['customer_name']?.toString() ?? '',
      customerPhone: json['customer_phone']?.toString() ?? '',
      clientToken: json['client_token']?.toString(),
      source: BookingSource.fromString(json['source']?.toString() ?? 'app'),
      status: BookingStatus.fromString(json['status']?.toString() ?? 'pending'),
      totalPrice: parsedPrice,
      notes: json['notes']?.toString(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
              DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
              DateTime.now(),
    );
  }
}
