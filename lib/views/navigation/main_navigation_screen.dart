import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import '../../controllers/auth/auth_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../employee/punch_attendance_screen.dart';
import '../employee/attendance_history_screen.dart';
import '../employee/employee_requests_screen.dart';
import '../employee/employee_profile_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/set_shift_schedule_screen.dart';
import '../admin/admin_devices_screen.dart';
import '../admin/admin_join_requests_screen.dart';
import '../admin/admin_employees_screen.dart';
import '../admin/set_worksite_location_screen.dart';
import '../super_admin/super_admin_admins_screen.dart';
import '../super_admin/super_admin_requests_screen.dart';
import '../super_admin/super_admin_audit_screen.dart';
import '../../widgets/offline_banner.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final isSuperAdmin = user?.isSuperAdmin ?? false;
    final isAdmin = (user?.role == 'ADMIN');
    final isDeputy = user?.isDeputy ?? false;

    // تحديد الشاشات وعناصر شريط التنقل بحسب الدور
    List<Widget> screens;
    List<GButton> tabs;

    if (isSuperAdmin) {
      screens = const [
        SuperAdminAdminsScreen(),
        SuperAdminRequestsScreen(),
        SuperAdminAuditScreen(),
        EmployeeProfileScreen(),
      ];
      tabs = [
        GButton(icon: Icons.admin_panel_settings_rounded, text: 'المدراء', textStyle: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.how_to_reg_rounded, text: 'الطلبات', textStyle: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.security_rounded, text: 'الرقابة', textStyle: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.person_rounded, text: 'حسابي', textStyle: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
      ];
    } else if (isAdmin) {
      screens = const [
        AdminDashboardScreen(),
        SetShiftScheduleScreen(),
        AdminDevicesScreen(),
        AdminJoinRequestsScreen(),
        AdminEmployeesScreen(),
        SetWorksiteLocationScreen(),
        EmployeeProfileScreen(),
      ];
      tabs = [
        GButton(icon: Icons.dashboard_rounded, text: 'الرئيسية', textStyle: TextStyle(fontSize: context.sp(9.5), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.schedule_rounded, text: 'الدوام', textStyle: TextStyle(fontSize: context.sp(9.5), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.phonelink_lock_rounded, text: 'الأجهزة', textStyle: TextStyle(fontSize: context.sp(9.5), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.how_to_reg_rounded, text: 'الطلبات', textStyle: TextStyle(fontSize: context.sp(9.5), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.people_rounded, text: 'الموظفون', textStyle: TextStyle(fontSize: context.sp(9.5), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.location_on_rounded, text: 'الموقع', textStyle: TextStyle(fontSize: context.sp(9.5), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.person_rounded, text: 'حسابي', textStyle: TextStyle(fontSize: context.sp(9.5), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
      ];
    } else if (isDeputy) {
      screens = const [
        PunchAttendanceScreen(),
        AdminDashboardScreen(),
        AdminDevicesScreen(),
        AdminJoinRequestsScreen(),
        EmployeeProfileScreen(),
      ];
      tabs = [
        GButton(icon: Icons.fingerprint_rounded, text: 'البصمة', textStyle: TextStyle(fontSize: context.sp(11), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.dashboard_rounded, text: 'الإدارة', textStyle: TextStyle(fontSize: context.sp(11), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.phonelink_lock_rounded, text: 'الأجهزة', textStyle: TextStyle(fontSize: context.sp(11), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.how_to_reg_rounded, text: 'الموافقات', textStyle: TextStyle(fontSize: context.sp(11), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.person_rounded, text: 'حسابي', textStyle: TextStyle(fontSize: context.sp(11), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
      ];
    } else {
      // الموظف العادي - 4 تبويبات فقط ولا يوجد خيار تحديد موقع العمل
      screens = const [
        PunchAttendanceScreen(),
        AttendanceHistoryScreen(),
        EmployeeRequestsScreen(),
        EmployeeProfileScreen(),
      ];
      tabs = [
        GButton(icon: Icons.fingerprint_rounded, text: 'التبصيم', textStyle: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.history_rounded, text: 'سجلي', textStyle: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.assignment_rounded, text: 'طلباتي', textStyle: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
        GButton(icon: Icons.person_rounded, text: 'حسابي', textStyle: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
      ];
    }

    if (_selectedIndex >= screens.length) {
      _selectedIndex = 0;
    }

    final navPaddingH = isAdmin ? context.w(6).clamp(4.0, 10.0) : context.w(12).clamp(8.0, 20.0);
    final navPaddingV = context.h(8).clamp(6.0, 12.0);
    final tabPaddingH = isAdmin ? context.w(6).clamp(4.0, 8.0) : context.w(10).clamp(8.0, 16.0);
    final tabPaddingV = context.h(8).clamp(6.0, 11.0);
    final iconSize = isAdmin ? 18.0 : context.w(20).clamp(18.0, 22.0);
    final gap = isAdmin ? 3.0 : context.w(4).clamp(3.0, 6.0);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: screens,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(top: BorderSide(color: AppColors.border, width: 0.8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 15,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: navPaddingH, vertical: navPaddingV),
            child: GNav(
              gap: gap,
              activeColor: AppColors.brandNavy,
              iconSize: iconSize,
              padding: EdgeInsets.symmetric(horizontal: tabPaddingH, vertical: tabPaddingV),
              duration: const Duration(milliseconds: 300),
              tabBackgroundColor: AppColors.brandNavy.withValues(alpha: 0.08),
              color: AppColors.textMuted,
              tabs: tabs,
              selectedIndex: _selectedIndex,
              onTabChange: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
            ),
          ),
        ),
      ),
    );
  }
}
