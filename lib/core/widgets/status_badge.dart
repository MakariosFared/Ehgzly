import 'package:flutter/material.dart';

import '../../features/booking/domain/entities/booking.dart';
import '../theme/app_colors.dart';

/// Semantic pill badge displaying booking status with a colored status dot.
class BookingStatusBadge extends StatelessWidget {
  const BookingStatusBadge({
    super.key,
    required this.status,
  });

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, textColor, bgColor, borderColor) = switch (status) {
      BookingStatus.pending => (
          'قيد الانتظار',
          AppColors.pendingText,
          AppColors.pendingBg,
          AppColors.pendingBorder,
        ),
      BookingStatus.confirmed => (
          'مؤكد',
          AppColors.confirmedText,
          AppColors.confirmedBg,
          AppColors.confirmedBorder,
        ),
      BookingStatus.cancelled => (
          'ملغي',
          AppColors.cancelledText,
          AppColors.cancelledBg,
          AppColors.cancelledBorder,
        ),
      BookingStatus.completed => (
          'مكتمل',
          AppColors.completedText,
          AppColors.completedBg,
          AppColors.completedBorder,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: textColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 11.5,
                  color: textColor,
                ),
          ),
        ],
      ),
    );
  }
}

/// Pill badge clarifying whether a booking came from the App or Owner Manual entry.
class BookingSourceBadge extends StatelessWidget {
  const BookingSourceBadge({
    super.key,
    required this.source,
  });

  final BookingSource source;

  @override
  Widget build(BuildContext context) {
    final isManual = source == BookingSource.manual;
    final textColor =
        isManual ? AppColors.manualSourceText : AppColors.appSourceText;
    final bgColor = isManual ? AppColors.manualSourceBg : AppColors.appSourceBg;
    final icon =
        isManual ? Icons.edit_calendar_rounded : Icons.smartphone_rounded;
    final label = isManual ? 'حجز يدوي' : 'من التطبيق';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 11,
                  color: textColor,
                ),
          ),
        ],
      ),
    );
  }
}
