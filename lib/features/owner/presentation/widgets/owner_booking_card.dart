import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../booking/domain/entities/booking.dart';

class OwnerBookingCard extends StatelessWidget {
  const OwnerBookingCard({
    super.key,
    required this.booking,
    required this.isUpdating,
    required this.onConfirm,
    required this.onComplete,
    required this.onCancel,
  });

  final Booking booking;
  final bool isUpdating;
  final VoidCallback onConfirm;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final canConfirm = booking.status == BookingStatus.pending;
    final canComplete = booking.status == BookingStatus.confirmed;
    final canCancel = booking.status == BookingStatus.pending ||
        booking.status == BookingStatus.confirmed;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Badges Row: Status + Source
          Row(
            children: [
              BookingStatusBadge(status: booking.status),
              const SizedBox(width: 8),
              BookingSourceBadge(source: booking.source),
              const Spacer(),
              Text(
                AppFormatters.formatPrice(booking.totalPrice),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Venue Name
          Text(
            booking.venueName ?? 'ملعب رياضي',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          // Customer Name & Phone
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.phone_outlined,
                size: 15,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                AppFormatters.formatPhoneLtr(booking.customerPhone),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Date & Time Slot Container
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    AppFormatters.fullArabicDate(booking.bookingDate),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.schedule_rounded,
                  size: 14,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 4),
                Text(
                  AppFormatters.formatSlotRange(
                    booking.startHour,
                    booking.endHour,
                  ),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
          if (booking.notes != null && booking.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'ملاحظات: ${booking.notes}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
          if (canConfirm || canComplete || canCancel) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (canConfirm)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isUpdating ? null : onConfirm,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                      ),
                      icon: isUpdating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: const Text('تأكيد الحجز'),
                    ),
                  ),
                if (canComplete)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isUpdating ? null : onComplete,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.completedText,
                        minimumSize: const Size(0, 42),
                      ),
                      icon: isUpdating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.task_alt_rounded, size: 18),
                      label: const Text('تحديد كمكتمل'),
                    ),
                  ),
                if ((canConfirm || canComplete) && canCancel)
                  const SizedBox(width: 10),
                if (canCancel)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isUpdating ? null : onCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.cancelledText,
                        side:
                            const BorderSide(color: AppColors.cancelledBorder),
                        minimumSize: const Size(0, 42),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('إلغاء'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
