import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../views/admin/admin_attendance_records_screen.dart';
import '../views/admin/admin_dashboard_screen.dart';
import '../views/admin/admin_devices_screen.dart';
import '../views/admin/admin_employees_screen.dart';
import '../views/admin/admin_join_requests_screen.dart';
import '../views/admin/employee_detail_screen.dart';
import '../views/admin/set_worksite_location_screen.dart';
import '../views/auth/login_screen.dart';
import '../views/auth/register_screen.dart';
import '../views/employee/attendance_history_screen.dart';
import '../views/employee/employee_profile_screen.dart';
import '../views/employee/employee_requests_screen.dart';
import '../views/employee/punch_attendance_screen.dart';
import '../views/navigation/main_navigation_screen.dart';
import '../views/organization/choose_organization_screen.dart';
import '../views/organization/join_status_screen.dart';
import '../views/splash/splash_screen.dart';
import '../views/super_admin/super_admin_admins_screen.dart';
import '../views/super_admin/super_admin_audit_screen.dart';
import 'app_routes.dart';

/// موجه وموزع المسارات الرئيسي للتطبيق (App Router)
class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return _buildPageRoute(const SplashScreen(), settings);

      case AppRoutes.login:
        return _buildPageRoute(const LoginScreen(), settings);

      case AppRoutes.register:
        return _buildPageRoute(const RegisterScreen(), settings);

      case AppRoutes.chooseOrganization:
        return _buildPageRoute(const ChooseOrganizationScreen(), settings);

      case AppRoutes.joinStatus:
        return _buildPageRoute(const JoinStatusScreen(), settings);

      case AppRoutes.mainNavigation:
        return _buildPageRoute(const MainNavigationScreen(), settings);

      case AppRoutes.punchAttendance:
        return _buildPageRoute(const PunchAttendanceScreen(), settings);

      case AppRoutes.attendanceHistory:
        return _buildPageRoute(const AttendanceHistoryScreen(), settings);

      case AppRoutes.employeeRequests:
        return _buildPageRoute(const EmployeeRequestsScreen(), settings);

      case AppRoutes.employeeProfile:
        return _buildPageRoute(const EmployeeProfileScreen(), settings);

      case AppRoutes.adminDashboard:
        return _buildPageRoute(const AdminDashboardScreen(), settings);

      case AppRoutes.adminJoinRequests:
        return _buildPageRoute(const AdminJoinRequestsScreen(), settings);

      case AppRoutes.adminEmployees:
        return _buildPageRoute(const AdminEmployeesScreen(), settings);

      case AppRoutes.adminDevices:
        return _buildPageRoute(const AdminDevicesScreen(), settings);

      case AppRoutes.adminAttendanceRecords:
        return _buildPageRoute(const AdminAttendanceRecordsScreen(), settings);

      case AppRoutes.employeeDetail:
        final emp = settings.arguments as UserModel?;
        return _buildPageRoute(EmployeeDetailScreen(employee: emp), settings);

      case AppRoutes.setWorksiteLocation:
        return _buildPageRoute(const SetWorksiteLocationScreen(), settings);

      case AppRoutes.superAdminAdmins:
        return _buildPageRoute(const SuperAdminAdminsScreen(), settings);

      case AppRoutes.superAdminAudit:
        return _buildPageRoute(const SuperAdminAuditScreen(), settings);

      default:
        return _buildPageRoute(
          Scaffold(
            appBar: AppBar(title: const Text('الصفحة غير موجودة')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('المسار (${settings.name}) غير معروف.'),
                ],
              ),
            ),
          ),
          settings,
        );
    }
  }

  /// حركة انتقال ناعمة وسريعة بين الشاشات
  static PageRouteBuilder<dynamic> _buildPageRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.05, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeInOut;

        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        final offsetAnimation = animation.drive(tween);
        final fadeAnimation = animation.drive(Tween(begin: 0.0, end: 1.0));

        return SlideTransition(
          position: offsetAnimation,
          child: FadeTransition(
            opacity: fadeAnimation,
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 250),
    );
  }
}
