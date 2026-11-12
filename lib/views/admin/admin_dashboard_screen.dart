import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../controllers/auth/auth_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../routes/app_routes.dart';
import '../../widgets/metric_card.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchDashboardStats();
      ref.read(adminProvider.notifier).fetchJoinRequests(status: 'PENDING');
      ref.read(adminProvider.notifier).fetchDevices();
      ref.read(adminProvider.notifier).fetchAttendanceRecords();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final adminState = ref.watch(adminProvider);
    final stats = adminState.stats;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('لوحة تحكم المدير', style: TextStyle(fontSize: context.sp(18))),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(adminProvider.notifier).fetchDashboardStats();
              ref.read(adminProvider.notifier).fetchJoinRequests(status: 'PENDING');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // كارت المنشأة والكود
                Container(
                  padding: EdgeInsets.all(context.w(18)),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.brandNavy, Color(0xFF1E3A8A)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.organizationName ?? 'منشأة الإدارة',
                              style: TextStyle(fontSize: context.sp(18), fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                            context.gapH(4),
                            Text(
                              'المدير المسؤول: ${user?.fullName ?? ""}',
                              style: TextStyle(fontSize: context.sp(12), color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          final code = user?.organizationCode;
                          if (code != null && code.isNotEmpty) {
                            Clipboard.setData(ClipboardData(text: code));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('تم نسخ كود المنشأة إلى الحافظة بنجاح'),
                                backgroundColor: AppColors.checkinEmerald,
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: context.w(12), vertical: context.h(6)),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                user?.organizationCode ?? 'CODE',
                                style: TextStyle(fontSize: context.sp(13), fontWeight: FontWeight.w800, color: Colors.white),
                              ),
                              context.gapW(6),
                              Icon(Icons.copy_rounded, size: context.w(14), color: Colors.white70),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                context.gapH(20),

                Text(
                  'مؤشرات الحضور اليوم',
                  style: TextStyle(fontSize: context.sp(16), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                context.gapH(12),

                // بطاقات المؤشرات الـ 4
                Row(
                  children: [
                    Expanded(
                      child: MetricCard(
                        title: 'الحاضرون اليوم',
                        value: '${stats?.presentToday ?? 0}',
                        icon: Icons.check_circle_outline,
                        iconColor: AppColors.checkinEmerald,
                      ),
                    ),
                    context.gapW(12),
                    Expanded(
                      child: MetricCard(
                        title: 'الغائبون اليوم',
                        value: '${stats?.absentToday ?? 0}',
                        icon: Icons.cancel_outlined,
                        iconColor: AppColors.checkoutRose,
                      ),
                    ),
                  ],
                ),
                context.gapH(12),

                Row(
                  children: [
                    Expanded(
                      child: MetricCard(
                        title: 'طلبات الانضمام المعلقة',
                        value: '${adminState.joinRequests.length}',
                        icon: Icons.person_add_outlined,
                        iconColor: AppColors.amberWarning,
                      ),
                    ),
                    context.gapW(12),
                    Expanded(
                      child: MetricCard(
                        title: 'أجهزة بانتظار الاعتماد',
                        value: '${adminState.devices.where((d) => d.isPending).length}',
                        icon: Icons.phone_android_rounded,
                        iconColor: const Color(0xFF6366F1),
                      ),
                    ),
                  ],
                ),
                context.gapH(28),

                Text(
                  'الوصول السريع وإدارة المنشأة',
                  style: TextStyle(fontSize: context.sp(16), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                context.gapH(12),

                _buildQuickActionTile(
                  context: context,
                  title: 'اعتماد وتوثيق أجهزة الموظفين',
                  subtitle: '${adminState.devices.where((d) => d.isPending).length} أجهزة بانتظار الموافقة والربط',
                  icon: Icons.verified_user_outlined,
                  badgeCount: adminState.devices.where((d) => d.isPending).length,
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRoutes.adminDevices);
                  },
                ),
                context.gapH(10),

                _buildQuickActionTile(
                  context: context,
                  title: 'طلبات انضمام الموظفين',
                  subtitle: '${adminState.joinRequests.length} طلبات جديدة بانتظار قرارك',
                  icon: Icons.how_to_reg_outlined,
                  badgeCount: adminState.joinRequests.length,
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRoutes.adminJoinRequests);
                  },
                ),
                context.gapH(10),

                _buildQuickActionTile(
                  context: context,
                  title: 'سجل حركات الحضور ورصد خارج النطاق',
                  subtitle: 'مراجعة وتدقيق الحركات غير المحسوبة المسجلة خارج مقر العمل',
                  icon: Icons.location_off_outlined,
                  badgeColor: AppColors.checkoutRose,
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRoutes.adminAttendanceRecords);
                  },
                ),
                context.gapH(10),

                _buildQuickActionTile(
                  context: context,
                  title: 'دليل موظفي المنشأة',
                  subtitle: 'استعراض بيانات الموظفين وحالاتهم والورديات',
                  icon: Icons.badge_outlined,
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRoutes.adminEmployees);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    int? badgeCount,
    Color? badgeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(context.w(16)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(context.w(10)),
              decoration: BoxDecoration(
                color: AppColors.brandNavy.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.brandNavy, size: context.w(22).clamp(18.0, 26.0)),
            ),
            context.gapW(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  context.gapH(3),
                  Text(subtitle, style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted)),
                ],
              ),
            ),
            if (badgeCount != null && badgeCount > 0) ...[
              Container(
                padding: EdgeInsets.symmetric(horizontal: context.w(10), vertical: context.h(4)),
                decoration: BoxDecoration(
                  color: badgeColor ?? AppColors.amberWarning,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('$badgeCount', style: TextStyle(color: Colors.white, fontSize: context.sp(11), fontWeight: FontWeight.w700)),
              ),
              context.gapW(8),
            ],
            Icon(Icons.arrow_forward_ios, size: context.w(14), color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
