import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/storage_service.dart';
import '../../core/providers/core_providers.dart';
import '../../models/user_model.dart';
import '../../repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthController extends Notifier<AuthState> {
  late final AuthRepository _authRepo;
  late final StorageService _storage;

  @override
  AuthState build() {
    _authRepo = ref.watch(authRepositoryProvider);
    _storage = ref.watch(storageServiceProvider);

    // التحقق التلقائي الأولي من الجلسة المخزنة محلياً (Offline First)
    if (_storage.isAuthenticated && _storage.user != null) {
      try {
        final userModel = UserModel.fromJson(_storage.user!);
        return AuthState(
          isAuthenticated: true,
          user: userModel,
        );
      } catch (_) {}
    }

    return const AuthState();
  }

  void togglePasswordVisibility() {
    state = state.copyWith(isPasswordVisible: !state.isPasswordVisible);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  // 1. تسجيل الدخول عبر الـ Repository
  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await _authRepo.login(email: email, password: password);
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        user: user,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 2. إنشاء حساب موظف جديد عبر الـ Repository
  Future<UserModel?> registerEmployee({
    required String email,
    required String password,
    required String fullName,
    String? employeeCode,
    String? phone,
    String? jobTitle,
    String? organizationCode,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await _authRepo.registerEmployee(
        email: email,
        password: password,
        fullName: fullName,
        employeeCode: employeeCode,
        phone: phone,
        jobTitle: jobTitle,
        organizationCode: organizationCode,
      );

      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        user: user,
      );
      return user;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  // 3. إنشاء حساب مدير منشأة جديد (Admin)
  Future<UserModel?> registerAdmin({
    required String email,
    required String password,
    required String fullName,
    required String organizationName,
    String? organizationCode,
    String? phone,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await _authRepo.registerAdmin(
        email: email,
        password: password,
        fullName: fullName,
        organizationName: organizationName,
        organizationCode: organizationCode,
        phone: phone,
      );

      state = state.copyWith(
        isLoading: false,
        isAuthenticated: user.isActive,
        user: user.isActive ? user : null,
      );
      return user;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  // 3. تحديث بيانات المستخدم الحالي
  Future<void> refreshProfile() async {
    try {
      final user = await _authRepo.getProfile();
      state = state.copyWith(user: user);
    } catch (_) {}
  }

  // 4. تسجيل الخروج
  Future<void> logout() async {
    await _authRepo.logout();
    state = const AuthState();
  }
}
