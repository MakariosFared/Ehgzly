import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../booking/presentation/widgets/date_selector_strip.dart';
import '../../../venues/domain/entities/venue.dart';
import '../cubit/owner_bookings_cubit.dart';

/// Bottom sheet allowing the owner to add a manual booking (e.g. phone/walk-in)
/// that immediately locks the slot in the single source of truth (`bookings`).
class ManualBookingSheet extends StatefulWidget {
  const ManualBookingSheet({
    super.key,
    required this.venues,
    required this.cubit,
  });

  final List<Venue> venues;
  final OwnerBookingsCubit cubit;

  @override
  State<ManualBookingSheet> createState() => _ManualBookingSheetState();
}

class _ManualBookingSheetState extends State<ManualBookingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  late Venue _selectedVenue;
  late DateTime _selectedDate;
  int? _selectedHour;
  Set<int> _bookedHours = const {};
  bool _loadingSlots = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedVenue = widget.venues.first;
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _loadBookedHours();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadBookedHours() async {
    setState(() {
      _loadingSlots = true;
      _selectedHour = null;
      _errorMessage = null;
    });
    try {
      final booked = await widget.cubit.getBookedHours(
        venueId: _selectedVenue.id,
        date: _selectedDate,
      );
      if (!mounted) return;
      setState(() {
        _bookedHours = booked;
        _loadingSlots = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingSlots = false;
        _errorMessage = 'تعذر تحميل المواعيد المتاحة للملعب.';
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedHour == null) {
      setState(() => _errorMessage = 'يرجى اختيار ساعة متاحة للحجز.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final error = await widget.cubit.createManualBooking(
      venueId: _selectedVenue.id,
      bookingDate: _selectedDate,
      startHour: _selectedHour!,
      customerName: _nameController.text,
      customerPhone: _phoneController.text,
      notes: _notesController.text.isEmpty ? null : _notesController.text,
    );

    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitting = false;
        _errorMessage = error;
      });
      await _loadBookedHours();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hours = List.generate(
      _selectedVenue.closeHour - _selectedVenue.openHour,
      (i) => _selectedVenue.openHour + i,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'إضافة حجز يدوي',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'يُثبّت الموعد فوراً كحجز مؤكد ويمنع أي حجز متعارض من التطبيق.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                // Venue Dropdown
                DropdownButtonFormField<Venue>(
                  initialValue: _selectedVenue,
                  decoration: const InputDecoration(
                    labelText: 'اختر الملعب',
                    prefixIcon: Icon(Icons.stadium_outlined),
                  ),
                  items: widget.venues
                      .map(
                        (v) => DropdownMenuItem<Venue>(
                          value: v,
                          child: Text(
                            '${v.name} (${AppFormatters.formatPrice(v.pricePerHour)})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (venue) {
                    if (venue == null) return;
                    setState(() => _selectedVenue = venue);
                    _loadBookedHours();
                  },
                ),
                const SizedBox(height: 16),
                // Date Selector
                Text(
                  'اختر اليوم',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                DateSelectorStrip(
                  selectedDate: _selectedDate,
                  onDateSelected: (date) {
                    setState(() => _selectedDate = date);
                    _loadBookedHours();
                  },
                ),
                const SizedBox(height: 16),
                // Slot Chips
                Text(
                  'اختر الموعد المتاح',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                if (_loadingSlots)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: hours.map((hour) {
                      final now = DateTime.now();
                      final isToday = _selectedDate.year == now.year &&
                          _selectedDate.month == now.month &&
                          _selectedDate.day == now.day;
                      final isPast = isToday && hour <= now.hour;
                      final isBooked = _bookedHours.contains(hour);
                      final isDisabled = isPast || isBooked;
                      final isSelected = !isDisabled && _selectedHour == hour;
                      return ChoiceChip(
                        label: Text(
                          isPast
                              ? '${AppFormatters.formatHour(hour)} (انتهى)'
                              : isBooked
                                  ? '${AppFormatters.formatHour(hour)} (محجوز)'
                                  : AppFormatters.formatSlotRange(
                                      hour,
                                      hour + 1,
                                    ),
                        ),
                        selected: isSelected,
                        onSelected: isDisabled
                            ? null
                            : (_) => setState(() => _selectedHour = hour),
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: isDisabled
                              ? AppColors.textMuted
                              : isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 16),
                if (_errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.cancelledBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cancelledBorder),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.cancelledText,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'اسم العميل',
                    hintText: 'مثال: كريم سامي',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'يرجى إدخال اسم العميل'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'رقم هاتف العميل',
                    hintText: '01098765432',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().length < 8)
                      ? 'يرجى إدخال رقم هاتف صحيح'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات (اختياري)',
                    hintText: 'مثال: حجز هاتفي — دفع عربون',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text('تثبيت الحجز اليدوي الآن'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
