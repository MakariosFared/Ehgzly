import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/animated_entrance.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_state_view.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../../booking/domain/entities/booking.dart';
import '../cubit/owner_bookings_cubit.dart';
import '../cubit/owner_bookings_state.dart';
import '../widgets/manual_booking_sheet.dart';
import '../widgets/owner_booking_card.dart';
import '../widgets/owner_filter_bar.dart';
import '../widgets/owner_stats_header.dart';

class OwnerDashboardPage extends StatelessWidget {
  const OwnerDashboardPage({super.key});

  Future<void> _openManualBookingSheet(
    BuildContext context,
    OwnerBookingsState state,
  ) async {
    if (state.venues.isEmpty) return;
    final cubit = context.read<OwnerBookingsCubit>();
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ManualBookingSheet(
        venues: state.venues,
        cubit: cubit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OwnerBookingsCubit, OwnerBookingsState>(
      listenWhen: (prev, curr) =>
          curr.feedbackMessage != null &&
          curr.feedbackMessage != prev.feedbackMessage,
      listener: (context, state) {
        if (state.feedbackMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: state.feedbackIsError
                  ? AppColors.cancelledText
                  : AppColors.primaryDark,
              content: Text(state.feedbackMessage!),
            ),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          floatingActionButton: state.venues.isNotEmpty
              ? FloatingActionButton.extended(
                  onPressed: () => _openManualBookingSheet(context, state),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('حجز يدوي'),
                )
              : null,
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, OwnerBookingsState state) {
    if (state.status == OwnerBookingsStatus.loading ||
        state.status == OwnerBookingsStatus.initial) {
      return const BookingListShimmer();
    }

    if (state.status == OwnerBookingsStatus.error) {
      return ErrorStateView(
        message: state.errorMessage ?? 'تعذر تحميل لوحة المالك.',
        onRetry: () => context.read<OwnerBookingsCubit>().loadDashboard(),
      );
    }

    final bookings = state.filteredBookings;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<OwnerBookingsCubit>().loadDashboard(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OwnerStatsHeader(
                    totalCount: state.allBookings.length,
                    pendingCount: state.pendingCount,
                    confirmedCount: state.confirmedCount,
                    manualCount: state.manualCount,
                  ),
                  const SizedBox(height: 16),
                  OwnerFilterBar(
                    venues: state.venues,
                    selectedVenueId: state.selectedVenueId,
                    selectedStatus: state.selectedStatus,
                    onVenueChanged: (id) =>
                        context.read<OwnerBookingsCubit>().filterByVenue(id),
                    onStatusChanged: (status) => context
                        .read<OwnerBookingsCubit>()
                        .filterByStatus(status),
                  ),
                ],
              ),
            ),
          ),
          if (bookings.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateView(
                icon: Icons.inbox_outlined,
                title: 'لا توجد حجوزات مطابقة',
                subtitle: state.allBookings.isEmpty
                    ? 'لم يتم تسجيل أي حجوزات بعد. يمكنك إضافة حجز يدوي من الزر بالأسفل.'
                    : 'لا توجد حجوزات تطابق الفلتر الحالي.',
                actionLabel:
                    state.allBookings.isEmpty ? 'إضافة حجز يدوي' : 'إزالة الفلتر',
                onAction: () {
                  if (state.allBookings.isEmpty) {
                    _openManualBookingSheet(context, state);
                  } else {
                    final cubit = context.read<OwnerBookingsCubit>();
                    cubit.filterByVenue(null);
                    cubit.filterByStatus(null);
                  }
                },
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 92),
              sliver: SliverList.separated(
                itemCount: bookings.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final booking = bookings[index];
                  return FadeSlideIn(
                    delay: Duration(milliseconds: 40 * index.clamp(0, 6)),
                    child: OwnerBookingCard(
                      booking: booking,
                      isUpdating: state.updatingBookingId == booking.id,
                      onConfirm: () =>
                          context.read<OwnerBookingsCubit>().updateStatus(
                                bookingId: booking.id,
                                newStatus: BookingStatus.confirmed,
                              ),
                      onComplete: () =>
                          context.read<OwnerBookingsCubit>().updateStatus(
                                bookingId: booking.id,
                                newStatus: BookingStatus.completed,
                              ),
                      onCancel: () =>
                          context.read<OwnerBookingsCubit>().updateStatus(
                                bookingId: booking.id,
                                newStatus: BookingStatus.cancelled,
                              ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
