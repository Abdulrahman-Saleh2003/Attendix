import '../../models/user_model.dart';

class SuperAdminState {
  final bool isLoading;
  final List<UserModel> admins;
  final List<UserModel> pendingAdmins;
  final List<Map<String, dynamic>> auditLogs;
  final String? errorMessage;
  final String? successMessage;

  const SuperAdminState({
    this.isLoading = false,
    this.admins = const [],
    this.pendingAdmins = const [],
    this.auditLogs = const [],
    this.errorMessage,
    this.successMessage,
  });

  SuperAdminState copyWith({
    bool? isLoading,
    List<UserModel>? admins,
    List<UserModel>? pendingAdmins,
    List<Map<String, dynamic>>? auditLogs,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return SuperAdminState(
      isLoading: isLoading ?? this.isLoading,
      admins: admins ?? this.admins,
      pendingAdmins: pendingAdmins ?? this.pendingAdmins,
      auditLogs: auditLogs ?? this.auditLogs,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}
