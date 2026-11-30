import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../venues/domain/entities/venue.dart';
import '../cubit/venue_booking_cubit.dart';
import '../cubit/venue_booking_state.dart';

/// Bottom sheet where the customer reviews the selected slot & price,
/// enters their name & phone number, and confirms the booking request.
class BookingConfirmationSheet extends StatefulWidget {
  const BookingConfirmationSheet({
    super.key,
    required this.venue,
    required this.date,
    required this.startHour,
    required this.endHour,
    required this.cubit,
  });

  final Venue venue;
  final DateTime date;
  final int startHour;
  final int endHour;
  final VenueBookingCubit cubit;

  @override
  State<BookingConfirmationSheet> createState() =>
      _BookingConfirmationSheetState();
}

class _BookingConfirmationSheetState extends State<BookingConfirmationSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.cubit.savedCustomerName ?? '');
    _phoneController =
        TextEditingController(text: widget.cubit.savedCustomerPhone ?? '');
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await widget.cubit.submitBooking(
      customerName: _nameController.text,
      customerPhone: _phoneController.text,
      notes: _notesController.text.isEmpty ? null : _notesController.text,
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return BlocProvider.value(
      value: widget.cubit,
      child: Padding(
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
                    'تأكيد طلب الحجز',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'راجع تفاصيل الموعد وأدخل بياناتك لإرسال الطلب فوراً.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  // Summary Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Column(
                      children: [
                        _SummaryRow(
                          icon: Icons.stadium_outlined,
                          label: 'الملعب',
                          value: widget.venue.name,
                        ),
                        const SizedBox(height: 8),
                        _SummaryRow(
                          icon: Icons.calendar_today_rounded,
                          label: 'التاريخ',
                          value: AppFormatters.fullArabicDate(widget.date),
                        ),
                        const SizedBox(height: 8),
                        _SummaryRow(
                          icon: Icons.schedule_rounded,
                          label: 'الموعد',
                          value: AppFormatters.formatSlotRange(
                            widget.startHour,
                            widget.endHour,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Divider(color: AppColors.primaryBorder),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'الإجمالي (${widget.endHour - widget.startHour} ${(widget.endHour - widget.startHour) == 1 ? 'ساعة' : (widget.endHour - widget.startHour) == 2 ? 'ساعتان' : 'ساعات'} • دفع عند الملعب)',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AppFormatters.formatPrice(
                                widget.venue.pricePerHour *
                                    (widget.endHour - widget.startHour),
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Inline Error Banner (especially for concurrency conflicts)
                  BlocBuilder<VenueBookingCubit, VenueBookingState>(
                    buildWhen: (prev, curr) =>
                        prev.submitStatus != curr.submitStatus ||
                        prev.submitMessage != curr.submitMessage,
                    builder: (context, state) {
                      if (state.submitStatus == SubmitBookingStatus.failure &&
                          state.submitMessage != null) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.cancelledBg,
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: AppColors.cancelledBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.cancelledText,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  state.submitMessage!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: AppColors.cancelledText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  // Name Input
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'الاسم الكامل',
                      hintText: 'مثال: أحمد محمد',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().length < 2) {
                        return 'يرجى إدخال اسم صحيح لا يقل عن حرفين';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  // Phone Input
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'رقم الهاتف',
                      hintText: '01012345678',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (value) {
                      final cleaned = value?.trim() ?? '';
                      if (cleaned.length < 8) {
                        return 'يرجى إدخال رقم هاتف صحيح (8 أرقام على الأقل)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  // Optional Notes
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات إضافية (اختياري)',
                      hintText: 'مثال: نحتاج كرة إضافية أو مرايل',
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Submit Button
                  BlocBuilder<VenueBookingCubit, VenueBookingState>(
                    buildWhen: (prev, curr) =>
                        prev.submitStatus != curr.submitStatus,
                    builder: (context, state) {
                      final isSubmitting =
                          state.submitStatus == SubmitBookingStatus.submitting;
                      return ElevatedButton(
                        onPressed: isSubmitting ? null : _onSubmit,
                        child: isSubmitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('تأكيد طلب الحجز'),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryDark),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}
