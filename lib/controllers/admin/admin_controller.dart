import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/storage_service.dart';
import '../../models/attendance_model.dart';
import '../../models/device_model.dart';
import '../../models/join_request_model.dart';
import '../../models/user_model.dart';
import '../../repositories/admin_repository.dart';
import 'admin_state.dart';

class AdminController extends Notifier<AdminState> {
  late final AdminRepository _repo;
  late final StorageService _storage;

  @override
  AdminState build() {
    _repo = ref.watch(adminRepositoryProvider);
    _storage = ref.watch(storageServiceProvider);

    // تحميل فوري للبيانات المحفوظة مسبقاً من الكاش دون انتظار الإنترنت
    final cachedStats = _storage.getCachedDashboardStats();
    final cachedEmployees = _storage.getCachedEmployees();
    final cachedRecords = _storage.getCachedAttendanceRecords();
    final cachedRequests = _storage.getCachedJoinRequests();
    final cachedDevices = _storage.getCachedDevices();
    final cachedShift = _storage.getCachedShift();

    return AdminState(
      stats: cachedStats != null ? DashboardStatsModel.fromJson(cachedStats) : null,
      employees: cachedEmployees.map((e) => UserModel.fromJson(e)).toList(),
      attendanceRecords: cachedRecords.map((e) => AttendanceEventModel.fromJson(e)).toList(),
      joinRequests: cachedRequests.map((e) => JoinRequestModel.fromJson(e)).toList(),
      devices: cachedDevices.map((e) => DeviceModel.fromJson(e)).toList(),
      shift: cachedShift,
    );
  }

  // 0. جلب وتحديث إعدادات الدوام الموحد
  Future<void> fetchShift() async {
    try {
      final shift = await _repo.getShift();
      state = state.copyWith(shift: shift);
    } catch (_) {}
  }

