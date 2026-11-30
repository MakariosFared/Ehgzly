import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_state_view.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../../venues/domain/entities/venue.dart';
import '../cubit/venue_booking_cubit.dart';
import '../cubit/venue_booking_state.dart';
import '../widgets/booking_confirmation_sheet.dart';
import '../widgets/date_selector_strip.dart';
import '../widgets/manual_time_range_picker.dart';
import '../widgets/time_slot_grid.dart';

class VenueDetailsPage extends StatelessWidget {
  const VenueDetailsPage({
    super.key,
    required this.venue,
  });

  final Venue venue;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<VenueBookingCubit>()..init(venue),
      child: _VenueDetailsView(venue: venue),
    );
  }
}

class _VenueDetailsView extends StatefulWidget {
  const _VenueDetailsView({required this.venue});

  final Venue venue;

  @override
  State<_VenueDetailsView> createState() => _VenueDetailsViewState();
}

class _VenueDetailsViewState extends State<_VenueDetailsView> {
  bool _isManualRangeMode = false;

  Venue get venue => widget.venue;

  Future<void> _openBookingSheet(
    BuildContext context,
    VenueBookingState state,
  ) async {
    final selectedHour = state.selectedHour;
    if (selectedHour == null) return;
    final endHour = state.effectiveEndHour;

    final cubit = context.read<VenueBookingCubit>();
    final booked = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BookingConfirmationSheet(
        venue: venue,
        date: state.selectedDate,
        startHour: selectedHour,
        endHour: endHour,
        cubit: cubit,
      ),
    );

    if (booked == true && context.mounted) {
      final router = GoRouter.of(context);
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      final controller = messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          backgroundColor: AppColors.primaryDark,
          content: const Text(
            'تم إرسال طلب حجزك بنجاح! يمكنك متابعته الآن من شاشة حجوزاتي.',
          ),
          action: SnackBarAction(
            label: 'حجوزاتي',
            textColor: const Color(0xFFFDE68A),
            onPressed: () {
              messenger.hideCurrentSnackBar();
              router.go('/client/my-bookings');
            },
          ),
        ),
      );
      // Ensure auto-dismiss even on Android/MIUI devices where Accessibility
      // services make SnackBars with actions stay open indefinitely.
      Future<void>.delayed(const Duration(seconds: 4), () {
        controller.close();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.primaryDeep,
            foregroundColor: Colors.white,
            title: Text(
              venue.name,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: Colors.white),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'venue-cover-${venue.id}',
                    child: venue.imageUrl != null && venue.imageUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: venue.imageUrl!,
                            fit: BoxFit.cover,
                            errorWidget: (_, _, _) =>
                                Container(color: AppColors.primaryDeep),
                          )
                        : Container(color: AppColors.primaryDeep),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.45),
                          Colors.black.withValues(alpha: 0.15),
                          Colors.black.withValues(alpha: 0.65),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Venue Overview Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    venue.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 15,
                                        color: AppColors.textMuted,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          venue.location,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: AppColors.primaryBorder),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    AppFormatters.formatPrice(
                                      venue.pricePerHour,
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: AppColors.primaryDark,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  Text(
                                    'للساعة',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppColors.primaryDark,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          venue.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (venue.amenities.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: venue.amenities
                                .map(
                                  (a) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.check_circle_outline_rounded,
                                          size: 14,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          a,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.textPrimary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Date Selection Header
                  Text(
                    'اختر اليوم',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  BlocBuilder<VenueBookingCubit, VenueBookingState>(
                    buildWhen: (prev, curr) =>
                        prev.selectedDate != curr.selectedDate,
                    builder: (context, state) {
                      return DateSelectorStrip(
                        selectedDate: state.selectedDate,
                        onDateSelected: (date) =>
                            context.read<VenueBookingCubit>().selectDate(date),
                      );
                    },
                  ),
                  const SizedBox(height: 22),
                  // Slots Header + Live Indicator
                  BlocBuilder<VenueBookingCubit, VenueBookingState>(
                    builder: (context, state) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'المواعيد المتاحة',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              if (state.slotsStatus == SlotsStatus.loaded)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'متاح ${state.availableCount} من ${state.slots.length}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppColors.primaryDark,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'تحديث لحظي — أي حجز جديد من التطبيق أو المالك يُغلق الموعد فوراً.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // Toggle between Quick 1-hour slots & Manual custom range (e.g. 8 PM - 10 PM)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _PickerModeButton(
                                    label: 'اختيار سريع (ساعة)',
                                    icon: Icons.grid_view_rounded,
                                    selected: !_isManualRangeMode,
                                    onTap: () {
                                      if (_isManualRangeMode) {
                                        setState(
                                          () => _isManualRangeMode = false,
                                        );
                                        context
                                            .read<VenueBookingCubit>()
                                            .clearSelection();
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: _PickerModeButton(
                                    label: 'تحديد يدوي (من - إلى)',
                                    icon: Icons.tune_rounded,
                                    selected: _isManualRangeMode,
                                    onTap: () {
                                      if (!_isManualRangeMode) {
                                        setState(
                                          () => _isManualRangeMode = true,
                                        );
                                        context
                                            .read<VenueBookingCubit>()
                                            .clearSelection();
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (state.slotsStatus == SlotsStatus.loading ||
                              state.slotsStatus == SlotsStatus.initial)
                            const TimeSlotsShimmer()
                          else if (state.slotsStatus == SlotsStatus.error)
                            ErrorStateView(
                              message:
                                  state.slotsError ?? 'تعذر تحميل المواعيد.',
                              onRetry: () =>
                                  context.read<VenueBookingCubit>().loadSlots(),
                            )
                          else if (_isManualRangeMode)
                            ManualTimeRangePicker(
                              slots: state.slots,
                              pricePerHour: venue.pricePerHour,
                              selectedStartHour: state.selectedHour,
                              selectedEndHour: state.selectedEndHour,
                              onRangeValid: (from, to) => context
                                  .read<VenueBookingCubit>()
                                  .selectRange(from, to),
                              onRangeInvalid: () => context
                                  .read<VenueBookingCubit>()
                                  .clearSelection(),
                            )
                          else
                            TimeSlotGrid(
                              slots: state.slots,
                              selectedHour: state.selectedHour,
                              onSlotTap: (hour) => context
                                  .read<VenueBookingCubit>()
                                  .selectHour(hour),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 90),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BlocBuilder<VenueBookingCubit, VenueBookingState>(
        builder: (context, state) {
          final hasSelection = state.hasValidSelection;
          final hours = hasSelection ? state.selectedDurationHours : 1;
          return SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasSelection
                              ? AppFormatters.formatSlotRange(
                                  state.selectedHour!,
                                  state.effectiveEndHour,
                                )
                              : 'لم يتم اختيار موعد بعد',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          AppFormatters.formatPrice(venue.pricePerHour * hours),
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: hasSelection
                        ? () => _openBookingSheet(context, state)
                        : null,
                    child: const Text('متابعة الحجز'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PickerModeButton extends StatelessWidget {
  const _PickerModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 12,
                      color: selected ? Colors.white : AppColors.textSecondary,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
