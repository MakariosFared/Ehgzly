import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/animated_entrance.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_state_view.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../cubit/my_bookings_cubit.dart';
import '../cubit/my_bookings_state.dart';
import '../widgets/booking_card.dart';

class MyBookingsPage extends StatelessWidget {
  const MyBookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MyBookingsCubit, MyBookingsState>(
      listenWhen: (prev, curr) =>
          curr.actionFeedback != null &&
          curr.actionFeedback != prev.actionFeedback,
      listener: (context, state) {
        if (state.actionFeedback != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.actionFeedback!)),
          );
        }
      },
      builder: (context, state) {
        if (state.status == MyBookingsStatus.loading ||
            state.status == MyBookingsStatus.initial) {
          return const BookingListShimmer();
        }

        if (state.status == MyBookingsStatus.error) {
          return ErrorStateView(
            message: state.errorMessage ?? 'تعذر تحميل حجوزاتك.',
            onRetry: () => context.read<MyBookingsCubit>().loadBookings(),
          );
        }

        if (state.bookings.isEmpty) {
          return EmptyStateView(
            icon: Icons.event_note_rounded,
            title: 'لا توجد حجوزات حتى الآن',
            subtitle:
                'اختر ملعبك المفضل وحدد الموعد المناسب، وستظهر هنا جميع حجوزاتك مع تحديث لحظي لحالتها.',
            actionLabel: 'تصفح الملاعب',
            onAction: () => context.go('/client/venues'),
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => context.read<MyBookingsCubit>().loadBookings(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: state.bookings.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primaryBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.sync_rounded,
                        size: 18,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'تُحدَّث حالة حجوزاتك لحظياً فور تأكيدها أو إلغائها من قِبل المالك.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.primaryDeep,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final booking = state.bookings[index - 1];
              return FadeSlideIn(
                delay: Duration(milliseconds: 45 * ((index - 1).clamp(0, 6))),
                child: ClientBookingCard(
                  booking: booking,
                  isCancelling: state.cancellingId == booking.id,
                  onCancel: () =>
                      context.read<MyBookingsCubit>().cancelBooking(booking.id),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
