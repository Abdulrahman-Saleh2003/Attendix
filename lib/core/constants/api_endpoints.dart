class ApiEndpoints {
  // الرابط السحابي الرسمي المعتمد على Render
  static const String urlBase = "https://attendixbackend.onrender.com";

  // الرابط الأساسي للسيرفر
  static String get baseUrl {
    return urlBase;
  }

  // مسارات الحسابات والمصادقة
  static const String login = '/api/accounts/login/';
  static const String logout = '/api/accounts/logout/';
  static const String registerAdmin = '/api/accounts/register-admin/';
  static const String notifyNewAccount = '/api/accounts/notify-new-account/';
  static const String tokenRefresh = '/api/accounts/token/refresh/';
  static const String profile = '/api/accounts/profile/';
  static const String changePassword = '/api/accounts/change-password/';
  static const String superAdminAdmins = '/api/accounts/superadmin/admins/';
  static const String superAdminPendingAdmins = '/api/accounts/superadmin/pending-admins/';
  static String superAdminAdminDetail(String id) => '/api/accounts/superadmin/admins/$id/';
  static String superAdminAdminDecide(String id) => '/api/accounts/superadmin/admins/$id/decide/';
  static String superAdminToggleOrgStatus(String orgId) => '/api/org/manage/$orgId/toggle-status/';

  // مسارات الهيكل التنظيمي والمنشآت
  static const String availableOrganizations = '/api/org/available/';
  static const String manageOrganizations = '/api/org/manage/';
  static const String departments = '/api/org/departments/';
  static const String worksites = '/api/org/worksites/';
  static const String shifts = '/api/org/shifts/';
  static const String currentShift = '/api/org/shifts/current/';

  // مسارات الموظفين والأجهزة
  static const String registerEmployee = '/api/employees/register/';
  static const String joinRequests = '/api/employees/join-requests/';
  static const String adminJoinRequests = '/api/employees/admin/join-requests/';
  static String adminDecideJoinRequest(String id) => '/api/employees/admin/join-requests/$id/decide/';
  static const String registerDevice = '/api/employees/devices/register/';
  static const String adminEmployees = '/api/employees/admin/list/';
  static String adminEmployeeDetail(String id) => '/api/employees/admin/$id/';
  static String adminEmployeeStatus(String id) => '/api/employees/admin/$id/status/';

  // مسارات إدارة واعتماد أجهزة الموظفين
  static const String adminDevices = '/api/employees/admin/devices/';
  static String adminApproveDevice(String id) => '/api/employees/admin/devices/$id/approve/';
  static String adminRejectDevice(String id) => '/api/employees/admin/devices/$id/reject/';
  static String adminResetDevice(String employeeId) => '/api/employees/admin/$employeeId/reset-device/';

  // مسارات الحضور والانصراف والطلبات
  static const String recordAttendance = '/api/attendance/record/';
  static const String myAttendanceHistory = '/api/attendance/my-history/';
  static const String myAttendanceSummary = '/api/attendance/my-summary/';
  static const String adminAttendanceRecords = '/api/attendance/admin/records/';
  static String adminDecideAttendanceRecord(String id) => '/api/attendance/admin/records/$id/decide/';
  static const String adminDashboardStats = '/api/attendance/admin/dashboard-stats/';
  static const String adminAuditLogs = '/api/attendance/admin/audit-logs/';
  static const String employeeRequests = '/api/attendance/requests/';
  static String adminDecideRequest(String id) => '/api/attendance/requests/$id/decide/';
  static const String adminExportPdf = '/api/attendance/admin/export/pdf/';
  static const String adminExportExcel = '/api/attendance/admin/export/excel/';
}
