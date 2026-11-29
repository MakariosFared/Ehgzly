import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AppMode { client, owner }

/// Smooth animated segmented pill switcher placed at the top of the app
/// for instant switching between Customer mode (وضع العميل) and Owner mode (وضع المالك).
class ModeSwitcherBar extends StatelessWidget {
  const ModeSwitcherBar({
    super.key,
    required this.currentMode,
    required this.onModeChanged,
  });

  final AppMode currentMode;
  final ValueChanged<AppMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeTab(
            label: 'وضع العميل',
            icon: Icons.sports_soccer_rounded,
            selected: currentMode == AppMode.client,
            onTap: () => onModeChanged(AppMode.client),
          ),
          const SizedBox(width: 4),
          _ModeTab(
            label: 'وضع المالك',
            icon: Icons.storefront_rounded,
            selected: currentMode == AppMode.owner,
            onTap: () => onModeChanged(AppMode.owner),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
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
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.22),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 12.5,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
