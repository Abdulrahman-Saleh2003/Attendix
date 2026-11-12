import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/api_endpoints.dart';
import '../core/errors/error_handler.dart';
import '../core/network/api_client.dart';
import '../core/providers/core_providers.dart';
import '../core/services/storage_service.dart';
import '../models/attendance_model.dart';
import '../models/device_model.dart';
import '../models/join_request_model.dart';
import '../models/user_model.dart';

abstract class AdminRepository {
  Future<DashboardStatsModel> getDashboardStats();
  Future<List<JoinRequestModel>> getJoinRequests({String? status});
  Future<String> decideJoinRequest({
    required String requestId,
    required String action,
    String? comment,
  });
  Future<List<UserModel>> getEmployees();
  Future<List<DeviceModel>> getDevices({String? status});
  Future<String> decideDevice({
    required String deviceId,
    required String action, // APPROVE or REJECT
    String? comment,
  });
  Future<String> resetEmployeeDevice({required String employeeId});
  Future<List<AttendanceEventModel>> getAttendanceRecords({String? status, String? date});
  Future<String> decideAttendanceRecord({
    required String recordId,
    required String action, // APPROVE or REJECT
    String? comment,
  });
  Future<bool> saveWorksiteLocation({
    required String name,
    required double lat,
    required double lng,
    required double radius,
  });
  Future<Map<String, dynamic>> getShift();
  Future<bool> saveShift({
    required String startTime,
    required String endTime,
    int graceMinutes = 20,
    String workingDays = 'Sun,Mon,Tue,Wed,Thu',
  });
}

class AdminRepositoryImpl implements AdminRepository {
  final ApiClient _api;
  final StorageService _storage;

  AdminRepositoryImpl(this._api, this._storage);

