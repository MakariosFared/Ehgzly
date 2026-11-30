import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/animated_entrance.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_state_view.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../domain/entities/venue.dart';
import '../cubit/venues_cubit.dart';
import '../cubit/venues_state.dart';
import '../widgets/venue_card.dart';

class VenuesPage extends StatelessWidget {
  const VenuesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VenuesCubit, VenuesState>(
      builder: (context, state) {
        if (state.status == VenuesStatus.loading ||
            state.status == VenuesStatus.initial) {
          return const VenueListShimmer();
        }

        if (state.status == VenuesStatus.error) {
          return ErrorStateView(
            message: state.errorMessage ?? 'تعذر تحميل الملاعب.',
            onRetry: () => context.read<VenuesCubit>().loadVenues(),
          );
        }

        final venues = state.filteredVenues;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => context.read<VenuesCubit>().loadVenues(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Welcome Hero Banner
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryDeep, AppColors.primary],
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.bolt_rounded,
                                    size: 14,
                                    color: Color(0xFFFDE68A),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'حجز فوري بدون تعارض',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'احجز ملعبك في ثوانٍ',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'مواعيد مسائية متاحة يومياً من 6:00 م حتى 12:00 ص بتحديث لحظي.',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.88),
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Category Filter Chips
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _CategoryChip(
                        label: 'الكل (${state.venues.length})',
                        selected: state.selectedCategory == null,
                        onTap: () =>
                            context.read<VenuesCubit>().selectCategory(null),
                      ),
                      const SizedBox(width: 8),
                      _CategoryChip(
                        label: 'ملاعب خماسي',
                        icon: Icons.sports_soccer_rounded,
                        selected:
                            state.selectedCategory == VenueCategory.football5v5,
                        onTap: () => context
                            .read<VenuesCubit>()
                            .selectCategory(VenueCategory.football5v5),
                      ),
                      const SizedBox(width: 8),
                      _CategoryChip(
                        label: 'ملاعب بادل',
                        icon: Icons.sports_tennis_rounded,
                        selected: state.selectedCategory == VenueCategory.padel,
                        onTap: () => context
                            .read<VenuesCubit>()
                            .selectCategory(VenueCategory.padel),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              // Venues List or Empty State
              if (venues.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateView(
                    icon: Icons.stadium_outlined,
                    title: 'لا توجد ملاعب متاحة',
                    subtitle: 'جرّب تغيير الفلتر أو تحديث القائمة.',
                    actionLabel: 'عرض جميع الملاعب',
                    onAction: () =>
                        context.read<VenuesCubit>().selectCategory(null),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: venues.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final venue = venues[index];
                      return FadeSlideIn(
                        delay: Duration(milliseconds: 55 * index),
                        child: VenueCard(
                          venue: venue,
                          availableSlotsToday:
                              state.todayAvailableSlotsByVenue[venue.id],
                          onTap: () => context.push(
                            '/client/venue/${venue.id}',
                            extra: venue,
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    color: selected ? Colors.white : AppColors.textPrimary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
