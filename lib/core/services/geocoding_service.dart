import 'dart:math';
import 'package:dio/dio.dart';

class GeocodingService {
  static final Map<String, String> _cache = {};
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 6),
      headers: {
        'User-Agent': 'AttendixApp/1.0 (Smart Attendance & Workforce Management)',
        'Accept-Language': 'ar',
      },
    ),
  );

  /// تحويل الإحداثيات الجغرافية (Latitude, Longitude) إلى اسم موقع وعنوان مقروء بالعربية
  /// مثال: "سوريا، دمشق، البرامكة، شارع الثورة" أو "السعودية، الرياض، العليا"
  static Future<String> getAddressFromCoordinates({
    required double latitude,
    required double longitude,
    double? worksiteLat,
    double? worksiteLng,
    double worksiteRadius = 100.0,
    String? worksiteName,
  }) async {
    // 1. إذا كانت الإحداثيات غير صالحة أو صفرية
    if (latitude == 0 && longitude == 0) {
      return 'الموقع غير محدد';
    }

    // 2. إذا كان الموظف داخل مقر الشركة المعتمد
    if (worksiteLat != null && worksiteLng != null) {
      final distance = calculateDistanceInMeters(
        latitude,
        longitude,
        worksiteLat,
        worksiteLng,
      );
      if (distance <= worksiteRadius) {
        return worksiteName?.isNotEmpty == true
            ? '$worksiteName (مقر الشركة المعتمد)'
            : 'مقر الشركة الرئيسي';
      }
    }

    // 3. التحقق من الذاكرة المؤقتة (Cache)
    final cacheKey = '${latitude.toStringAsFixed(4)}_${longitude.toStringAsFixed(4)}';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    // 4. استدعاء خدمة الخرائط المجانية ذات الدعم العربي OpenStreetMap Reverse Geocoding
    try {
      final url = 'https://nominatim.openstreetmap.org/reverse?format=json&lat=$latitude&lon=$longitude&zoom=18&addressdetails=1&accept-language=ar';
      final response = await _dio.get(url);

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data is Map && data.containsKey('address')) {
          final addr = data['address'] as Map<String, dynamic>;

          final country = addr['country']?.toString();
          final city = addr['city']?.toString() ?? addr['town']?.toString() ?? addr['county']?.toString() ?? addr['state']?.toString();
          final suburb = addr['suburb']?.toString() ?? addr['neighbourhood']?.toString() ?? addr['quarter']?.toString();
          final road = addr['road']?.toString() ?? addr['pedestrian']?.toString() ?? addr['street']?.toString();

          final parts = <String>[];
          if (country != null && country.isNotEmpty) parts.add(country);
          if (city != null && city.isNotEmpty && city != country) parts.add(city);
          if (suburb != null && suburb.isNotEmpty && suburb != city) parts.add(suburb);
          if (road != null && road.isNotEmpty && road != suburb) parts.add(road);

          if (parts.isNotEmpty) {
            final formatted = parts.join('، ');
            _cache[cacheKey] = formatted;
            return formatted;
          }
        }

        if (data is Map && data.containsKey('display_name')) {
          final raw = data['display_name'].toString();
          final shortName = raw.split(', ').take(4).join('، ');
          _cache[cacheKey] = shortName;
          return shortName;
        }
      }
    } catch (_) {
      // في حال عدم توفر اتصال بالإنترنت أو انتهاء المهلة
    }

    final fallback = 'إحداثيات: ${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
    return fallback;
  }

  /// حساب المسافة بين نقطتين بالأمتار (Haversine Formula)
  static double calculateDistanceInMeters(double lat1, double lon1, double lat2, double lon2) {
    const double p = 0.017453292519943295; // Pi / 180
    final double a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742000 * asin(sqrt(a)); // 2 * R * 1000
  }
}
