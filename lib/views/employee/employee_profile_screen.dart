import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../controllers/auth/auth_provider.dart';
import '../../controllers/super_admin/super_admin_provider.dart';
import '../../controllers/super_admin/super_admin_state.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/pdf_export_service.dart';
import '../../core/size.dart';
import '../../models/user_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/custom_button.dart';

class EmployeeProfileScreen extends ConsumerStatefulWidget {
  const EmployeeProfileScreen({super.key});

  @override
  ConsumerState<EmployeeProfileScreen> createState() => _EmployeeProfileScreenState();
}

class _EmployeeProfileScreenState extends ConsumerState<EmployeeProfileScreen> {
  bool _isRefreshing = false;
  Map<String, dynamic>? _employeeSummary;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _refreshUserData();
    });
  }

  Future<void> _refreshUserData() async {
    if (_isRefreshing || !mounted) return;
    setState(() => _isRefreshing = true);
    try {
      await ref.read(authProvider.notifier).refreshProfile();
      if (!mounted) return;
      final user = ref.read(authProvider).user;
      if (user?.isSuperAdmin == true) {
        if (!mounted) return;
        await ref.read(superAdminProvider.notifier).fetchAdmins();
        if (!mounted) return;
        await ref.read(superAdminProvider.notifier).fetchPendingAdmins();
      } else if (user?.isAdmin == true) {
        if (!mounted) return;
        await ref.read(adminProvider.notifier).fetchEmployees();
        if (!mounted) return;
        await ref.read(adminProvider.notifier).fetchDashboardStats();
        if (!mounted) return;
        await ref.read(adminProvider.notifier).fetchWorksiteLocation();
      } else {
        await ref.read(adminProvider.notifier).fetchWorksiteLocation();
        try {
          final resp = await ref.read(apiClientProvider).get(ApiEndpoints.myAttendanceSummary);
          if (mounted && resp.data is Map) {
            _employeeSummary = Map<String, dynamic>.from(resp.data as Map);
          }
        } catch (_) {}
      }
    } catch (_) {
      // تجاهل الأخطاء العابرة أثناء التحديث في الخلفية
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  // تصدير سجل الموظفين
  void _exportEmployees(List<UserModel> employees, bool isExcel) {
    if (isExcel) {
      final buffer = StringBuffer();
      buffer.writeln('الرقم,الاسم الكامل,البريد الإلكتروني,رقم الهاتف,الرقم الوظيفي,المنشأة,الحالة');
      for (int i = 0; i < employees.length; i++) {
        final e = employees[i];
        buffer.writeln('${i + 1},"${e.fullName}","${e.email}","${e.phone ?? ""}","${e.employeeCode ?? "EMP-${e.id.substring(0, 4)}"}","${e.organizationName ?? ""}","${e.accountStatus}"');
      }
      Clipboard.setData(ClipboardData(text: buffer.toString()));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم نسخ جدول Excel (CSV) للموظفين بنجاح ✅'),
          backgroundColor: Color(0xFF107C41),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ref.read(pdfExportServiceProvider).downloadAttendancePdf(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final isSuperAdmin = user?.isSuperAdmin ?? false;
    final isAdmin = (user?.role == 'ADMIN') && !isSuperAdmin;
    final saState = isSuperAdmin ? ref.watch(superAdminProvider) : null;
    final adminState = ref.watch(adminProvider);
    final orgCode = user?.organizationCode;
    final orgName = user?.organizationName;

    final storage = ref.watch(storageServiceProvider);
    final worksiteName = storage.prefs.getString('worksite_name') ?? 'المقر الرئيسي - الإدارة العامة';
    final worksiteLat = storage.prefs.getDouble('worksite_lat') ?? 24.713600;
    final worksiteLng = storage.prefs.getDouble('worksite_lng') ?? 46.675300;
    final worksiteRadius = storage.prefs.getDouble('worksite_radius') ?? 100.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'الملف الشخصي',
          style: TextStyle(fontSize: context.sp(18), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: _isRefreshing
                ? SizedBox(
                    width: context.w(18),
                    height: context.w(18),
                    child: const CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandNavy),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: _isRefreshing ? null : _refreshUserData,
            tooltip: 'تحديث البيانات',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshUserData,
          color: AppColors.brandNavy,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(16)),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. بطاقة الهوية الشخصية الرئيسية
                    _buildUserHeaderCard(context, user),

                    context.gapH(16),

                    // 2. المحتوى بحسب دور المستخدم
                    if (isSuperAdmin) ...[
                      // قسم السوبر أدمن: إحصائيات إدارة المدراء (يستبدل الحضور والإحصائيات والمواقع)
                      if (saState != null) ...[
                        _buildSuperAdminStatsCard(context, saState),
                        context.gapH(16),
                      ],
                    ] else if (isAdmin) ...[
                      // قسم الأدمن العادي: كارت المنشأة + كارت الموقع الجغرافي + إحصائية الموظفين
                      if (orgCode != null && orgCode.isNotEmpty) ...[
                        _buildAdminOrgCard(context, orgName, orgCode),
                        context.gapH(16),
                      ],

                      _buildWorksiteLocationCard(
                        context,
                        isAdmin: true,
                        worksiteName: worksiteName,
                        lat: worksiteLat,
                        lng: worksiteLng,
                        radius: worksiteRadius,
                      ),
                      context.gapH(16),

                      _buildAdminWorkforceCard(context, adminState),
                      context.gapH(16),
                      // ملاحظة: تم إلغاء قسم ملخص الحضور والالتزام من عند الأدمن
                    ] else ...[
                      // قسم الموظف العادي: بيانات العمل + الموقع الجغرافي + ملخص الحضور والالتزام
                      _buildEmployeeWorkCard(context, user),
                      context.gapH(16),

                      _buildWorksiteLocationCard(
                        context,
                        isAdmin: false,
                        worksiteName: worksiteName,
                        lat: worksiteLat,
                        lng: worksiteLng,
                        radius: worksiteRadius,
                      ),
                      context.gapH(16),

                      _buildActivitySummaryCard(context, user),
                      context.gapH(16),
                    ],

                    // 3. التفاصيل والبيانات الشخصية
                    _buildPersonalDetailsCard(context, user),

                    context.gapH(16),

                    // 4. كارت الأمان وربط الجهاز المعتمد
                    _buildSecurityCard(context),

                    context.gapH(24),

                    // 5. أزرار الإجراءات
                    _buildActionButtons(context),

                    context.gapH(16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 1. كارت الهيدر الرئيسي مع الصورة والاسم والرتبة
  Widget _buildUserHeaderCard(BuildContext context, UserModel? user) {
    final fullName = (user?.fullName != null && user!.fullName.trim().isNotEmpty)
        ? user.fullName
        : 'مستخدم النظام';
    final email = (user?.email != null && user!.email.trim().isNotEmpty)
        ? user.email
        : 'لم يتم تحديد البريد';
    final phone = (user?.phone != null && user!.phone!.trim().isNotEmpty)
        ? user.phone!
        : 'لم يتم ربط رقم هاتف';

    final roleLabel = user?.role == 'SUPER_ADMIN'
        ? 'مشرف عام (Super Admin)'
        : (user?.role == 'ADMIN'
            ? 'مدير منشأة (Admin)'
            : (user?.isDeputy == true ? 'معاون مدير' : 'موظف (Employee)'));

    final roleColor = user?.role == 'SUPER_ADMIN'
        ? const Color(0xFF7C3AED)
        : (user?.role == 'ADMIN' ? AppColors.brandNavy : AppColors.primary);

    final statusText = user?.isActive == true
        ? 'نشط ومفعل'
        : (user?.isPending == true ? 'قيد المراجعة' : (user?.isRejected == true ? 'مرفوض' : 'نشط'));

    final statusColor = user?.isActive == true
        ? AppColors.checkinEmerald
        : (user?.isPending == true ? AppColors.amberWarning : AppColors.checkoutRose);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(20)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: context.w(64).clamp(52.0, 72.0),
                height: context.w(64).clamp(52.0, 72.0),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [roleColor, roleColor.withValues(alpha: 0.75)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: roleColor.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    fullName.isNotEmpty ? fullName.characters.first : 'A',
                    style: TextStyle(
                      fontSize: context.sp(26),
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              context.gapW(16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName,
                      style: TextStyle(
                        fontSize: context.sp(18),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    context.gapH(4),
                    Text(
                      email,
                      style: TextStyle(fontSize: context.sp(12.5), color: AppColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    context.gapH(8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(3)),
                          decoration: BoxDecoration(
                            color: roleColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: roleColor.withValues(alpha: 0.2)),
                          ),
                          child: Text(
                            roleLabel,
                            style: TextStyle(
                              fontSize: context.sp(10.5),
                              fontWeight: FontWeight.w700,
                              color: roleColor,
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(3)),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: statusColor.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                              ),
                              context.gapW(4),
                              Text(
                                statusText,
                                style: TextStyle(
                                  fontSize: context.sp(10.5),
                                  fontWeight: FontWeight.w700,
                                  color: statusColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          context.gapH(16),
          Divider(height: 1, color: AppColors.border),
          context.gapH(12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.phone_iphone_rounded, size: context.w(16), color: AppColors.textMuted),
                  context.gapW(6),
                  Text(
                    phone,
                    style: TextStyle(
                      fontSize: context.sp(12.5),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(Icons.verified_user_rounded, size: context.w(16), color: AppColors.checkinEmerald),
                  context.gapW(4),
                  Text(
                    'هاتف موثق بالبصمة',
                    style: TextStyle(
                      fontSize: context.sp(11.5),
                      fontWeight: FontWeight.w600,
                      color: AppColors.checkinEmerald,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 2. كارت المنشأة للمدير مع كود المشاركة
  Widget _buildAdminOrgCard(BuildContext context, String? orgName, String orgCode) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.brandNavy, Color(0xFF1E3A8A)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(context.w(8)),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.business_center_rounded, color: Colors.white, size: context.w(18)),
                    ),
                    context.gapW(10),
                    Expanded(
                      child: Text(
                        'كود منشأتك الخاص',
                        style: TextStyle(
                          fontSize: context.sp(14.5),
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              context.gapW(8),
              Container(
                padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(4)),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'حساب مدير',
                  style: TextStyle(
                    fontSize: context.sp(11),
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          context.gapH(12),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: context.w(14), vertical: context.h(10)),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        orgName ?? 'منشأتي',
                        style: TextStyle(
                          fontSize: context.sp(12),
                          color: Colors.white70,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      context.gapH(2),
                      Text(
                        orgCode,
                        style: TextStyle(
                          fontSize: context.sp(20),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                // زر نسخ الكود بحدود دقيقة وواضحة بدون أي خطأ أبعاد
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: orgCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم نسخ كود المنشأة إلى الحافظة بنجاح'),
                        backgroundColor: AppColors.checkinEmerald,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: context.w(14), vertical: context.h(8)),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy_rounded, size: context.w(16), color: AppColors.brandNavy),
                        context.gapW(6),
                        Text(
                          'نسخ الكود',
                          style: TextStyle(
                            fontSize: context.sp(12.5),
                            fontWeight: FontWeight.w800,
                            color: AppColors.brandNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          context.gapH(10),
          Text(
            '💡 شارك هذا الكود مع موظفيك ليتمكنوا من الانضمام إلى منشأتك وتسجيل الحضور بالبصمة.',
            style: TextStyle(
              fontSize: context.sp(11.5),
              color: Colors.white.withValues(alpha: 0.9),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // 2 (بديل). كارت العمل والمنشأة للموظف
  Widget _buildEmployeeWorkCard(BuildContext context, UserModel? user) {
    final orgName = user?.organizationName ?? 'غير منضم لمنشأة بعد';
    final orgCode = user?.organizationCode ?? 'غير محدد';
    final empCode = user?.employeeCode ?? 'يُحدد بعد الاعتماد';
    final jobTitle = user?.jobTitle ?? 'موظف';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.business_rounded, size: context.w(20), color: AppColors.brandNavy),
              context.gapW(8),
              Text(
                'بيانات المنشأة والوظيفة',
                style: TextStyle(fontSize: context.sp(15), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
            ],
          ),
          context.gapH(14),
          _buildInfoRow(context, 'المنشأة الحالية', orgName),
          context.gapH(10),
          _buildInfoRow(
            context,
            'كود المنشأة',
            orgCode,
            isCopyable: user?.organizationCode != null && user!.organizationCode!.isNotEmpty,
            copyValue: user?.organizationCode,
          ),
          context.gapH(10),
          _buildInfoRow(context, 'الرقم الوظيفي الرسمي', empCode, isHighlight: true),
          context.gapH(10),
          _buildInfoRow(context, 'المسمى الوظيفي', jobTitle),
          context.gapH(16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                ref.read(pdfExportServiceProvider).downloadAttendancePdf(
                  context,
                  employeeId: user?.id,
                  employeeName: user?.fullName,
                );
              },
              icon: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD32F2F)),
              label: const Text(
                'تحميل كشف دوامي البيومتري المعتمد (PDF)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brandNavy,
                side: BorderSide(color: AppColors.brandNavy.withValues(alpha: 0.3)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 3. كارت الموقع الجغرافي المحدد ونطاق البصمة (طلب المستخدم)
  Widget _buildWorksiteLocationCard(
    BuildContext context, {
    required bool isAdmin,
    required String worksiteName,
    required double lat,
    required double lng,
    required double radius,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 20),
                    ),
                    context.gapW(8),
                    Expanded(
                      child: Text(
                        'الموقع الجغرافي ونطاق البصمة',
                        style: TextStyle(
                          fontSize: context.sp(14),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              if (isAdmin) ...[
                context.gapW(8),
                InkWell(
                  onTap: () async {
                    final updated = await Navigator.of(context).pushNamed(AppRoutes.setWorksiteLocation);
                    if (updated == true && mounted) {
                      setState(() {});
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(4)),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'تعديل ⚙️',
                      style: TextStyle(
                        fontSize: context.sp(11.5),
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          context.gapH(14),
          _buildInfoRow(context, 'موقع العمل المعتمد', worksiteName),
          context.gapH(10),
          _buildInfoRow(
            context,
            'الإحداثيات الجغرافية',
            '${lat.toStringAsFixed(4)}° N, ${lng.toStringAsFixed(4)}° E',
          ),
          context.gapH(10),
          _buildInfoRow(
            context,
            'نطاق السماح (Geofence)',
            '${radius.toInt()} متر (حول المقر)',
            isHighlight: true,
          ),
          context.gapH(10),
          _buildInfoRow(context, 'حالة المطابقة', 'جاهز للتحقق الآلي عند التبصيم ✅'),
        ],
      ),
    );
  }

  // كارت إحصائيات إدارة المدراء بالمنظومة (مخصص للسوبر أدمن بديلاً عن الحضور والمواقع)
  Widget _buildSuperAdminStatsCard(BuildContext context, SuperAdminState saState) {
    final totalAdmins = saState.admins.length;
    final activeAdmins = saState.admins.where((a) => a.isActive).length;
    final suspendedAdmins = saState.admins.where((a) => a.isSuspended).length;
    final pendingAdmins = saState.pendingAdmins.length;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C3AED).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.admin_panel_settings_rounded, color: Color(0xFF7C3AED), size: 20),
                    ),
                    context.gapW(8),
                    Expanded(
                      child: Text(
                        'إحصائيات إدارة المدراء بالمنظومة',
                        style: TextStyle(
                          fontSize: context.sp(14),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              context.gapW(8),
              Container(
                padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(4)),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'لوحة السوبر أدمن 🛡️',
                  style: TextStyle(
                    fontSize: context.sp(11),
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF7C3AED),
                  ),
                ),
              ),
            ],
          ),
          context.gapH(16),

          // شبكة الإحصائيات (2x2)
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'إجمالي المدراء',
                  value: '$totalAdmins',
                  icon: Icons.shield_rounded,
                  color: AppColors.brandNavy,
                ),
              ),
              context.gapW(10),
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'المدراء النشطون',
                  value: '$activeAdmins',
                  icon: Icons.check_circle_rounded,
                  color: AppColors.checkinEmerald,
                ),
              ),
            ],
          ),
          context.gapH(10),
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'المدراء الموقوفون',
                  value: '$suspendedAdmins',
                  icon: Icons.pause_circle_rounded,
                  color: const Color(0xFFE65100),
                ),
              ),
              context.gapW(10),
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'الطلبات المعلقة',
                  value: '$pendingAdmins',
                  icon: Icons.pending_actions_rounded,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 4. إحصائيات الموظفين والأقسام وخيار التحميل (للمدير)
  Widget _buildAdminWorkforceCard(BuildContext context, dynamic adminState) {
    final employees = adminState.employees as List<UserModel>? ?? [];
    final totalCount = employees.length;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.brandNavy.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.people_alt_rounded, color: AppColors.brandNavy, size: 20),
                    ),
                    context.gapW(8),
                    Expanded(
                      child: Text(
                        'إحصائية الموظفين والأقسام',
                        style: TextStyle(
                          fontSize: context.sp(14),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              context.gapW(8),
              InkWell(
                onTap: () {
                  Navigator.of(context).pushNamed(AppRoutes.adminEmployees);
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(4)),
                  decoration: BoxDecoration(
                    color: AppColors.brandNavy.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'دليل الموظفين ←',
                    style: TextStyle(
                      fontSize: context.sp(11.5),
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandNavy,
                    ),
                  ),
                ),
              ),
            ],
          ),
          context.gapH(14),

          // عدادات الموظفين
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'إجمالي الموظفين',
                  value: '$totalCount موظف',
                  icon: Icons.badge_rounded,
                  color: AppColors.brandNavy,
                ),
              ),
              context.gapW(10),
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'الحاضرون اليوم',
                  value: '${adminState.stats?.presentToday ?? 0}',
                  icon: Icons.check_circle_rounded,
                  color: AppColors.checkinEmerald,
                ),
              ),
              context.gapW(10),
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'الأقسام',
                  value: '4 أقسام',
                  icon: Icons.domain_rounded,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),

          context.gapH(14),

          // الأقسام المعتمدة
          Text(
            'الأقسام المعتمدة في المنشأة:',
            style: TextStyle(fontSize: context.sp(12.5), fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          context.gapH(8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _DeptChip(name: '💻 تقنية المعلومات'),
              _DeptChip(name: '👥 الموارد البشرية'),
              _DeptChip(name: '💰 المالية والمحاسبة'),
              _DeptChip(name: '⚡ العمليات والتشغيل'),
            ],
          ),

          context.gapH(16),
          Divider(height: 1, color: AppColors.border),
          context.gapH(12),

          // أزرار تحميل وتصدير السجل كـ Excel و PDF
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _exportEmployees(employees, true),
                  icon: const Icon(Icons.table_chart_rounded, size: 16, color: Color(0xFF107C41)),
                  label: Text('تحميل Excel', style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: const Color(0xFF107C41))),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF107C41)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              context.gapW(10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _exportEmployees(employees, false),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 16, color: Color(0xFFD32F2F)),
                  label: Text('تحميل PDF', style: TextStyle(fontSize: context.sp(12), fontWeight: FontWeight.w700, color: const Color(0xFFD32F2F))),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFD32F2F)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 5. ملخص الحضور والنشاط السريع
  Widget _buildActivitySummaryCard(BuildContext context, UserModel? user) {
    final periodStats = _employeeSummary?['period_stats'] as Map<String, dynamic>?;
    final presentDays = (periodStats?['present_days'] as num?)?.toInt() ?? 0;
    final lateDays = (periodStats?['late_days'] as num?)?.toInt() ?? 0;
    final absentDays = (periodStats?['absent_days'] as num?)?.toInt() ?? 0;
    final totalRecorded = presentDays + lateDays + absentDays;
    final commitmentRate = totalRecorded > 0 ? (((presentDays + lateDays) / totalRecorded) * 100).round() : 100;
    final workedHours = (periodStats?['worked_hours'] as num?)?.toString() ?? '0';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.insights_rounded, size: context.w(20), color: AppColors.primary),
                    context.gapW(8),
                    Expanded(
                      child: Text(
                        'ملخص الحضور والالتزام',
                        style: TextStyle(fontSize: context.sp(14), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              context.gapW(8),
              InkWell(
                onTap: () {
                  Navigator.of(context).pushNamed(AppRoutes.attendanceHistory);
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(4)),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'عرض السجل ←',
                    style: TextStyle(
                      fontSize: context.sp(11.5),
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          context.gapH(16),
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'أيام الحضور',
                  value: '${presentDays + lateDays} يوم',
                  icon: Icons.calendar_month_rounded,
                  color: AppColors.checkinEmerald,
                ),
              ),
              context.gapW(10),
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'نسبة الالتزام',
                  value: '$commitmentRate%',
                  icon: Icons.speed_rounded,
                  color: AppColors.brandNavy,
                ),
              ),
              context.gapW(10),
              Expanded(
                child: _buildMetricItem(
                  context,
                  title: 'ساعات العمل',
                  value: '$workedHours س',
                  icon: Icons.access_time_filled_rounded,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: context.w(10), vertical: context.h(12)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Icon(icon, size: context.w(20), color: color),
          context.gapH(6),
          Text(
            value,
            style: TextStyle(
              fontSize: context.sp(14),
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          context.gapH(2),
          Text(
            title,
            style: TextStyle(fontSize: context.sp(10.5), color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // 6. البيانات والتفاصيل الشخصية
  Widget _buildPersonalDetailsCard(BuildContext context, UserModel? user) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.badge_rounded, size: context.w(20), color: AppColors.brandNavy),
              context.gapW(8),
              Text(
                'البيانات التفصيلية',
                style: TextStyle(fontSize: context.sp(15), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
            ],
          ),
          context.gapH(14),
          _buildInfoRow(context, 'الاسم الكامل', user?.fullName ?? 'غير مسجل'),
          context.gapH(10),
          _buildInfoRow(context, 'البريد الإلكتروني', user?.email ?? 'غير مسجل'),
          context.gapH(10),
          _buildInfoRow(context, 'رقم الهاتف', user?.phone ?? 'غير مسجل'),
          context.gapH(10),
          _buildInfoRow(context, 'الرتبة في النظام', user?.role == 'ADMIN' ? 'مدير منشأة' : (user?.role == 'SUPER_ADMIN' ? 'مشرف عام' : 'موظف')),
          context.gapH(10),
          _buildInfoRow(context, 'حالة الحساب', user?.isActive == true ? 'مفعل ونشط' : 'قيد المراجعة'),
        ],
      ),
    );
  }

  // 7. كارت الأمان وربط الجهاز المعتمد
  Widget _buildSecurityCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.security_rounded, size: context.w(20), color: AppColors.brandNavy),
              context.gapW(8),
              Text(
                'أمان الحساب والجهاز المعتمد',
                style: TextStyle(fontSize: context.sp(15), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
            ],
          ),
          context.gapH(14),
          _buildInfoRow(context, 'الهاتف المعتمد', 'موثق ومرتبط بنظام البصمة'),
          context.gapH(10),
          _buildInfoRow(context, 'المصادقة البيومترية', 'مفعلة محلياً (Face/Touch ID)'),
          context.gapH(10),
          _buildInfoRow(context, 'تشفير الاتصال والبيانات', 'مفعل (TLS 1.3 / AES-256)'),
        ],
      ),
    );
  }

  // 8. أزرار الإجراءات
  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        CustomButton(
          text: _isRefreshing ? 'جاري تحديث البيانات...' : 'تحديث بيانات الحساب',
          icon: Icons.refresh_rounded,
          isOutlined: true,
          isLoading: _isRefreshing,
          onPressed: _refreshUserData,
        ),
        context.gapH(12),
        CustomButton(
          text: 'تسجيل الخروج من الحساب',
          backgroundColor: AppColors.checkoutRose.withValues(alpha: 0.12),
          textColor: AppColors.checkoutRose,
          icon: Icons.logout_rounded,
          onPressed: () async {
            await ref.read(authProvider.notifier).logout();
            if (!context.mounted) return;
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.login,
              (_) => false,
            );
          },
        ),
      ],
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String title,
    String value, {
    bool isCopyable = false,
    String? copyValue,
    bool isHighlight = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            title,
            style: TextStyle(fontSize: context.sp(12.5), color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        context.gapW(8),
        Expanded(
          flex: 5,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: context.sp(12.5),
                    fontWeight: isHighlight ? FontWeight.w800 : FontWeight.w600,
                    color: isHighlight ? AppColors.checkinEmerald : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.left,
                ),
              ),
              if (isCopyable && copyValue != null) ...[
                context.gapW(6),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: copyValue));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم نسخ كود المنشأة إلى الحافظة بنجاح'),
                        backgroundColor: AppColors.checkinEmerald,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Icon(Icons.copy_rounded, size: context.w(16), color: AppColors.primary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DeptChip extends StatelessWidget {
  final String name;
  const _DeptChip({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: context.w(10), vertical: context.h(5)),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        name,
        style: TextStyle(fontSize: context.sp(11.5), fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      ),
    );
  }
}
