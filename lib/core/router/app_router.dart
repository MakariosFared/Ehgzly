import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/booking/presentation/cubit/my_bookings_cubit.dart';
import '../../features/booking/presentation/pages/my_bookings_page.dart';
import '../../features/booking/presentation/pages/venue_details_page.dart';
import '../../features/owner/presentation/cubit/owner_bookings_cubit.dart';
import '../../features/owner/presentation/pages/owner_dashboard_page.dart';
import '../../features/venues/domain/entities/venue.dart';
import '../../features/venues/presentation/cubit/venues_cubit.dart';
import '../../features/venues/presentation/pages/venues_page.dart';
import '../di/injection_container.dart';
import '../theme/app_colors.dart';
import '../widgets/mode_switcher_bar.dart';
import '../widgets/splash_page.dart';

CustomTransitionPage<T> _fadeSlidePage<T>({
  required GoRouterState state,
  required Widget child,
  Offset beginOffset = const Offset(0, 0.03),
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: beginOffset,
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      pageBuilder: (context, state) => const NoTransitionPage(
        child: SplashPage(),
      ),
    ),
    ShellRoute(
      builder: (context, state, child) {
        return _MainShell(
          location: state.uri.path,
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/client/venues',
          pageBuilder: (context, state) => _fadeSlidePage(
            state: state,
            child: const VenuesPage(),
          ),
        ),
        GoRoute(
          path: '/client/my-bookings',
          pageBuilder: (context, state) => _fadeSlidePage(
            state: state,
            child: const MyBookingsPage(),
          ),
        ),
        GoRoute(
          path: '/owner',
          pageBuilder: (context, state) => _fadeSlidePage(
            state: state,
            child: const OwnerDashboardPage(),
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/client/venue/:id',
      pageBuilder: (context, state) {
        final venue = state.extra as Venue?;
        final page = venue == null
            ? const Scaffold(body: Center(child: Text('الملعب غير موجود')))
            : VenueDetailsPage(venue: venue);
        return _fadeSlidePage(
          state: state,
          child: page,
          beginOffset: const Offset(0, 0.04),
        );
      },
    ),
  ],
);

class _MainShell extends StatelessWidget {
  const _MainShell({
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  bool get _isOwnerMode => location.startsWith('/owner');
  int get _clientTabIndex => location.startsWith('/client/my-bookings') ? 1 : 0;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<VenuesCubit>()..loadVenues()),
        BlocProvider(create: (_) => sl<MyBookingsCubit>()..init()),
        BlocProvider(create: (_) => sl<OwnerBookingsCubit>()..init()),
      ],
      child: Builder(
        builder: (context) {
          return Scaffold(
            appBar: AppBar(
              toolbarHeight: 66,
              titleSpacing: 16,
              title: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/icons/app_icon.png',
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.primaryBorder),
                        ),
                        child: const Icon(
                          Icons.sports_soccer_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'احجزلي',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: AppColors.primaryDeep,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: ModeSwitcherBar(
                    currentMode:
                        _isOwnerMode ? AppMode.owner : AppMode.client,
                    onModeChanged: (mode) {
                      ScaffoldMessenger.of(context).clearSnackBars();
                      if (mode == AppMode.owner && !_isOwnerMode) {
                        context.read<OwnerBookingsCubit>().loadDashboard(
                              silent: true,
                            );
                        context.go('/owner');
                      } else if (mode == AppMode.client && _isOwnerMode) {
                        context.go('/client/venues');
                      }
                    },
                  ),
                ),
              ],
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1),
              ),
            ),
            body: child,
            bottomNavigationBar: _isOwnerMode
                ? null
                : NavigationBar(
                    backgroundColor: AppColors.surface,
                    indicatorColor: AppColors.primarySoft,
                    selectedIndex: _clientTabIndex,
                    onDestinationSelected: (index) {
                      ScaffoldMessenger.of(context).clearSnackBars();
                      if (index == 0) {
                        context.go('/client/venues');
                      } else {
                        context
                            .read<MyBookingsCubit>()
                            .loadBookings(silent: true);
                        context.go('/client/my-bookings');
                      }
                    },
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.stadium_outlined),
                        selectedIcon: Icon(
                          Icons.stadium_rounded,
                          color: AppColors.primary,
                        ),
                        label: 'الملاعب',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.event_note_outlined),
                        selectedIcon: Icon(
                          Icons.event_note_rounded,
                          color: AppColors.primary,
                        ),
                        label: 'حجوزاتي',
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
