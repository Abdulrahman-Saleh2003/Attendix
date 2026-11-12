import '../constants/api_endpoints.dart';

/// إعدادات وتكوين النظام العامة (App Configuration)
class AppConfig {
  static const String appName = 'بصمتي - Attendix';
  static const String appVersion = '1.0.0';

  // مهل الاتصال بالشبكة
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // النطاق الجغرافي المسموح به افتراضياً (بالمتر)
  static const double defaultGeofenceRadiusM = 150.0;

  // الرابط الأساسي
  static String get baseUrl => ApiEndpoints.baseUrl;
}
