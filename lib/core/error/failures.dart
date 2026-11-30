import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Base domain failure with a user-facing Arabic message and optional error code.
class AppFailure extends Equatable implements Exception {
  const AppFailure({
    required this.message,
    this.code,
  });

  final String message;
  final String? code;

  bool get isSlotConflict => code == 'SLOT_ALREADY_BOOKED';

  factory AppFailure.fromException(Object error) {
    if (error is AppFailure) return error;

    if (error is PostgrestException) {
      if (error.code == '23505' || error.code == '23P01') {
        return const AppFailure(
          code: 'SLOT_ALREADY_BOOKED',
          message:
              'عذراً، هذا الموعد محجوز بالفعل أو تم حجزه للتو. يرجى اختيار موعد آخر.',
        );
      }
      if (error.code == '42501') {
        return const AppFailure(
          code: 'PERMISSION_DENIED',
          message: 'غير مصرح بتنفيذ هذا الإجراء.',
        );
      }
      if (error.code == 'PGRST202' || error.code == '42P01') {
        return const AppFailure(
          code: 'SCHEMA_NOT_READY',
          message:
              'قاعدة البيانات غير مهيأة بعد. يرجى تشغيل ملف الـ SQL Migration على مشروع Supabase.',
        );
      }
      return AppFailure(
        code: error.code,
        message: 'حدث خطأ في الاتصال بقاعدة البيانات. يرجى المحاولة مرة أخرى.',
      );
    }

    return const AppFailure(
      code: 'UNKNOWN_ERROR',
      message: 'تعذر إتمام الطلب. تحقق من اتصالك بالإنترنت وحاول مجدداً.',
    );
  }

  @override
  List<Object?> get props => [message, code];

  @override
  String toString() => 'AppFailure(code: $code, message: $message)';
}
