import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/time_slot.dart';

/// Interactive hourly slot grid showing available, selected, and booked states.
class TimeSlotGrid extends StatelessWidget {
  const TimeSlotGrid({
    super.key,
    required this.slots,
    required this.selectedHour,
    required this.onSlotTap,
  });

  final List<TimeSlot> slots;
  final int? selectedHour;
  final ValueChanged<int> onSlotTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: slots.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.25,
      ),
      itemBuilder: (context, index) {
        final slot = slots[index];
        final isSelected = slot.isAvailable && selectedHour == slot.startHour;

        return _SlotTile(
          slot: slot,
          isSelected: isSelected,
          onTap: slot.isAvailable ? () => onSlotTap(slot.startHour) : null,
        );
      },
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.isSelected,
    this.onTap,
  });

  final TimeSlot slot;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool available = slot.isAvailable;

    final Color bgColor;
    final Color borderColor;
    final Color titleColor;
    final Color subColor;
    final String statusLabel;

    if (slot.isPast) {
      bgColor = AppColors.surfaceSubtle;
      borderColor = AppColors.border;
      titleColor = AppColors.textMuted;
      subColor = AppColors.textMuted;
      statusLabel = 'انتهى الموعد';
    } else if (!available) {
      bgColor = AppColors.surfaceSubtle;
      borderColor = AppColors.border;
      titleColor = AppColors.textMuted;
      subColor = AppColors.cancelledText;
      statusLabel = switch (slot.blockingStatus) {
        BookingStatus.pending => 'محجوز (قيد التأكيد)',
        BookingStatus.completed => 'محجوز (مكتمل)',
        _ => 'محجوز',
      };
    } else if (isSelected) {
      bgColor = AppColors.primary;
      borderColor = AppColors.primaryDark;
      titleColor = Colors.white;
      subColor = Colors.white.withValues(alpha: 0.9);
      statusLabel = 'تم الاختيار';
    } else {
      bgColor = AppColors.surface;
      borderColor = AppColors.primaryBorder;
      titleColor = AppColors.textPrimary;
      subColor = AppColors.primaryDark;
      statusLabel = 'متاح للحجز';
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 1.8 : 1.1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.24),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                AppFormatters.formatSlotRange(slot.startHour, slot.endHour),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: titleColor,
                      fontWeight: FontWeight.w700,
                      decoration:
                          available ? null : TextDecoration.lineThrough,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    !available
                        ? Icons.lock_clock_rounded
                        : isSelected
                            ? Icons.check_circle_rounded
                            : Icons.event_available_rounded,
                    size: 13,
                    color: subColor,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: subColor,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
