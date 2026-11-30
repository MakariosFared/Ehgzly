import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';

/// High-FPS (60fps) centered carousel date slider.
///
/// Performance optimizations:
/// - Zero `setState` during scroll: uses `AnimatedBuilder` bound directly to
///   `_pageController` around each item's `Transform.scale` only.
/// - Avoids `Opacity` widgets on scrolling items (no GPU `saveLayer` overhead).
/// - Debounces `onDateSelected` during fast swipes so flinging across multiple
///   days does not spam Supabase queries mid-scroll.
class DateSelectorStrip extends StatefulWidget {
  const DateSelectorStrip({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.daysCount = 30,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final int daysCount;

  @override
  State<DateSelectorStrip> createState() => _DateSelectorStripState();
}

class _DateSelectorStripState extends State<DateSelectorStrip> {
  late final DateTime _today;
  late final PageController _pageController;
  Timer? _debounceTimer;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _activeIndex = _indexForDate(widget.selectedDate);
    _pageController = PageController(
      viewportFraction: 0.28,
      initialPage: _activeIndex,
    );
  }

  @override
  void didUpdateWidget(covariant DateSelectorStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isSameDay(oldWidget.selectedDate, widget.selectedDate)) {
      final targetIndex = _indexForDate(widget.selectedDate);
      if (targetIndex != _activeIndex) {
        _activeIndex = targetIndex;
        if (_pageController.hasClients) {
          _pageController.animateToPage(
            targetIndex,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int _indexForDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final diff = normalized.difference(_today).inDays;
    return diff.clamp(0, widget.daysCount - 1);
  }

  void _onPageChanged(int index) {
    if (index == _activeIndex) return;
    setState(() => _activeIndex = index);

    // Debounce remote slot fetch while user is still swiping through days
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 180), () {
      if (!mounted) return;
      final date = _today.add(Duration(days: index));
      if (!_isSameDay(date, widget.selectedDate)) {
        widget.onDateSelected(date);
      }
    });
  }

  void _onCardTapped(int index) {
    _debounceTimer?.cancel();
    final date = _today.add(Duration(days: index));
    if (_activeIndex != index) {
      setState(() => _activeIndex = index);
    }
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
    if (!_isSameDay(date, widget.selectedDate)) {
      widget.onDateSelected(date);
    }
  }

  Future<void> _pickCustomDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          widget.selectedDate.isBefore(_today) ? _today : widget.selectedDate,
      firstDate: _today,
      lastDate: _today.add(const Duration(days: 90)),
      locale: const Locale('ar', 'EG'),
      helpText: 'اختر تاريخ الحجز',
      cancelText: 'إلغاء',
      confirmText: 'اختيار',
    );
    if (picked != null) {
      final normalized = DateTime(picked.year, picked.month, picked.day);
      widget.onDateSelected(normalized);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedDate = _today.add(Duration(days: _activeIndex));
    final diffFromToday = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
    ).difference(_today).inDays;
    final isBeyondSlider = diffFromToday >= widget.daysCount;
    final headerDate = isBeyondSlider ? widget.selectedDate : displayedDate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Selected Full Arabic Date + Custom Calendar Button
        Row(
          children: [
            Expanded(
              child: Text(
                AppFormatters.fullArabicDate(headerDate),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.primaryDeep,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            InkWell(
              onTap: () => _pickCustomDate(context),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isBeyondSlider
                      ? AppColors.primary
                      : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isBeyondSlider
                        ? AppColors.primary
                        : AppColors.primaryBorder,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 15,
                      color:
                          isBeyondSlider ? Colors.white : AppColors.primaryDark,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'تاريخ آخر',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: isBeyondSlider
                                ? Colors.white
                                : AppColors.primaryDark,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // 60fps Centered Zoom-In / Side Zoom-Out Carousel Slider
        SizedBox(
          height: 104,
          child: PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            itemCount: widget.daysCount,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, index) {
              final date = _today.add(Duration(days: index));
              final isSelected = !isBeyondSlider && index == _activeIndex;

              return AnimatedBuilder(
                animation: _pageController,
                builder: (context, child) {
                  final page = _pageController.hasClients &&
                          _pageController.position.haveDimensions
                      ? (_pageController.page ?? _activeIndex.toDouble())
                      : _activeIndex.toDouble();
                  final distance = (page - index).abs().clamp(0.0, 1.5);
                  final scale = 1.04 - (distance * 0.14); // 1.04 center -> 0.83 sides

                  return Center(
                    child: Transform.scale(
                      scale: scale,
                      child: child,
                    ),
                  );
                },
                child: _DateCard(
                  date: date,
                  isSelected: isSelected,
                  onTap: () => _onCardTapped(index),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DateCard extends StatelessWidget {
  const _DateCard({
    required this.date,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime date;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 82,
        height: 88,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.primary, AppColors.primaryDark],
                )
              : null,
          color: isSelected ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.primaryDark : AppColors.border,
            width: isSelected ? 1.4 : 1,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x33059669),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              AppFormatters.relativeDayLabel(date),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.92)
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              '${date.day}',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 20,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
            Text(
              AppFormatters.arabicMonth(date),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.85)
                        : AppColors.textMuted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
