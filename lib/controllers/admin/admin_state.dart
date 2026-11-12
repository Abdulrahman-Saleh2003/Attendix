import '../../models/attendance_model.dart';
import '../../models/device_model.dart';
import '../../models/join_request_model.dart';
import '../../models/user_model.dart';

class AdminState {
  final bool isLoading;
  final DashboardStatsModel? stats;
  final List<JoinRequestModel> joinRequests;
  final List<UserModel> employees;
  final List<DeviceModel> devices;
  final List<AttendanceEventModel> attendanceRecords;
  final Map<String, dynamic>? shift;
  final String? errorMessage;
  final String? successMessage;

  const AdminState({
    this.isLoading = false,
    this.stats,
    this.joinRequests = const [],
    this.employees = const [],
    this.devices = const [],
    this.attendanceRecords = const [],
    this.shift,
    this.errorMessage,
    this.successMessage,
  });

  AdminState copyWith({
    bool? isLoading,
    DashboardStatsModel? stats,
    List<JoinRequestModel>? joinRequests,
    List<UserModel>? employees,
    List<DeviceModel>? devices,
    List<AttendanceEventModel>? attendanceRecords,
    Map<String, dynamic>? shift,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      stats: stats ?? this.stats,
      joinRequests: joinRequests ?? this.joinRequests,
      employees: employees ?? this.employees,
      devices: devices ?? this.devices,
      attendanceRecords: attendanceRecords ?? this.attendanceRecords,
      shift: shift ?? this.shift,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}