  @override
  Future<DashboardStatsModel> getDashboardStats() async {
    try {
      final response = await _api.get(ApiEndpoints.adminDashboardStats);
      final model = DashboardStatsModel.fromJson(response.data as Map<String, dynamic>);
      await _storage.saveCachedDashboardStats(model.toJson());
      return model;
    } catch (e) {
      final cached = _storage.getCachedDashboardStats();
      if (cached != null) {
        return DashboardStatsModel.fromJson(cached);
      }
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<List<JoinRequestModel>> getJoinRequests({String? status}) async {
    try {
      final query = status != null ? {'status': status} : null;
      final response = await _api.get(ApiEndpoints.adminJoinRequests, queryParameters: query);
      final raw = response.data;
      final list = (raw is Map && raw.containsKey('results') ? raw['results'] : raw) as List;
      final models = list
          .map((item) => JoinRequestModel.fromJson(item as Map<String, dynamic>))
          .toList();
      if (status == null) {
        await _storage.saveCachedJoinRequests(models.map((m) => m.toJson()).toList());
      }
      return models;
    } catch (e) {
      final cached = _storage.getCachedJoinRequests();
      if (cached.isNotEmpty) {
        final models = cached.map((item) => JoinRequestModel.fromJson(item)).toList();
        if (status != null) {
          return models.where((r) => r.status == status).toList();
        }
        return models;
      }
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<String> decideJoinRequest({
    required String requestId,
    required String action,
    String? comment,
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.adminDecideJoinRequest(requestId),
        data: {
          'action': action,
          'comment': comment ?? '',
        },
      );
      final data = response.data as Map<String, dynamic>;
      return data['detail']?.toString() ?? 'تم حفظ القرار بنجاح.';
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<List<UserModel>> getEmployees() async {
    try {
      final response = await _api.get(ApiEndpoints.adminEmployees);
      final raw = response.data;
      final list = (raw is Map && raw.containsKey('results') ? raw['results'] : raw) as List;
      final models = list
          .map((item) => UserModel.fromJson(item as Map<String, dynamic>))
          .toList();
      await _storage.saveCachedEmployees(models.map((m) => m.toJson()).toList());
      return models;
    } catch (e) {
      final cached = _storage.getCachedEmployees();
      if (cached.isNotEmpty) {
        return cached.map((item) => UserModel.fromJson(item)).toList();
      }
      throw ErrorHandler.handle(e);
    }
  }

  // ===================== إدارة واعتماد أجهزة الموظفين =====================

  @override
  Future<List<DeviceModel>> getDevices({String? status}) async {
    try {
      final query = status != null ? {'status': status} : null;
      final response = await _api.get(ApiEndpoints.adminDevices, queryParameters: query);
      final raw = response.data;
      final list = (raw is Map && raw.containsKey('results') ? raw['results'] : raw) as List;
      final models = list
          .map((item) => DeviceModel.fromJson(item as Map<String, dynamic>))
          .toList();
      if (status == null) {
        await _storage.saveCachedDevices(models.map((m) => m.toJson()).toList());
      }
      return models;
    } catch (e) {
      final cached = _storage.getCachedDevices();
      if (cached.isNotEmpty) {
        final models = cached.map((item) => DeviceModel.fromJson(item)).toList();
        if (status != null) {
          return models.where((d) => d.status == status).toList();
        }
        return models;
      }
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<String> decideDevice({
    required String deviceId,
    required String action,
    String? comment,
  }) async {
    try {
      final url = action.toUpperCase() == 'APPROVE'
          ? ApiEndpoints.adminApproveDevice(deviceId)
          : ApiEndpoints.adminRejectDevice(deviceId);

      final response = await _api.post(
        url,
        data: {
          'action': action,
          'comment': comment ?? '',
        },
      );
      final data = response.data as Map<String, dynamic>;
      return data['detail']?.toString() ?? 'تم تحديث حالة اعتماد الجهاز بنجاح.';
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<String> resetEmployeeDevice({required String employeeId}) async {
    try {
      final response = await _api.post(
        ApiEndpoints.adminResetDevice(employeeId),
        data: {'reason': 'إلغاء ربط الجهاز وتصفير البصمة بطلب الإدارة'},
      );
      final data = response.data as Map<String, dynamic>;
      return data['detail']?.toString() ?? 'تم تصفير وإلغاء ربط جهاز الموظف بنجاح.';
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  // ===================== سجلات الحضور ورصد خارج النطاق =====================

  @override
  Future<List<AttendanceEventModel>> getAttendanceRecords({String? status, String? date}) async {
    try {
      final query = <String, dynamic>{};
      if (status != null) query['status'] = status;
      if (date != null) query['date'] = date;
      final response = await _api.get(ApiEndpoints.adminAttendanceRecords, queryParameters: query);
      final raw = response.data;
      final list = (raw is Map && raw.containsKey('results') ? raw['results'] : raw) as List;
      final models = list
          .map((item) => AttendanceEventModel.fromJson(item as Map<String, dynamic>))
          .toList();
      if (status == null && date == null) {
        await _storage.saveCachedAttendanceRecords(models.map((m) => m.toJson()).toList());
      }
      return models;
    } catch (e) {
      final cached = _storage.getCachedAttendanceRecords();
      if (cached.isNotEmpty) {
        final models = cached.map((item) => AttendanceEventModel.fromJson(item)).toList();
        return models;
      }
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<String> decideAttendanceRecord({
    required String recordId,
    required String action,
    String? comment,
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.adminDecideAttendanceRecord(recordId),
        data: {
          'action': action,
          'comment': comment ?? '',
        },
      );
      final data = response.data as Map<String, dynamic>;
      return data['detail']?.toString() ?? 'تم تحديث حالة احتساب الحركة بنجاح.';
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  // ===================== حفظ موقع العمل على السيرفر =====================

  @override
  Future<bool> saveWorksiteLocation({
    required String name,
    required double lat,
    required double lng,
    required double radius,
  }) async {
    try {
      await _api.post(
        ApiEndpoints.worksites,
        data: {
          'name': name,
          'latitude': lat,
          'longitude': lng,
          'radius_meters': radius,
        },
      );
      await _storage.saveCachedWorksite({
        'name': name,
        'latitude': lat,
        'longitude': lng,
        'radius': radius,
      });
      return true;
    } catch (e) {
      // حفظ الموقع محلياً لضمان عدم فقدانه
      await _storage.saveCachedWorksite({
        'name': name,
        'latitude': lat,
        'longitude': lng,
        'radius': radius,
      });
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>> getShift() async {
    try {
      final response = await _api.get(ApiEndpoints.currentShift);
      final data = response.data as Map<String, dynamic>;
      await _storage.saveCachedShift(data);
      return data;
    } catch (e) {
      final cached = _storage.getCachedShift();
      if (cached != null) return cached;
      return {
        'name': 'الدوام الرسمي الموحد',
        'start_time': '08:00:00',
        'end_time': '16:00:00',
        'grace_minutes': 20,
        'working_days': 'Sun,Mon,Tue,Wed,Thu',
      };
    }
  }

  @override
  Future<bool> saveShift({
    required String startTime,
    required String endTime,
    int graceMinutes = 20,
    String workingDays = 'Sun,Mon,Tue,Wed,Thu',
  }) async {
    final payload = {
      'name': 'الدوام الرسمي الموحد',
      'start_time': startTime,
      'end_time': endTime,
      'grace_minutes': graceMinutes,
      'working_days': workingDays,
    };
    try {
      await _api.post(ApiEndpoints.currentShift, data: payload);
      await _storage.saveCachedShift(payload);
      return true;
    } catch (e) {
      await _storage.saveCachedShift(payload);
      return false;
    }
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  final storage = ref.watch(storageServiceProvider);
  return AdminRepositoryImpl(api, storage);
});
