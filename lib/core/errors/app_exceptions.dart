/// استثناءات عامة يتم إلقاؤها في طبقة مصادر البيانات (Data Sources)
class AppException implements Exception {
  final String message;
  final int? statusCode;

  const AppException([this.message = '', this.statusCode]);

  @override
  String toString() => message;
}

class ServerException extends AppException {
  const ServerException([super.message = '', super.statusCode]);
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'تعذر الاتصال بالخادم، يرجى التحقق من اتصال الإنترنت']);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'انتهت جلستك، يرجى إعادة تسجيل الدخول',
    super.statusCode = 401,
  ]);
}

class ForbiddenException extends AppException {
  const ForbiddenException([
    super.message = 'ليس لديك الصلاحية الكافية لتنفيذ هذا الإجراء',
    super.statusCode = 403,
  ]);
}

class NotFoundException extends AppException {
  const NotFoundException([
    super.message = 'العنصر المطلوب غير موجود',
    super.statusCode = 404,
  ]);
}

class GeofenceException extends AppException {
  const GeofenceException([super.message = 'أنت خارج النطاق الجغرافي المحدد للمقر']);
}

class BiometricAuthException extends AppException {
  const BiometricAuthException([super.message = 'فشلت المصادقة البيومترية']);
}
