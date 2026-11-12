import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/storage_service.dart';
import '../../models/user_model.dart';
import '../../repositories/super_admin_repository.dart';
import 'super_admin_state.dart';

class SuperAdminController extends Notifier<SuperAdminState> {
  late final SuperAdminRepository _repo;
  late final StorageService _storage;

  @override
  SuperAdminState build() {
    _repo = ref.watch(superAdminRepositoryProvider);
    _storage = ref.watch(storageServiceProvider);

    final cachedAdmins = _storage.getCachedSuperAdmins();
    final cachedPending = _storage.getCachedPendingAdmins();
    final cachedLogs = _storage.getCachedAuditLogs();

    return SuperAdminState(
      admins: cachedAdmins.map((e) => UserModel.fromJson(e)).toList(),
      pendingAdmins: cachedPending.map((e) => UserModel.fromJson(e)).toList(),
      auditLogs: cachedLogs,
    );
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  // 1. جلب قائمة المدراء ونواب المدراء
  Future<void> fetchAdmins() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final list = await _repo.getAdmins();
      state = state.copyWith(
        isLoading: false,
        admins: list,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // 2. جلب قائمة طلبات تسجيل المدراء المعلقة (Pending Requests)
  Future<void> fetchPendingAdmins() async {
    try {
      final list = await _repo.getPendingAdmins();
      state = state.copyWith(pendingAdmins: list);
    } catch (_) {}
  }

  // 3. اتخاذ قرار بشأن طلب تسجيل المدير (اعتماد أو رفض)
  Future<bool> decideAdminRequest({
    required String adminId,
    required String action, // 'APPROVE' | 'REJECT'
    String? notes,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);

    try {
      await _repo.decideAdmin(
        adminId: adminId,
        action: action,
        notes: notes,
      );

      state = state.copyWith(
        isLoading: false,
        successMessage: action == 'APPROVE'
            ? 'تم اعتماد حساب المدير وتفعيل منشأته بنجاح ✅'
            : 'تم رفض طلب تسجيل المدير.',
      );

      // تحديث القوائم تلقائياً
      await fetchPendingAdmins();
      await fetchAdmins();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 4. تفعيل أو إيقاف حساب المدير (Toggle Status)
  Future<bool> toggleAdminStatus({
    required String adminId,
    required bool activate,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);

    try {
      final newStatus = activate ? 'ACTIVE' : 'SUSPENDED';
      await _repo.updateAdminStatus(
        adminId: adminId,
        status: newStatus,
        isActive: activate,
      );

      state = state.copyWith(
        isLoading: false,
        successMessage: activate
            ? 'تم تفعيل حساب المدير وصلاحياته بنجاح ✅'
            : 'تم إيقاف حساب المدير مؤقتاً ⏸️',
      );

      await fetchAdmins();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 5. حذف حساب المدير ومنشأته
  Future<bool> deleteAdmin({required String adminId}) async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);

    try {
      await _repo.deleteAdmin(adminId: adminId);
      state = state.copyWith(
        isLoading: false,
        successMessage: 'تم حذف حساب المدير والمنشأة المرتبطة بنجاح.',
      );

      await fetchAdmins();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 6. إنشاء مدير جديد (أو نائب مدير) مع منشأته مباشرة
  Future<bool> createAdmin({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String role = 'ADMIN',
    String? organizationName,
    String? organizationCode,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);

    try {
      await _repo.createAdmin(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        role: role,
        organizationName: organizationName,
        organizationCode: organizationCode,
      );

      state = state.copyWith(
        isLoading: false,
        successMessage: 'تم إنشاء حساب المدير ومنشأته بنجاح.',
      );

      fetchAdmins();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 7. جلب سجلات التدقيق الرقابي
  Future<void> fetchAuditLogs() async {
    try {
      final list = await _repo.getAuditLogs();
      state = state.copyWith(auditLogs: list);
    } catch (_) {}
  }
}
