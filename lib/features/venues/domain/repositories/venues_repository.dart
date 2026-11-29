import '../entities/venue.dart';

abstract interface class VenuesRepository {
  Future<List<Venue>> getActiveVenues();
  Future<Venue?> getVenueById(String venueId);
}
