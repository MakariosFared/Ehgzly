import 'package:intl/intl.dart';

/// Arabic-friendly date, time slot, price, and phone formatters.
abstract final class AppFormatters {
  static const List<String> _arabicWeekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _arabicMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// Formats a [DateTime] into ISO `YYYY-MM-DD` for Supabase `date` columns.
  static String toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses an ISO `YYYY-MM-DD` date string into a local date-only [DateTime].
  static DateTime parseIsoDate(String iso) {
    final parts = iso.split('-');
    if (parts.length != 3) return DateTime.now();
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Returns weekday name in Arabic (e.g., "السبت").
  static String arabicWeekday(DateTime date) {
    return _arabicWeekdays[date.weekday - 1];
  }

  /// Returns short day label ("اليوم", "غداً", or weekday).
  static String relativeDayLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'اليوم';
    if (diff == 1) return 'غداً';
    return arabicWeekday(date);
  }

  /// Returns full Arabic date (e.g., "السبت، 29 نوفمبر").
  static String fullArabicDate(DateTime date) {
    final weekday = arabicWeekday(date);
    final month = _arabicMonths[date.month - 1];
    return '$weekday، ${date.day} $month';
  }

  /// Returns short Arabic month name (e.g., "نوفمبر").
  static String arabicMonth(DateTime date) {
    return _arabicMonths[date.month - 1];
  }

  /// Formats an hour (0..24) in 12-hour Arabic format (e.g., "6:00 م", "12:00 ص").
  static String formatHour(int hour) {
    final normalized = hour % 24;
    final period = normalized >= 12 ? 'م' : 'ص';
    final displayHour = normalized % 12 == 0 ? 12 : normalized % 12;
    return '$displayHour:00 $period';
  }

  /// Formats an hourly slot range (e.g., "6:00 م - 7:00 م").
  static String formatSlotRange(int startHour, int endHour) {
    return '${formatHour(startHour)} - ${formatHour(endHour)}';
  }

  /// Formats price in Egyptian Pounds (e.g., "350 ج.م").
  static String formatPrice(double amount) {
    final formatted = NumberFormat('#,##0', 'en_US').format(amount.round());
    return '\u200E$formatted ج.م';
  }

  /// Wraps phone numbers in LTR isolate so digits and '+' never flip in RTL.
  static String formatPhoneLtr(String phone) {
    return '\u200E${phone.trim()}';
  }
}
