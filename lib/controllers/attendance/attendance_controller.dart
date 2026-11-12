import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/storage_service.dart';
import '../../models/attendance_model.dart';
import '../../repositories/attendance_repository.dart';
import 'attendance_state.dart';

class AttendanceController extends Notifier<AttendanceState> {
  late final AttendanceRepository _repo;
  late final StorageService _storage;

  @override
  AttendanceState build() {
    _repo = ref.watch(attendanceRepositoryProvider);
    _storage = ref.watch(storageServiceProvider);

    final count = _repo.getPendingOfflineCount();
    final cached = _storage.getCachedAttendanceHistory();
    final cachedEvents = cached.map((e) => AttendanceEventModel.fromJson(e)).toList();

    return AttendanceState(
      pendingOfflineCount: count,
      events: cachedEvents,
    );
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  // 1. تسجيل حركة البصمة (حضور / انصراف) عبر الـ Repository
  Future<bool> punchAttendance({required String eventType}) async {
    state = state.copyWith(isPunching: true, clearError: true, clearSuccess: true);

    try {
      final result = await _repo.punch(eventType: eventType);
      final count = _repo.getPendingOfflineCount();

      state = state.copyWith(
        isPunching: false,
        pendingOfflineCount: count,
        lastEvent: result.event,
        currentDistanceM: result.event.distanceM,
        successMessage: result.detail ?? 'تم تسجيل الحركة بنجاح.',
      );

      // تحديث السجل
      fetchHistory();

      return true;
    } catch (e) {
      state = state.copyWith(
        isPunching: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 2. مزامنة الحركات المسجلة أوفلاين تلقائياً مع السيرفر
  Future<int> syncOfflineRecords() async {
    final pendingBefore = _repo.getPendingOfflineCount();
    if (pendingBefore == 0) return 0;

    state = state.copyWith(isSyncingOffline: true, clearError: true);

    try {
      final synced = await _repo.syncOfflineQueue();
      final pendingAfter = _repo.getPendingOfflineCount();

      state = state.copyWith(
        isSyncingOffline: false,
        pendingOfflineCount: pendingAfter,
        successMessage: synced > 0 ? 'تمت مزامنة ($synced) حركات بنجاح مع السيرفر ✅' : null,
      );

      if (synced > 0) {
        fetchHistory();
      }

      return synced;
    } catch (e) {
      state = state.copyWith(
        isSyncingOffline: false,
        errorMessage: 'تعذر إتمام المزامنة حالياً، تأكد من اتصال الإنترنت.',
      );
      return 0;
    }
  }

  // 3. جلب سجل الحضور والانصراف الشخصي للموظف
  Future<void> fetchHistory() async {
    state = state.copyWith(isLoadingHistory: true, clearError: true);

    try {
      final list = await _repo.getHistory();
      final count = _repo.getPendingOfflineCount();
      state = state.copyWith(
        isLoadingHistory: false,
        events: list,
        pendingOfflineCount: count,
      );
    } catch (e) {
      final cached = _storage.getCachedAttendanceHistory();
      state = state.copyWith(
        isLoadingHistory: false,
        events: cached.isNotEmpty
            ? cached.map((item) => AttendanceEventModel.fromJson(item)).toList()
            : state.events,
      );
    }
  }
}
