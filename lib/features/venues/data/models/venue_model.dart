import '../../domain/entities/venue.dart';

class VenueModel extends Venue {
  const VenueModel({
    required super.id,
    required super.name,
    required super.category,
    required super.description,
    required super.location,
    required super.pricePerHour,
    required super.openHour,
    required super.closeHour,
    required super.amenities,
    super.imageUrl,
  });

  factory VenueModel.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['price_per_hour'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;

    final rawAmenities = json['amenities'];
    final amenities = rawAmenities is List
        ? rawAmenities.map((e) => e.toString()).toList()
        : <String>[];

    return VenueModel(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      category: VenueCategory.fromString(json['category']?.toString() ?? ''),
      description: json['description']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
      pricePerHour: parsedPrice,
      openHour: (json['open_hour'] as num?)?.toInt() ?? 18,
      closeHour: (json['close_hour'] as num?)?.toInt() ?? 24,
      amenities: amenities,
    );
  }
}
