import 'package:dio/dio.dart';
import 'failure.dart';

/// معالج مركزي لتحويل أخطاء Dio والاستثناءات إلى كائنات Failure موحدة باللغة العربية
class ErrorHandler {
  static Failure handle(dynamic error) {
    if (error is Failure) {
      return error;
    }

    if (error is DioException) {
      return _handleDioError(error);
    }

    return ServerFailure(error?.toString() ?? 'حدث خطأ غير متوقع، يرجى المحاولة لاحقاً');
  }

  static Failure _handleDioError(DioException error) {
    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;

    // استخراج رسالة الخطأ المرجعة من الباك إيند إن وُجدت
    String? backendMessage;
    if (responseData is Map<String, dynamic>) {
      // الحالة 1: { "detail": "رسالة" }
      if (responseData['detail'] is String) {
        backendMessage = responseData['detail'] as String;
      }
      // الحالة 2: { "detail": {"detail": "رسالة"} } (nested من DRF ValidationError)
      else if (responseData['detail'] is Map) {
        final inner = responseData['detail'] as Map;
        if (inner['detail'] != null) {
          backendMessage = inner['detail'].toString();
        } else {
          backendMessage = inner.values.first.toString();
        }
      }
      // الحالة 3: { "account_status": "رسالة" } أو { "organization": "رسالة" }
      else if (responseData['error'] != null) {
        backendMessage = responseData['error'].toString();
      } else if (responseData['message'] != null) {
        backendMessage = responseData['message'].toString();
      } else if (responseData['non_field_errors'] != null) {
        final list = responseData['non_field_errors'];
        if (list is List && list.isNotEmpty) backendMessage = list.first.toString();
      } else {
        // أول حقل في الـ Map (validation field errors)
        for (final key in responseData.keys) {
          final val = responseData[key];
          if (val is String && val.isNotEmpty) {
            backendMessage = val;
            break;
          } else if (val is List && val.isNotEmpty) {
            backendMessage = val.first.toString();
            break;
          }
        }
      }
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkFailure('انتهت مهلة الاتصال بالخادم، يرجى المحاولة مرة أخرى');

      case DioExceptionType.connectionError:
        return const NetworkFailure('لا يمكن الاتصال بالخادم، تأكد من تشغيل الباك إيند وتوفر الإنترنت');

      case DioExceptionType.badResponse:
        if (statusCode == 401) {
          return AuthFailure(
            backendMessage ?? 'بيانات الدخول غير صحيحة أو انتهت صلاحية الجلسة',
            statusCode: statusCode,
          );
        } else if (statusCode == 403) {
          return AuthFailure(
            backendMessage ?? 'ليس لديك الصلاحيات المطلوبة لهذه العملية',
            statusCode: statusCode,
          );
        } else if (statusCode == 404) {
          return ServerFailure(
            backendMessage ?? 'العنصر المطلوب غير موجود على الخادم',
            statusCode: statusCode,
          );
        } else if (statusCode == 400) {
          return ValidationFailure(
            backendMessage ?? 'البيانات المرسلة غير صحيحة أو غير مكتملة',
            statusCode: statusCode,
          );
        } else if (statusCode != null && statusCode >= 500) {
          return ServerFailure(
            backendMessage ?? 'حدث خطأ في الخادم الداخلي (500)، يرجى التواصل مع الدعم الفني',
            statusCode: statusCode,
          );
        }
        return ServerFailure(backendMessage ?? 'حدث خطأ غير متوقع أثناء معالجة الطلب', statusCode: statusCode);

      case DioExceptionType.cancel:
        return const ServerFailure('تم إلغاء الطلب من قبل المستخدم');

      default:
        return ServerFailure(backendMessage ?? 'حدث خطأ غير معروف في شبكة الاتصال');
    }
  }
}
