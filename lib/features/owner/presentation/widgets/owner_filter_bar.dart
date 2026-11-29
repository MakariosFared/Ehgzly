import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../booking/domain/entities/booking.dart';
import '../../../venues/domain/entities/venue.dart';

class OwnerFilterBar extends StatelessWidget {
  const OwnerFilterBar({
    super.key,
    required this.venues,
    required this.selectedVenueId,
    required this.selectedStatus,
    required this.onVenueChanged,
    required this.onStatusChanged,
  });

  final List<Venue> venues;
  final String? selectedVenueId;
  final BookingStatus? selectedStatus;
  final ValueChanged<String?> onVenueChanged;
  final ValueChanged<BookingStatus?> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status Filter Row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterPill(
                label: 'الكل',
                selected: selectedStatus == null,
                onTap: () => onStatusChanged(null),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'قيد الانتظار',
                selected: selectedStatus == BookingStatus.pending,
                onTap: () => onStatusChanged(BookingStatus.pending),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'مؤكد',
                selected: selectedStatus == BookingStatus.confirmed,
                onTap: () => onStatusChanged(BookingStatus.confirmed),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'مكتمل',
                selected: selectedStatus == BookingStatus.completed,
                onTap: () => onStatusChanged(BookingStatus.completed),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'ملغي',
                selected: selectedStatus == BookingStatus.cancelled,
                onTap: () => onStatusChanged(BookingStatus.cancelled),
              ),
            ],
          ),
        ),
        if (venues.isNotEmpty) ...[
          const SizedBox(height: 10),
          // Venue Filter Dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                isExpanded: true,
                value: selectedVenueId,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                hint: const Text('جميع الملاعب'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('جميع الملاعب'),
                  ),
                  ...venues.map(
                    (v) => DropdownMenuItem<String?>(
                      value: v.id,
                      child: Text(
                        v.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: onVenueChanged,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 12.5,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
        ),
      ),
    );
  }
}
