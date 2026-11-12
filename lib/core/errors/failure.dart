/// كلاس أساسي يمثل أي إخفاق أو خطأ يحدث في طبقات النظام
abstract class Failure {
  final String message;
  final int? statusCode;

  const Failure(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// أخطاء قادمة من خادم الـ API أو اتصال الويب
class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.statusCode});
}

/// أخطاء انقطاع شبكة الإنترنت أو انتهاء مهلة الاتصال
class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.statusCode});
}

/// أخطاء الصلاحيات والمصادقة (انتهاء التوكن، بيانات دخول خاطئة، إلخ)
class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.statusCode});
}

/// أخطاء إدخال البيانات والتحقق من صحتها (Validation)
class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.statusCode});
}

/// أخطاء خدمات الموقع الجغرافي ونطاق الـ Geofencing
class LocationFailure extends Failure {
  const LocationFailure(super.message, {super.statusCode});
}

/// أخطاء البصمة والمصادقة البيومترية
class BiometricFailure extends Failure {
  const BiometricFailure(super.message, {super.statusCode});
}

/// أخطاء التخزين المؤقت المحلي (SharedPreferences / Cache)
class CacheFailure extends Failure {
  const CacheFailure(super.message, {super.statusCode});
}
