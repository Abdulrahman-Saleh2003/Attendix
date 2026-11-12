import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/api_endpoints.dart';
import '../core/errors/error_handler.dart';
import '../core/network/api_client.dart';
import '../core/providers/core_providers.dart';
import '../core/services/storage_service.dart';
import '../models/user_model.dart';

abstract class SuperAdminRepository {
  Future<List<UserModel>> getAdmins();
  Future<List<UserModel>> getPendingAdmins();
  Future<void> createAdmin({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String role,
    String? organizationName,
    String? organizationCode,
  });
  Future<void> decideAdmin({
    required String adminId,
    required String action,
    String? notes,
  });
  Future<void> updateAdminStatus({
    required String adminId,
    required String status,
    required bool isActive,
  });
  Future<void> deleteAdmin({
    required String adminId,
  });
  Future<void> toggleOrganizationStatus({
    required String orgId,
  });
  Future<List<Map<String, dynamic>>> getAuditLogs();
}

class SuperAdminRepositoryImpl implements SuperAdminRepository {
  final ApiClient _api;
  final StorageService _storage;

  SuperAdminRepositoryImpl(this._api, this._storage);

  @override
  Future<List<UserModel>> getAdmins() async {
    try {
      final response = await _api.get(ApiEndpoints.superAdminAdmins);
      final raw = response.data;
      final list = (raw is Map && raw.containsKey('results') ? raw['results'] : raw) as List;
      final models = list
          .map((item) => UserModel.fromJson(item as Map<String, dynamic>))
          .toList();
      await _storage.saveCachedSuperAdmins(models.map((m) => m.toJson()).toList());
      return models;
    } catch (e) {
      final cached = _storage.getCachedSuperAdmins();
      if (cached.isNotEmpty) {
        return cached.map((item) => UserModel.fromJson(item)).toList();
      }
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<List<UserModel>> getPendingAdmins() async {
    try {
      final response = await _api.get(ApiEndpoints.superAdminPendingAdmins);
      final raw = response.data;
      final list = (raw is Map && raw.containsKey('results') ? raw['results'] : raw) as List;
      final models = list
          .map((item) => UserModel.fromJson(item as Map<String, dynamic>))
          .toList();
      await _storage.saveCachedPendingAdmins(models.map((m) => m.toJson()).toList());
      return models;
    } catch (e) {
      final cached = _storage.getCachedPendingAdmins();
      if (cached.isNotEmpty) {
        return cached.map((item) => UserModel.fromJson(item)).toList();
      }
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<void> createAdmin({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String role = 'ADMIN',
    String? organizationName,
    String? organizationCode,
  }) async {
    try {
      await _api.post(
        ApiEndpoints.superAdminAdmins,
        data: {
          'email': email.trim().toLowerCase(),
          'password': password,
          'full_name': fullName.trim(),
          'phone': phone?.trim() ?? '',
          'role': role,
          'organization_name': organizationName?.trim() ?? '',
          'organization_code': organizationCode?.trim() ?? '',
        },
      );
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<void> decideAdmin({
    required String adminId,
    required String action,
    String? notes,
  }) async {
    try {
      await _api.post(
        ApiEndpoints.superAdminAdminDecide(adminId),
        data: {
          'action': action,
          'notes': notes ?? '',
        },
      );
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<void> updateAdminStatus({
    required String adminId,
    required String status,
    required bool isActive,
  }) async {
    try {
      await _api.patch(
        ApiEndpoints.superAdminAdminDetail(adminId),
        data: {
          'account_status': status,
          'is_active': isActive,
        },
      );
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<void> deleteAdmin({required String adminId}) async {
    try {
      await _api.delete(ApiEndpoints.superAdminAdminDetail(adminId));
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<void> toggleOrganizationStatus({required String orgId}) async {
    try {
      await _api.post(ApiEndpoints.superAdminToggleOrgStatus(orgId));
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getAuditLogs() async {
    try {
      final response = await _api.get(ApiEndpoints.adminAuditLogs);
      final raw = response.data;
      final list = (raw is Map && raw.containsKey('results') ? raw['results'] : raw) as List;
      final logs = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      await _storage.saveCachedAuditLogs(logs);
      return logs;
    } catch (e) {
      final cached = _storage.getCachedAuditLogs();
      if (cached.isNotEmpty) {
        return cached;
      }
      throw ErrorHandler.handle(e);
    }
  }
}

final superAdminRepositoryProvider = Provider<SuperAdminRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  final storage = ref.watch(storageServiceProvider);
  return SuperAdminRepositoryImpl(api, storage);
});
