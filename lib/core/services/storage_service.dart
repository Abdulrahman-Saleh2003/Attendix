import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/jwt_decoder.dart';

class StorageService {
  static const String _keyAccessToken = 'access_token';
  static const String _keyRefreshToken = 'refresh_token';
  static const String _keyUserData = 'user_data';
  static const String _keyInstallationId = 'installation_id';
  static const String _keySavedPasswordPrefix = 'saved_pwd_';
  static const String _keyLastUserEmail = 'last_user_email';
  static const String _keyHasOpenedBefore = 'has_opened_before';

  final FlutterSecureStorage _secureStorage;
  final SharedPreferences _prefs;

  SharedPreferences get prefs => _prefs;

  // ذاكرة وصول سريع متزامنة (In-Memory Cache) للتوكنات وبيانات الجلسة
  String? _cachedAccessToken;
  String? _cachedRefreshToken;
  Map<String, dynamic>? _cachedUserData;
  String? _cachedInstallationId;

  StorageService(this._secureStorage, this._prefs);

  // إعدادات التشفير القوي لمكتبة flutter_secure_storage (Android KeyStore & iOS Keychain)
  static AndroidOptions _getAndroidOptions() => const AndroidOptions();

  static IOSOptions _getIOSOptions() => const IOSOptions(
        accessibility: KeychainAccessibility.first_unlock,
      );

  static Future<StorageService> init() async {
    const secureStorage = FlutterSecureStorage();
    final prefs = await SharedPreferences.getInstance();
    final service = StorageService(secureStorage, prefs);
    await service._loadInitialCache();
    return service;
  }

  /// تحميل التوكنات والبيانات الحساسة المشفرة وفحص صلاحيتها عند بدء التشغيل
  Future<void> _loadInitialCache() async {
    try {
      _cachedAccessToken = await _secureStorage.read(
        key: _keyAccessToken,
        aOptions: _getAndroidOptions(),
        iOptions: _getIOSOptions(),
      );
      _cachedRefreshToken = await _secureStorage.read(
        key: _keyRefreshToken,
        aOptions: _getAndroidOptions(),
        iOptions: _getIOSOptions(),
      );

      final userRaw = await _secureStorage.read(
        key: _keyUserData,
        aOptions: _getAndroidOptions(),
        iOptions: _getIOSOptions(),
      );
      if (userRaw != null) {
        _cachedUserData = jsonDecode(userRaw) as Map<String, dynamic>;
      }

      _cachedInstallationId = await _secureStorage.read(
        key: _keyInstallationId,
        aOptions: _getAndroidOptions(),
        iOptions: _getIOSOptions(),
      );

      // ترحيل قديم إن وجد في SharedPreferences لحماية الخصوصية
      if (_cachedAccessToken == null && _prefs.containsKey(_keyAccessToken)) {
        final legacyAccess = _prefs.getString(_keyAccessToken);
        final legacyRefresh = _prefs.getString(_keyRefreshToken);
        if (legacyAccess != null) {
          await saveTokens(access: legacyAccess, refresh: legacyRefresh ?? '');
          await _prefs.remove(_keyAccessToken);
          await _prefs.remove(_keyRefreshToken);
        }
      }

      // التحقق من انتهاء صلاحية الجلسة بالكامل (توكن الوصول وتوكن التجديد معاً)
      if (_cachedAccessToken != null &&
          JwtDecoder.isExpired(_cachedAccessToken!) &&
          isRefreshTokenExpired) {
        await clearAuth();
      }
    } catch (_) {
      // التعامل الآمن مع أي استثناء أثناء فك التشفير الأولي
    }
  }

  // ===================== حالة فتح التطبيق لأول مرة =====================

  /// هل تم فتح التطبيق من قبل؟
  bool get hasOpenedBefore => _prefs.getBool(_keyHasOpenedBefore) ?? false;

