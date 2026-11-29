import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/venue.dart';
import '../../domain/repositories/venues_repository.dart';
import '../models/venue_model.dart';

class VenuesRepositoryImpl implements VenuesRepository {
  VenuesRepositoryImpl(this._client);

  final SupabaseClient _client;

  static const String _columns =
      'id, name, category, description, location, image_url, price_per_hour, open_hour, close_hour, amenities';

  @override
  Future<List<Venue>> getActiveVenues() async {
    try {
      final response = await _client
          .from('venues')
          .select(_columns)
          .eq('is_active', true)
          .order('price_per_hour', ascending: true);

      final list = response as List<dynamic>;
      return list
          .map((item) => VenueModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  @override
  Future<Venue?> getVenueById(String venueId) async {
    try {
      final response = await _client
          .from('venues')
          .select(_columns)
          .eq('id', venueId)
          .maybeSingle();

      if (response == null) return null;
      return VenueModel.fromJson(response);
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }
}
