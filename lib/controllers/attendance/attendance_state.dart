import '../../models/attendance_model.dart';

class AttendanceState {
  final bool isPunching;
  final bool isLoadingHistory;
  final bool isSyncingOffline;
  final int pendingOfflineCount;
  final List<AttendanceEventModel> events;
  final AttendanceEventModel? lastEvent;
  final double? currentDistanceM;
  final bool isInsideGeofence;
  final String? errorMessage;
  final String? successMessage;

  const AttendanceState({
    this.isPunching = false,
    this.isLoadingHistory = false,
    this.isSyncingOffline = false,
    this.pendingOfflineCount = 0,
    this.events = const [],
    this.lastEvent,
    this.currentDistanceM,
    this.isInsideGeofence = true,
    this.errorMessage,
    this.successMessage,
  });

  AttendanceState copyWith({
    bool? isPunching,
    bool? isLoadingHistory,
    bool? isSyncingOffline,
    int? pendingOfflineCount,
    List<AttendanceEventModel>? events,
    AttendanceEventModel? lastEvent,
    double? currentDistanceM,
    bool? isInsideGeofence,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AttendanceState(
      isPunching: isPunching ?? this.isPunching,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isSyncingOffline: isSyncingOffline ?? this.isSyncingOffline,
      pendingOfflineCount: pendingOfflineCount ?? this.pendingOfflineCount,
      events: events ?? this.events,
      lastEvent: lastEvent ?? this.lastEvent,
      currentDistanceM: currentDistanceM ?? this.currentDistanceM,
      isInsideGeofence: isInsideGeofence ?? this.isInsideGeofence,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}
