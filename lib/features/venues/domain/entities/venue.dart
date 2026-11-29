import 'package:equatable/equatable.dart';

enum VenueCategory {
  football5v5,
  padel;

  String get arabicLabel => switch (this) {
        VenueCategory.football5v5 => 'ملعب خماسي',
        VenueCategory.padel => 'ملعب بادل',
      };

  static VenueCategory fromString(String value) {
    return value == 'padel' ? VenueCategory.padel : VenueCategory.football5v5;
  }
}

class Venue extends Equatable {
  const Venue({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.location,
    required this.pricePerHour,
    required this.openHour,
    required this.closeHour,
    required this.amenities,
    this.imageUrl,
  });

  final String id;
  final String name;
  final VenueCategory category;
  final String description;
  final String location;
  final String? imageUrl;
  final double pricePerHour;
  final int openHour;
  final int closeHour;
  final List<String> amenities;

  int get totalDailySlots => closeHour - openHour;

  @override
  List<Object?> get props => [
        id,
        name,
        category,
        description,
        location,
        imageUrl,
        pricePerHour,
        openHour,
        closeHour,
        amenities,
      ];
}
