import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class OwnerStatsHeader extends StatelessWidget {
  const OwnerStatsHeader({
    super.key,
    required this.totalCount,
    required this.pendingCount,
    required this.confirmedCount,
    required this.manualCount,
  });

  final int totalCount;
  final int pendingCount;
  final int confirmedCount;
  final int manualCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'قيد الانتظار',
            value: '$pendingCount',
            color: AppColors.pendingText,
            bgColor: AppColors.pendingBg,
            icon: Icons.hourglass_top_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            label: 'مؤكد',
            value: '$confirmedCount',
            color: AppColors.confirmedText,
            bgColor: AppColors.confirmedBg,
            icon: Icons.verified_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            label: 'يدوي',
            value: '$manualCount',
            color: AppColors.manualSourceText,
            bgColor: AppColors.manualSourceBg,
            icon: Icons.edit_calendar_rounded,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final Color bgColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
