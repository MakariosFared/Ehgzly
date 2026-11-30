import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/time_slot.dart';

/// Allows a customer to manually choose a custom contiguous time range
/// (e.g., 8:00 PM -> 10:00 PM) strictly validated against the venue's
/// operating hours and live available (unbooked, non-past) slots.
class ManualTimeRangePicker extends StatefulWidget {
  const ManualTimeRangePicker({
    super.key,
    required this.slots,
    required this.pricePerHour,
    required this.selectedStartHour,
    required this.selectedEndHour,
    required this.onRangeValid,
    required this.onRangeInvalid,
  });

  final List<TimeSlot> slots;
  final double pricePerHour;
  final int? selectedStartHour;
  final int? selectedEndHour;
  final void Function(int startHour, int endHour) onRangeValid;
  final VoidCallback onRangeInvalid;

  @override
  State<ManualTimeRangePicker> createState() => _ManualTimeRangePickerState();
}

class _ManualTimeRangePickerState extends State<ManualTimeRangePicker> {
  int? _fromHour;
  int? _toHour;

  @override
  void initState() {
    super.initState();
    _syncFromProps();
  }

  @override
  void didUpdateWidget(covariant ManualTimeRangePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slots != widget.slots) {
      _validateAndNotify(_fromHour, _toHour, postFrame: true);
    }
  }

  void _syncFromProps() {
    _fromHour = widget.selectedStartHour;
    _toHour = widget.selectedEndHour;
  }

  String? _validationError(int? from, int? to) {
    if (from == null || to == null) return null;
    if (to <= from) {
      return 'يجب أن يكون وقت النهاية بعد وقت البداية.';
    }

    final slotByStart = {for (final s in widget.slots) s.startHour: s};
    for (int h = from; h < to; h++) {
      final slot = slotByStart[h];
      if (slot == null) {
        return 'الساعة ${AppFormatters.formatHour(h)} خارج ساعات عمل الملعب.';
      }
      if (slot.isPast) {
        return 'الساعة ${AppFormatters.formatHour(h)} انتهى وقتها بالفعل.';
      }
      if (!slot.isAvailable) {
        return 'الساعة ${AppFormatters.formatHour(h)} محجوزة بالفعل ضمن الفترة المختارة.';
      }
    }
    return null;
  }

  void _validateAndNotify(int? from, int? to, {bool postFrame = false}) {
    void dispatch() {
      if (!mounted) return;
      if (from != null && to != null && _validationError(from, to) == null) {
        widget.onRangeValid(from, to);
      } else {
        widget.onRangeInvalid();
      }
    }

    if (postFrame) {
      WidgetsBinding.instance.addPostFrameCallback((_) => dispatch());
    } else {
      dispatch();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slots.isEmpty) return const SizedBox.shrink();

    final openHour = widget.slots.first.startHour;
    final closeHour = widget.slots.last.endHour;
    final availableStartSlots =
        widget.slots.where((s) => s.isAvailable).toList();

    if (availableStartSlots.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_busy_rounded, color: AppColors.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'لا توجد مواعيد متاحة في هذا اليوم للحجز اليدوي. جرّب اختيار يوم آخر.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }

    // Valid end hours from openHour + 1 up to closeHour
    final startOptions = List.generate(closeHour - openHour, (i) => openHour + i);
    final endOptions =
        List.generate(closeHour - openHour, (i) => openHour + i + 1);
    final slotMap = {for (final s in widget.slots) s.startHour: s};

    final error = _validationError(_fromHour, _toHour);
    final isValid = _fromHour != null && _toHour != null && error == null;
    final hours = isValid ? (_toHour! - _fromHour!) : 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'اختر الفترة الزمنية يدوياً (مثلاً من 8:00 م إلى 10:00 م)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue:
                      startOptions.contains(_fromHour) ? _fromHour : null,
                  decoration: const InputDecoration(
                    labelText: 'من الساعة',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  items: startOptions.map((h) {
                    final slot = slotMap[h];
                    final available = slot?.isAvailable ?? false;
                    return DropdownMenuItem<int>(
                      value: h,
                      enabled: available,
                      child: Text(
                        available
                            ? AppFormatters.formatHour(h)
                            : '${AppFormatters.formatHour(h)} (${slot?.isPast == true ? 'انتهى' : 'محجوز'})',
                        style: TextStyle(
                          color: available
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                          fontWeight:
                              available ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    // Auto-pick the next hour if _toHour is null or <= val
                    final nextTo = (_toHour == null || _toHour! <= val)
                        ? (val + 1 <= closeHour ? val + 1 : closeHour)
                        : _toHour;
                    setState(() {
                      _fromHour = val;
                      _toHour = nextTo;
                    });
                    _validateAndNotify(_fromHour, _toHour);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: endOptions.contains(_toHour) ? _toHour : null,
                  decoration: const InputDecoration(
                    labelText: 'إلى الساعة',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  items: endOptions.map((h) {
                    final validAfterStart = _fromHour == null || h > _fromHour!;
                    return DropdownMenuItem<int>(
                      value: h,
                      enabled: validAfterStart,
                      child: Text(
                        AppFormatters.formatHour(h),
                        style: TextStyle(
                          color: validAfterStart
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                          fontWeight: validAfterStart
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() => _toHour = val);
                    _validateAndNotify(_fromHour, _toHour);
                  },
                ),
              ),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.cancelledBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cancelledBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppColors.cancelledText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      error,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.cancelledText,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (isValid) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'متاح للحجز: ${AppFormatters.formatSlotRange(_fromHour!, _toHour!)} ($hours ${hours == 1 ? 'ساعة' : hours == 2 ? 'ساعتان' : 'ساعات'})',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.primaryDeep,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  Text(
                    AppFormatters.formatPrice(widget.pricePerHour * hours),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
