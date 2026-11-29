import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/booking/data/repositories/booking_repository_impl.dart';
import '../../features/booking/domain/repositories/booking_repository.dart';
import '../../features/booking/presentation/cubit/my_bookings_cubit.dart';
import '../../features/booking/presentation/cubit/venue_booking_cubit.dart';
import '../../features/owner/presentation/cubit/owner_bookings_cubit.dart';
import '../../features/venues/data/repositories/venues_repository_impl.dart';
import '../../features/venues/domain/repositories/venues_repository.dart';
import '../../features/venues/presentation/cubit/venues_cubit.dart';
import '../services/client_token_service.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // External
  final prefs = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => prefs);
  sl.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);

  // Core Services
  sl.registerLazySingleton<ClientTokenService>(
    () => ClientTokenService(sl<SharedPreferences>()),
  );

  // Repositories
  sl.registerLazySingleton<VenuesRepository>(
    () => VenuesRepositoryImpl(sl<SupabaseClient>()),
  );
  sl.registerLazySingleton<BookingRepository>(
    () => BookingRepositoryImpl(sl<SupabaseClient>()),
  );

  // Cubits
  sl.registerFactory<VenuesCubit>(
    () => VenuesCubit(
      venuesRepository: sl<VenuesRepository>(),
      bookingRepository: sl<BookingRepository>(),
    ),
  );
  sl.registerFactory<VenueBookingCubit>(
    () => VenueBookingCubit(
      bookingRepository: sl<BookingRepository>(),
      clientTokenService: sl<ClientTokenService>(),
    ),
  );
  sl.registerFactory<MyBookingsCubit>(
    () => MyBookingsCubit(
      bookingRepository: sl<BookingRepository>(),
      clientTokenService: sl<ClientTokenService>(),
    ),
  );
  sl.registerFactory<OwnerBookingsCubit>(
    () => OwnerBookingsCubit(
      bookingRepository: sl<BookingRepository>(),
      venuesRepository: sl<VenuesRepository>(),
    ),
  );
}
