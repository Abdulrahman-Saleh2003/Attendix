import 'package:geolocator/geolocator.dart';

class LocationResult {
  final double latitude;
  final double longitude;
  final double accuracy;
  final String? error;

  LocationResult({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.error,
  });

  bool get isSuccess => error == null;
}

class LocationService {
  Future<LocationResult> getCurrentLocation() async {
    try {
      // 1. التحقق من تفعيل خدمة الـ GPS في الهاتف
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // محاولة فتح نافذة إعدادات الموقع
        await Geolocator.openLocationSettings();
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          return LocationResult(
            latitude: 0,
            longitude: 0,
            accuracy: 0,
            error: 'خدمة الموقع (GPS) مغلقة على الهاتف. يرجى تفعيل زر الموقع في شريط الإشعارات.',
          );
        }
      }

      // 2. التحقق من الصلاحيات وطلبها إذا لم تكن ممنوحة
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return LocationResult(
            latitude: 0,
            longitude: 0,
            accuracy: 0,
            error: 'تم رفض إذن الوصول للموقع الجغرافي. يرجى الموافقة على الإذن عند طلبه.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        return LocationResult(
          latitude: 0,
          longitude: 0,
          accuracy: 0,
          error: 'تم رفض إذن الموقع بشكل دائم. تم فتح إعدادات التطبيق لتمكين إذن الموقع يدوياً.',
        );
      }

      // 3. جلب الإحداثيات الحالية (محاولة بدقة متوسطة/عالية أولاً ثم آخر موقع معروف كـ Fallback)
      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (_) {
        try {
          position = await Geolocator.getLastKnownPosition();
        } catch (_) {}
      }

      if (position != null) {
        return LocationResult(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy,
        );
      }

      return LocationResult(
        latitude: 0,
        longitude: 0,
        accuracy: 0,
        error: 'تعذر التقاط إشارة الأقمار الصناعية GPS حالياً. يرجى التأكد من تشغيل الـ GPS أو كتابة الإحداثيات يدوياً.',
      );
    } catch (e) {
      final errorStr = e.toString();
      if (errorStr.contains('PermissionDefinitionsNotFoundException') ||
          errorStr.contains('No location permissions are defined in the manifest')) {
        return LocationResult(
          latitude: 0,
          longitude: 0,
          accuracy: 0,
          error: 'يرجى إيقاف التطبيق وإعادة تشغيله (Stop & Run) لتطبيق أذونات الـ Manifest في أندرويد.',
        );
      }

      return LocationResult(
        latitude: 0,
        longitude: 0,
        accuracy: 0,
        error: 'تعذر الوصول للموقع: $e',
      );
    }
  }
}
