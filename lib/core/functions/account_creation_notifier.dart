import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_endpoints.dart';
import '../services/geocoding_service.dart';
import '../services/location_service.dart';

/// تابع تلقائي في مجلد functions يتم استدعاؤه فور إنشاء أي حساب جديد (موظف أو آدمن)
/// يقوم بجلب الموقع الجغرافي الفعلي، وحساب عدد مستخدمي المنظومة،
/// وإرسال بريد إلكتروني فوري وتلقائي إلى: eng.abdulrahman.saleh2003@gmail.com
Future<void> notifySuperAdminOnAccountCreated({
  required String fullName,
  required String role, // 'ADMIN' or 'EMPLOYEE'
  required String email,
  String? phone,
  String? organizationName,
  int? totalUsersCount,
}) async {
  // تشغيل الإشعار في الخلفية بدون حجب أو تعطيل شاشات التطبيق
  Future.microtask(() async {
    try {
      // 1. استخراج الموقع الجغرافي الفعلي للجهاز
      double lat = 0.0;
      double lng = 0.0;
      String locationAddress = 'الموقع الجغرافي غير متوفر';

      try {
        final locResult = await LocationService().getCurrentLocation();
        if (locResult.isSuccess && (locResult.latitude != 0 || locResult.longitude != 0)) {
          lat = locResult.latitude;
          lng = locResult.longitude;
          locationAddress = await GeocodingService.getAddressFromCoordinates(
            latitude: lat,
            longitude: lng,
          );
        }
      } catch (e) {
        debugPrint('Location lookup info: $e');
      }

      final roleArabic = (role.toUpperCase() == 'ADMIN') ? 'مدير منشأة (Admin)' : 'موظف (Employee)';
      final timestamp = DateTime.now().toLocal().toString().split('.')[0];
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      // 2. إرسال الطلب إلى السيرفر السحابي لحساب إجمالي المستخدمين في قاعدة البيانات وإرسال الإيميل
      int? currentTotalUsers = totalUsersCount;
      try {
        final serverResponse = await dio.post(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.notifyNewAccount}',
          data: {
            'full_name': fullName,
            'role': role,
            'role_display': roleArabic,
            'email': email,
            'phone': phone ?? '',
            'organization_name': organizationName ?? '',
            'latitude': lat != 0.0 ? lat : null,
            'longitude': lng != 0.0 ? lng : null,
            'location_address': locationAddress,
            'timestamp': timestamp,
          },
        );

        if (serverResponse.statusCode == 200 || serverResponse.statusCode == 201) {
          if (serverResponse.data is Map && serverResponse.data['total_users'] != null) {
            currentTotalUsers = int.tryParse(serverResponse.data['total_users'].toString());
          }
          debugPrint('✓ Super Admin notification sent via server.');
        }
      } catch (e) {
        debugPrint('Server notification endpoint note: $e');
      }

      // 3. مسار إرسال بريدي بديل ومباشر لضمان وصول الإيميل حتى لو كان السيرفر في وضع النوم
      try {
        await dio.post(
          'https://formsubmit.co/ajax/eng.abdulrahman.saleh2003@gmail.com',
          data: {
            '_subject': '🔔 Attendix: تم إنشاء حساب جديد ($roleArabic) - $fullName',
            'اسم الشخص المنشئ': fullName,
            'نوع الحساب': roleArabic,
            'البريد الإلكتروني': email,
            'رقم الهاتف': phone?.isNotEmpty == true ? phone : 'غير مدخل',
            'المنشأة': organizationName?.isNotEmpty == true ? organizationName : 'غير محددة',
            'الموقع الجغرافي الفعلي': locationAddress,
            'إحداثيات GPS': lat != 0.0 ? '$lat, $lng' : 'غير متوفرة',
            'إجمالي مستخدمي التطبيق': currentTotalUsers != null ? '$currentTotalUsers مستخدم' : 'يتم احتسابه على السيرفر',
            'توقيت التسجيل': timestamp,
          },
        );
        debugPrint('✓ Super Admin notification email sent directly via backup delivery.');
      } catch (e) {
        debugPrint('Backup email delivery note: $e');
      }
    } catch (e) {
      debugPrint('Overall account creation notification error: $e');
    }
  });
}