  Future<bool> saveShift({
    required String startTime,
    required String endTime,
    int graceMinutes = 20,
    String workingDays = 'Sun,Mon,Tue,Wed,Thu',
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);
    try {
      final ok = await _repo.saveShift(
        startTime: startTime,
        endTime: endTime,
        graceMinutes: graceMinutes,
        workingDays: workingDays,
      );
      final updated = await _repo.getShift();
      state = state.copyWith(
        isLoading: false,
        shift: updated,
        successMessage: 'تم حفظ وتحديث مواعيد الدوام الموحد للمنشأة بنجاح ✅',
      );
      return ok;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'تعذر حفظ مواعيد الدوام، يرجى التحقق من الشبكة والمحاولة مجدداً.',
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  // 1. جلب إحصائيات لوحة التحكم
  Future<void> fetchDashboardStats() async {
    try {
      final stats = await _repo.getDashboardStats();
      state = state.copyWith(stats: stats);
    } catch (_) {}
  }

  // 2. جلب طلبات الانضمام الواردة لمنشأة الأدمن
  Future<void> fetchJoinRequests({String? status}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final list = await _repo.getJoinRequests(status: status);
      state = state.copyWith(
        isLoading: false,
        joinRequests: list,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // 3. اتخاذ قرار بقبول أو رفض طلب انضمام موظف
  Future<bool> decideJoinRequest({
    required String requestId,
    required String action, // APPROVE or REJECT
    String? comment,
  }) async {
    // 1. حفظ القائمة الأصلية للتراجع في حال الخطأ
    final originalList = state.joinRequests;

    // 2. تحديث فوري متفائل (Optimistic Update) — حدّث حالة العنصر فوراً
    final updatedList = state.joinRequests.map((req) {
      if (req.id == requestId) {
        return JoinRequestModel(
          id: req.id,
          organizationName: req.organizationName,
          organizationCode: req.organizationCode,
          adminName: req.adminName,
          employeeName: req.employeeName,
          employeeCode: req.employeeCode,
          employeeEmail: req.employeeEmail,
          employeePhone: req.employeePhone,
          status: action == 'APPROVE' ? 'APPROVED' : 'REJECTED',
          statusDisplay: action == 'APPROVE' ? 'مقبول' : 'مرفوض',
          notes: req.notes,
          adminComment: comment,
          requestedAt: req.requestedAt,
          decidedAt: DateTime.now().toIso8601String(),
        );
      }
      return req;
    }).toList();

    state = state.copyWith(joinRequests: updatedList, clearError: true, clearSuccess: true);

    try {
      // 3. إرسال القرار للسيرفر
      final msg = await _repo.decideJoinRequest(
        requestId: requestId,
        action: action,
        comment: comment,
      );

      state = state.copyWith(successMessage: msg);

      // 4. تحديث البيانات الفعلية من السيرفر في الخلفية
      await fetchJoinRequests();
      await fetchEmployees();
      await fetchDashboardStats();

      return true;
    } catch (e) {
      // 5. التراجع للقائمة الأصلية عند الخطأ
      state = state.copyWith(
        joinRequests: originalList,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 4. جلب موظفي المنشأة
  Future<void> fetchEmployees() async {
    try {
      final list = await _repo.getEmployees();
      state = state.copyWith(employees: list);
    } catch (_) {}
  }

  // 4.1 تفعيل / إيقاف حساب الموظف فعلياً عبر السيرفر
  Future<bool> updateEmployeeStatus({
    required String employeeId,
    required String accountStatus,
    String? notes,
  }) async {
    final originalEmployees = state.employees;
    final updatedEmployees = state.employees.map((e) {
      if (e.id == employeeId) {
        return e.copyWith(
          accountStatus: accountStatus,
          isUserActive: accountStatus == 'ACTIVE',
        );
      }
      return e;
    }).toList();

    state = state.copyWith(
      employees: updatedEmployees,
      clearError: true,
      clearSuccess: true,
    );

    try {
      final msg = await _repo.updateEmployeeStatus(
        employeeId: employeeId,
        accountStatus: accountStatus,
        notes: notes,
      );
      state = state.copyWith(successMessage: msg);
      await fetchEmployees();
      await fetchDashboardStats();
      return true;
    } catch (e) {
      state = state.copyWith(
        employees: originalEmployees,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 5. جلب قائمة أجهزة الموظفين وحالات الاعتماد
  Future<void> fetchDevices({String? status}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final list = await _repo.getDevices(status: status);
      state = state.copyWith(
        isLoading: false,
        devices: list,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // 6. اعتماد (APPROVE) أو رفض (REJECT) جهاز الموظف
  Future<bool> decideDevice({
    required String deviceId,
    required String action, // APPROVE or REJECT
    String? comment,
  }) async {
    // 1. حفظ القائمة الأصلية للتراجع في حال الخطأ
    final originalList = state.devices;

    // 2. تحديث فوري متفائل (Optimistic Update) — حدّث حالة الجهاز فوراً
    final newStatus = action.toUpperCase() == 'APPROVE' ? 'ACTIVE' : 'REJECTED';
    final updatedList = state.devices.map((d) {
      if (d.id == deviceId) {
        return DeviceModel(
          id: d.id,
          employeeId: d.employeeId,
          employeeName: d.employeeName,
          employeeCode: d.employeeCode,
          employeeEmail: d.employeeEmail,
          installationId: d.installationId,
          manufacturer: d.manufacturer,
          model: d.model,
          osVersion: d.osVersion,
          status: newStatus,
          registeredAt: d.registeredAt,
          approvedAt: DateTime.now().toIso8601String(),
        );
      }
      return d;
    }).toList();

    state = state.copyWith(devices: updatedList, clearError: true, clearSuccess: true);

    try {
      // 3. إرسال القرار للسيرفر
      final msg = await _repo.decideDevice(
        deviceId: deviceId,
        action: action,
        comment: comment,
      );

      state = state.copyWith(successMessage: msg);

      // 4. تحديث البيانات الفعلية من السيرفر في الخلفية
      await fetchDevices();
      await fetchDashboardStats();
      return true;
    } catch (e) {
      // 5. التراجع للقائمة الأصلية عند الخطأ
      state = state.copyWith(
        devices: originalList,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 7. إلغاء ربط وتصفير جهاز الموظف (Reset Device Binding)
  Future<bool> resetEmployeeDevice({required String employeeId}) async {
    final originalList = state.devices;

    // تحديث فوري متفائل (Optimistic Update)
    final updatedList = state.devices.map((d) {
      if (d.employeeId == employeeId) {
        return DeviceModel(
          id: d.id,
          employeeId: d.employeeId,
          employeeName: d.employeeName,
          employeeCode: d.employeeCode,
          employeeEmail: d.employeeEmail,
          installationId: d.installationId,
          manufacturer: d.manufacturer,
          model: d.model,
          osVersion: d.osVersion,
          status: 'REVOKED',
          registeredAt: d.registeredAt,
          approvedAt: null,
        );
      }
      return d;
    }).toList();

    state = state.copyWith(devices: updatedList, clearError: true, clearSuccess: true);

    try {
      final msg = await _repo.resetEmployeeDevice(employeeId: employeeId);
      state = state.copyWith(
        successMessage: msg,
      );
      await fetchDevices();
      return true;
    } catch (e) {
      state = state.copyWith(
        devices: originalList,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 8. جلب سجلات الحركات والطلبات الواردة (بما فيها خارج النطاق)
  Future<void> fetchAttendanceRecords({String? status, String? date}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final list = await _repo.getAttendanceRecords(status: status, date: date);
      state = state.copyWith(
        isLoading: false,
        attendanceRecords: list,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // 9. اتخاذ قرار بالاحتساب الاستثنائي لحركة خارج النطاق
  Future<bool> decideAttendanceRecord({
    required String recordId,
    required String action, // APPROVE or REJECT
    String? comment,
  }) async {
    final originalList = state.attendanceRecords;
    final isApprove = action.toUpperCase() == 'APPROVE';

    // تحديث فوري متفائل للواجهة (Optimistic Update)
    final updatedList = state.attendanceRecords.map((r) {
      if (r.id == recordId) {
        return AttendanceEventModel(
          id: r.id,
          employeeName: r.employeeName,
          employeeCode: r.employeeCode,
          eventType: r.eventType,
          eventTypeDisplay: r.eventTypeDisplay,
          serverTimestamp: r.serverTimestamp,
          latitude: r.latitude,
          longitude: r.longitude,
          distanceM: r.distanceM,
          worksiteName: r.worksiteName,
          verificationStatus: isApprove ? 'ACCEPTED' : 'REJECTED',
          verificationStatusDisplay: isApprove ? 'معتمد استثنائياً' : 'مرفوض',
          failureReason: isApprove ? 'تم الاعتماد الاستثنائي من قبل الإدارة' : 'تم تأكيد الرفض من الإدارة',
        );
      }
      return r;
    }).toList();

    state = state.copyWith(
      attendanceRecords: updatedList,
      clearError: true,
      clearSuccess: true,
    );

    try {
      final msg = await _repo.decideAttendanceRecord(
        recordId: recordId,
        action: action,
        comment: comment,
      );

      state = state.copyWith(
        successMessage: msg,
      );

      await fetchAttendanceRecords();
      await fetchDashboardStats();
      return true;
    } catch (e) {
      state = state.copyWith(
        attendanceRecords: originalList,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  // 10. جلب وحفظ موقع العمل
  Future<Map<String, dynamic>?> fetchWorksiteLocation() async {
    return await _repo.fetchWorksiteLocation();
  }

  Future<bool> saveWorksiteLocation({
    required String name,
    required double lat,
    required double lng,
    required double radius,
  }) async {
    state = state.copyWith(clearError: true, clearSuccess: true);
    try {
      final ok = await _repo.saveWorksiteLocation(
        name: name,
        lat: lat,
        lng: lng,
        radius: radius,
      );
      return ok;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }
}