  /// تعيين أن التطبيق تم فتحه مسبقاً
  Future<void> setHasOpenedBefore([bool value = true]) async {
    await _prefs.setBool(_keyHasOpenedBefore, value);
  }

  // ===================== التوكنات المشفرة (Encrypted Tokens) =====================

  /// حفظ توكنات الجلسة بشكل مشفر بالكامل وآمن عبر flutter_secure_storage
  Future<void> saveTokens({required String access, required String refresh}) async {
    _cachedAccessToken = access;
    _cachedRefreshToken = refresh;

    await _secureStorage.write(
      key: _keyAccessToken,
      value: access,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
    await _secureStorage.write(
      key: _keyRefreshToken,
      value: refresh,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
  }

  String? get accessToken => _cachedAccessToken;
  String? get refreshToken => _cachedRefreshToken;

  /// هل يوجد توكن محفوظ؟
  bool get hasToken => _cachedAccessToken != null && _cachedAccessToken!.trim().isNotEmpty;

  /// هل التوكن منتهي الصلاحية؟
  bool get isTokenExpired => !hasToken || JwtDecoder.isExpired(_cachedAccessToken!);

  /// هل توكن التجديد طويل المدى (Refresh Token) منتهي الصلاحية؟
  bool get isRefreshTokenExpired {
    if (_cachedRefreshToken == null || _cachedRefreshToken!.trim().isEmpty) return true;
    try {
      return JwtDecoder.isExpired(_cachedRefreshToken!);
    } catch (_) {
      return false;
    }
  }

  /// هل الجلسة نشطة وتعتبر معتمدة محلياً؟ (سواء كان توكن الوصول سارياً، أو توكن التجديد سارياً للأوفلاين)
  bool get isAuthenticated => hasToken && (!isTokenExpired || !isRefreshTokenExpired);

  // ===================== بيانات المستخدم (User Data) =====================

  Future<void> saveUser(Map<String, dynamic> userJson) async {
    _cachedUserData = userJson;
    final encoded = jsonEncode(userJson);
    await _secureStorage.write(
      key: _keyUserData,
      value: encoded,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
  }

  Map<String, dynamic>? get user => _cachedUserData;
  String? get userRole => _cachedUserData?['role'] as String?;

  // ===================== كلمات السر والبيانات الحساسة =====================

  /// حفظ كلمة المرور مشفرة عند اختيار تذكر البيانات
  Future<void> saveCredentials({required String email, required String password}) async {
    final key = '$_keySavedPasswordPrefix${email.trim().toLowerCase()}';
    await _secureStorage.write(
      key: key,
      value: password,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
    await _prefs.setString(_keyLastUserEmail, email.trim().toLowerCase());
  }

  /// استرجاع كلمة المرور المحفوظة للمستخدم
  Future<String?> getSavedPassword(String email) async {
    final key = '$_keySavedPasswordPrefix${email.trim().toLowerCase()}';
    return await _secureStorage.read(
      key: key,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
  }

  String? get lastUserEmail => _prefs.getString(_keyLastUserEmail);

  // ===================== معرف التثبيت للجهاز (Installation ID) =====================

  Future<void> saveInstallationId(String id) async {
    _cachedInstallationId = id;
    await _secureStorage.write(
      key: _keyInstallationId,
      value: id,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
  }

  String? get installationId => _cachedInstallationId;

  // ===================== تخزين آمن عام =====================

  Future<void> writeSecure(String key, String value) async {
    await _secureStorage.write(
      key: key,
      value: value,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
  }

  Future<String?> readSecure(String key) async {
    return await _secureStorage.read(
      key: key,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
  }

  Future<void> deleteSecure(String key) async {
    await _secureStorage.delete(
      key: key,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
  }

  // ===================== تسجيل الخروج وتصفير الجلسة =====================

  // ===================== طابور حركات الحضور دون إنترنت (Offline Queue) =====================
  static const String _keyOfflineAttendanceQueue = 'offline_attendance_queue';
  static const String _keyCachedAttendanceHistory = 'cached_attendance_history';

  List<Map<String, dynamic>> getOfflineAttendanceQueue() {
    final raw = _prefs.getString(_keyOfflineAttendanceQueue);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  int get pendingOfflineRecordsCount => getOfflineAttendanceQueue().length;

  Future<void> saveOfflineAttendanceRecord(Map<String, dynamic> record) async {
    final queue = getOfflineAttendanceQueue();
    final key = record['idempotency_key']?.toString();
    queue.removeWhere((item) => item['idempotency_key']?.toString() == key);
    queue.add(record);
    await _prefs.setString(_keyOfflineAttendanceQueue, jsonEncode(queue));
  }

  Future<void> removeOfflineAttendanceRecord(String idempotencyKey) async {
    final queue = getOfflineAttendanceQueue();
    queue.removeWhere((item) => item['idempotency_key']?.toString() == idempotencyKey);
    await _prefs.setString(_keyOfflineAttendanceQueue, jsonEncode(queue));
  }

  Future<void> clearOfflineAttendanceQueue() async {
    await _prefs.remove(_keyOfflineAttendanceQueue);
  }

  // ===================== كاش سجل الحركات للعرض دون إنترنت =====================

  List<Map<String, dynamic>> getCachedAttendanceHistory() {
    final raw = _prefs.getString(_keyCachedAttendanceHistory);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedAttendanceHistory(List<Map<String, dynamic>> history) async {
    await _prefs.setString(_keyCachedAttendanceHistory, jsonEncode(history));
  }


  // ===================== كاش التخزين المؤقت العام (Offline First Cache) =====================
  static const String _keyCachedDashboardStats = 'cached_dashboard_stats';
  static const String _keyCachedEmployees = 'cached_employees';
  static const String _keyCachedAttendanceRecords = 'cached_attendance_records';
  static const String _keyCachedJoinRequests = 'cached_join_requests';
  static const String _keyCachedDevices = 'cached_devices';
  static const String _keyCachedSuperAdmins = 'cached_super_admins';
  static const String _keyCachedPendingAdmins = 'cached_pending_admins';
  static const String _keyCachedAuditLogs = 'cached_audit_logs';
  static const String _keyCachedEmployeeRequests = 'cached_employee_requests';
  static const String _keyCachedWorksite = 'cached_worksite';

  // 1. لوحة الإحصائيات (Dashboard Stats)
  Map<String, dynamic>? getCachedDashboardStats() {
    final raw = _prefs.getString(_keyCachedDashboardStats);
    if (raw == null || raw.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedDashboardStats(Map<String, dynamic> stats) async {
    await _prefs.setString(_keyCachedDashboardStats, jsonEncode(stats));
  }

  // 2. موظفو المنشأة (Employees)
  List<Map<String, dynamic>> getCachedEmployees() {
    final raw = _prefs.getString(_keyCachedEmployees);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedEmployees(List<Map<String, dynamic>> list) async {
    await _prefs.setString(_keyCachedEmployees, jsonEncode(list));
  }

  // 3. سجلات حركات الحضور ورصد خارج النطاق (Attendance Records)
  List<Map<String, dynamic>> getCachedAttendanceRecords() {
    final raw = _prefs.getString(_keyCachedAttendanceRecords);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedAttendanceRecords(List<Map<String, dynamic>> list) async {
    await _prefs.setString(_keyCachedAttendanceRecords, jsonEncode(list));
  }

  // 4. طلبات الانضمام (Join Requests)
  List<Map<String, dynamic>> getCachedJoinRequests() {
    final raw = _prefs.getString(_keyCachedJoinRequests);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedJoinRequests(List<Map<String, dynamic>> list) async {
    await _prefs.setString(_keyCachedJoinRequests, jsonEncode(list));
  }

  // 5. الأجهزة المعتمدة للموظفين (Devices)
  List<Map<String, dynamic>> getCachedDevices() {
    final raw = _prefs.getString(_keyCachedDevices);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedDevices(List<Map<String, dynamic>> list) async {
    await _prefs.setString(_keyCachedDevices, jsonEncode(list));
  }

  // 6. مدراء المنشآت لسوبر الأدمن (Super Admin Admins)
  List<Map<String, dynamic>> getCachedSuperAdmins() {
    final raw = _prefs.getString(_keyCachedSuperAdmins);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedSuperAdmins(List<Map<String, dynamic>> list) async {
    await _prefs.setString(_keyCachedSuperAdmins, jsonEncode(list));
  }

  // 7. طلبات المدراء المعلقة لسوبر الأدمن (Pending Admins)
  List<Map<String, dynamic>> getCachedPendingAdmins() {
    final raw = _prefs.getString(_keyCachedPendingAdmins);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedPendingAdmins(List<Map<String, dynamic>> list) async {
    await _prefs.setString(_keyCachedPendingAdmins, jsonEncode(list));
  }

  // 8. سجل الرقابة والتدقيق (Audit Logs)
  List<Map<String, dynamic>> getCachedAuditLogs() {
    final raw = _prefs.getString(_keyCachedAuditLogs);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedAuditLogs(List<Map<String, dynamic>> list) async {
    await _prefs.setString(_keyCachedAuditLogs, jsonEncode(list));
  }

  // 9. طلبات الموظف (Employee Requests)
  List<Map<String, dynamic>> getCachedEmployeeRequests() {
    final raw = _prefs.getString(_keyCachedEmployeeRequests);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedEmployeeRequests(List<Map<String, dynamic>> list) async {
    await _prefs.setString(_keyCachedEmployeeRequests, jsonEncode(list));
  }

  // 10. موقع العمل المعتمد (Worksite Location)
  Map<String, dynamic>? getCachedWorksite() {
    final raw = _prefs.getString(_keyCachedWorksite);
    if (raw == null || raw.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedWorksite(Map<String, dynamic> site) async {
    await _prefs.setString(_keyCachedWorksite, jsonEncode(site));
  }

  // 11. الدوام الرسمي الموحد للمنشأة (Shift Timing)
  static const String _keyCachedShift = 'cached_shift';

  Map<String, dynamic>? getCachedShift() {
    final raw = _prefs.getString(_keyCachedShift);
    if (raw == null || raw.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedShift(Map<String, dynamic> shift) async {
    await _prefs.setString(_keyCachedShift, jsonEncode(shift));
  }

  Future<void> clearAuth() async {
    _cachedAccessToken = null;
    _cachedRefreshToken = null;
    _cachedUserData = null;

    await _secureStorage.delete(
      key: _keyAccessToken,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
    await _secureStorage.delete(
      key: _keyRefreshToken,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
    await _secureStorage.delete(
      key: _keyUserData,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );

    // مسح الكاش المرتبط بالمستخدم السابق لمنع تداخل البيانات عند تبديل الحسابات
    const userScopedKeys = [
      _keyCachedDashboardStats,
      _keyCachedEmployees,
      _keyCachedAttendanceRecords,
      _keyCachedJoinRequests,
      _keyCachedDevices,
      _keyCachedSuperAdmins,
      _keyCachedPendingAdmins,
      _keyCachedAuditLogs,
      _keyCachedEmployeeRequests,
      _keyCachedAttendanceHistory,
      _keyCachedWorksite,
      _keyCachedShift,
      'worksite_name',
      'worksite_lat',
      'worksite_lng',
      'worksite_radius',
      'worksite_address',
    ];
    for (final k in userScopedKeys) {
      await _prefs.remove(k);
    }
  }

  Future<void> clearAll() async {
    await clearAuth();
    await _secureStorage.deleteAll(
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
    await _prefs.clear();
  }
}
