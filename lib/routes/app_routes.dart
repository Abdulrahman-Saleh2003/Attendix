/// أسماء المسارات (Routes) المعيارية والمركزية للتطبيق
class AppRoutes {
  // شاشات البداية والترحيب والمصادقة
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';

  // شاشات اختيار المنشأة والاعتماد
  static const String chooseOrganization = '/organization/choose';
  static const String joinStatus = '/organization/join-status';

  // شاشة الحاوية الرئيسية للتنقل (GoogleNavBar)
  static const String mainNavigation = '/main';

  // شاشات الموظف
  static const String punchAttendance = '/employee/punch';
  static const String attendanceHistory = '/employee/history';
  static const String employeeRequests = '/employee/requests';
  static const String employeeProfile = '/employee/profile';

  // شاشات مدير المنشأة (Admin)
  static const String adminDashboard = '/admin/dashboard';
  static const String adminJoinRequests = '/admin/join-requests';
  static const String adminEmployees = '/admin/employees';
  static const String adminDevices = '/admin/devices';
  static const String adminAttendanceRecords = '/admin/attendance-records';
  static const String employeeDetail = '/admin/employee-detail';
  static const String setWorksiteLocation = '/admin/set-worksite';

  // شاشات السوبر أدمن (Super Admin)
  static const String superAdminAdmins = '/super-admin/admins';
  static const String superAdminAudit = '/super-admin/audit';
}
