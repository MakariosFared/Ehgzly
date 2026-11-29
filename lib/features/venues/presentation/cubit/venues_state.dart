import 'package:equatable/equatable.dart';

import '../../domain/entities/venue.dart';

enum VenuesStatus { initial, loading, loaded, error }

class VenuesState extends Equatable {
  const VenuesState({
    this.status = VenuesStatus.initial,
    this.venues = const [],
    this.todayAvailableSlotsByVenue = const {},
    this.selectedCategory,
    this.errorMessage,
  });

  final VenuesStatus status;
  final List<Venue> venues;
  final Map<String, int> todayAvailableSlotsByVenue;
  final VenueCategory? selectedCategory;
  final String? errorMessage;

  List<Venue> get filteredVenues {
    if (selectedCategory == null) return venues;
    return venues.where((v) => v.category == selectedCategory).toList();
  }

  VenuesState copyWith({
    VenuesStatus? status,
    List<Venue>? venues,
    Map<String, int>? todayAvailableSlotsByVenue,
    VenueCategory? selectedCategory,
    bool clearCategory = false,
    String? errorMessage,
  }) {
    return VenuesState(
      status: status ?? this.status,
      venues: venues ?? this.venues,
      todayAvailableSlotsByVenue:
          todayAvailableSlotsByVenue ?? this.todayAvailableSlotsByVenue,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        venues,
        todayAvailableSlotsByVenue,
        selectedCategory,
        errorMessage,
      ];
}
