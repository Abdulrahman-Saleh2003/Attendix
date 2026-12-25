import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/api_endpoints.dart';
import '../core/errors/error_handler.dart';
import '../core/network/api_client.dart';
import '../core/providers/core_providers.dart';
import '../core/services/device_service.dart';
import '../core/services/storage_service.dart';
import '../models/user_model.dart';

abstract class AuthRepository {
  Future<UserModel> login({required String email, required String password});
  Future<UserModel> registerEmployee({
    required String email,
    required String password,
    required String fullName,
    String? employeeCode,
    String? phone,
    String? jobTitle,
    String? organizationCode,
  });
  Future<UserModel> registerAdmin({
    required String email,
    required String password,
    required String fullName,
    required String organizationName,
    String? organizationCode,
    String? phone,
  });
  Future<UserModel> getProfile();
  Future<void> logout();
}

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _api;
  final StorageService _storage;
  final DeviceService _device;

  AuthRepositoryImpl(this._api, this._storage, this._device);

  @override
  Future<UserModel> login({required String email, required String password}) async {
    try {
      // إرسال installation_id مع تسجيل الدخول للتحقق من قفل الجهاز في الباك إند
      final deviceInfo = await _device.getDeviceInfo();

      final response = await _api.post(
        ApiEndpoints.login,
        data: {
          'email': email.trim().toLowerCase(),
          'password': password,
          'installation_id': deviceInfo.installationId,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      final access = data['access'] as String;
      final refresh = data['refresh'] as String;

      await _storage.saveTokens(access: access, refresh: refresh);
      await _storage.saveUser(user.toJson());

      // إذا كان موظفاً، نسجل جهازه المعتمد
      if (user.isEmployee) {
        await _registerDeviceIfEmployee();
      }

      return user;
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<UserModel> registerEmployee({
    required String email,
    required String password,
    required String fullName,
    String? employeeCode,
    String? phone,
    String? jobTitle,
    String? organizationCode,
  }) async {
    try {
      await _api.post(
        ApiEndpoints.registerEmployee,
        data: {
          'email': email.trim().toLowerCase(),
          'password': password,
          'full_name': fullName.trim(),
          if (employeeCode != null && employeeCode.trim().isNotEmpty)
            'employee_code': employeeCode.trim(),
          'phone': phone?.trim() ?? '',
          'job_title': jobTitle?.trim() ?? '',
          'organization_code': organizationCode?.trim() ?? '',
        },
      );

      // تسجيل الدخول التلقائي لجلب التوكن
      return await login(email: email, password: password);
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<UserModel> registerAdmin({
    required String email,
    required String password,
    required String fullName,
    required String organizationName,
    String? organizationCode,
    String? phone,
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.registerAdmin,
        data: {
          'email': email.trim().toLowerCase(),
          'password': password,
          'full_name': fullName.trim(),
          'organization_name': organizationName.trim(),
          if (organizationCode != null && organizationCode.trim().isNotEmpty)
            'organization_code': organizationCode.trim(),
          'phone': phone?.trim() ?? '',
          'role': 'ADMIN',
        },
      );

      final data = response.data as Map<String, dynamic>;
      final createdUser = UserModel.fromJson(data);

      // إذا تمت الموافقة الفورية (نادر)، نسجل الدخول؛ أما إذا كان PENDING فلا نصدر توكن حتى يوافق السوبر أدمن
      if (createdUser.isActive) {
        return await login(email: email, password: password);
      }
      return createdUser;
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<UserModel> getProfile() async {
    try {
      final response = await _api.get(ApiEndpoints.profile);
      final user = UserModel.fromJson(response.data as Map<String, dynamic>);
      await _storage.saveUser(user.toJson());
      return user;
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      final refresh = _storage.refreshToken;
      if (refresh != null && refresh.isNotEmpty) {
        await _api.post(ApiEndpoints.logout, data: {'refresh': refresh});
      }
    } catch (_) {
      // تجاهل أخطاء الخادم عند تسجيل الخروج لتأكيد مسح البيانات المحلية
    } finally {
      await _storage.clearAuth();
    }
  }

  Future<void> _registerDeviceIfEmployee() async {
    try {
      final info = await _device.getDeviceInfo();
      await _api.post(
        ApiEndpoints.registerDevice,
        data: {
          'installation_id': info.installationId,
          'public_key': 'PUBLIC_KEY_${info.installationId}',
          'manufacturer': info.manufacturer,
          'model': info.model,
          'os_version': info.osVersion,
        },
      );
    } catch (_) {
      // قد يكون مسجلاً مسبقاً
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  final storage = ref.watch(storageServiceProvider);
  final device = ref.watch(deviceServiceProvider);
  return AuthRepositoryImpl(api, storage, device);
});
