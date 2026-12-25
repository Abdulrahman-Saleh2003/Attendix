import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/pdf_export_service.dart';
import '../../core/size.dart';
import '../../models/user_model.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/status_badge.dart';

class EmployeeDetailScreen extends ConsumerStatefulWidget {
  final UserModel? employee;

  const EmployeeDetailScreen({super.key, this.employee});

  @override
  ConsumerState<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends ConsumerState<EmployeeDetailScreen> {
  late String _currentStatus;
  bool _isUpdatingStatus = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.employee?.accountStatus ?? 'ACTIVE';
  }

  Future<void> _toggleEmployeeStatus() async {
    final emp = widget.employee;
    if (emp == null || _isUpdatingStatus) return;

    final nextStatus = (_currentStatus == 'ACTIVE') ? 'SUSPENDED' : 'ACTIVE';
    final previousStatus = _currentStatus;

    setState(() {
      _isUpdatingStatus = true;
      _currentStatus = nextStatus;
    });

    final ok = await ref.read(adminProvider.notifier).updateEmployeeStatus(
          employeeId: emp.id,
          accountStatus: nextStatus,
        );

    if (!mounted) return;

    if (!ok) {
      setState(() {
        _isUpdatingStatus = false;
        _currentStatus = previousStatus;
      });
      final adminState = ref.read(adminProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(adminState.errorMessage ?? 'تعذر تحديث حالة الموظف على السيرفر'),
          backgroundColor: AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isUpdatingStatus = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_currentStatus == 'ACTIVE'
            ? 'تم تفعيل حساب الموظف بنجاح على السيرفر ✅'
            : 'تم تعليق حساب الموظف مؤقتاً على السيرفر ⚠️'),
        backgroundColor: _currentStatus == 'ACTIVE' ? AppColors.checkinEmerald : AppColors.checkoutRose,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _resetDeviceBinding() async {
    final emp = widget.employee;
    if (emp == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('إعادة تعيين بصمة الجهاز', style: TextStyle(fontSize: context.sp(16))),
        content: Text(
          'هل أنت متأكد من فك ارتباط هاتف الموظف (${emp.fullName})؟ سيطلب منه توثيق واعتماد جهازه الجديد عند تسجيل الدخول القادم.',
          style: TextStyle(fontSize: context.sp(13), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.checkoutRose),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('تأكيد إعادة التعيين', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final success = await ref.read(adminProvider.notifier).resetEmployeeDevice(employeeId: emp.id);

    if (!mounted) return;

    final adminState = ref.read(adminProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(adminState.successMessage ?? 'تمت إعادة تعيين وتصفير ارتباط جهاز الموظف بنجاح ✅'),
        backgroundColor: success ? AppColors.checkinEmerald : AppColors.checkoutRose,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _downloadAttendancePdf() {
    final emp = widget.employee;
    if (emp == null) return;
    ref.read(pdfExportServiceProvider).downloadAttendancePdf(
      context,
      employeeId: emp.id,
      employeeName: emp.fullName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final emp = widget.employee;
    final fullName = emp?.fullName.isNotEmpty == true ? emp!.fullName : 'اسم الموظف';
    final email = emp?.email.isNotEmpty == true ? emp!.email : 'employee@company.com';
    final phone = emp?.phone?.isNotEmpty == true ? emp!.phone! : '05xxxxxxxx';
    final empCode = emp?.employeeCode ?? 'EMP-${emp?.id.substring(0, 4) ?? "1024"}';
    final jobTitle = emp?.jobTitle ?? 'مهندس برمجيات';
    final orgName = emp?.organizationName ?? 'المنشأة الرئيسية';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'ملف الموظف التفصيلي',
          style: TextStyle(fontSize: context.sp(17), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD32F2F)),
            tooltip: 'تحميل كشف الدوام البيومتري المعتمد (PDF)',
            onPressed: _downloadAttendancePdf,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(16)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. كارت الهيدر
                  _buildHeaderCard(context, fullName, email, phone, jobTitle),

                  context.gapH(16),

                  // 2. إحصائيات حضور الموظف
                  _buildAttendanceStats(context),

                  context.gapH(16),

                  // 3. البيانات الوظيفية والهيكل
                  _buildJobDetailsCard(context, empCode, jobTitle, orgName),

                  context.gapH(16),

                  // 4. أمان الجهاز والبصمة
                  _buildDeviceCard(context),

                  context.gapH(24),

                  // 5. إجراءات المدير على حساب الموظف
                  _buildAdminActions(context),

                  context.gapH(16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, String name, String email, String phone, String jobTitle) {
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
          CircleAvatar(
            radius: context.w(36).clamp(30.0, 44.0),
            backgroundColor: AppColors.brandNavy.withValues(alpha: 0.1),
            child: Text(
              name.isNotEmpty ? name.characters.first : 'E',
              style: TextStyle(
                fontSize: context.sp(26),
                fontWeight: FontWeight.w900,
                color: AppColors.brandNavy,
              ),
            ),
          ),
          context.gapH(12),
          Text(
            name,
            style: TextStyle(
              fontSize: context.sp(18),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          context.gapH(4),
          Text(
            jobTitle,
            style: TextStyle(fontSize: context.sp(13), color: AppColors.primary, fontWeight: FontWeight.w600),
          ),
          context.gapH(6),
          Text(
            '$email • $phone',
            style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted),
          ),
          context.gapH(14),
          StatusBadge(status: _currentStatus),
        ],
      ),
    );
  }

  Widget _buildAttendanceStats(BuildContext context) {
    final summary = widget.employee?.attendanceSummary;
    final commitment = summary?['commitment_rate']?.toString() ?? '100';
    final presentDays = summary?['present_days']?.toString() ?? '0';
    final lateDays = summary?['late_days']?.toString() ?? '0';

    return Container(
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'سجل الحضور والالتزام (هذا الشهر)',
            style: TextStyle(
              fontSize: context.sp(14.5),
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          context.gapH(14),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'نسبة الحضور',
                  value: '$commitment%',
                  color: AppColors.checkinEmerald,
                  icon: Icons.check_circle_rounded,
                ),
              ),
              context.gapW(10),
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'أيام الحضور',
                  value: '$presentDays يوم',
                  color: AppColors.brandNavy,
                  icon: Icons.calendar_today_rounded,
                ),
              ),
              context.gapW(10),
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'التأخيرات',
                  value: '$lateDays مرة',
                  color: AppColors.amberWarning,
                  icon: Icons.alarm_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(BuildContext context, {
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(10)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Icon(icon, size: context.w(18), color: color),
          context.gapH(4),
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

  Widget _buildJobDetailsCard(BuildContext context, String code, String job, String org) {
    final emp = widget.employee;
    final dept = (emp?.departmentName != null && emp!.departmentName!.isNotEmpty)
        ? emp.departmentName!
        : 'عام / غير محدد';
    final worksite = (emp?.worksiteName != null && emp!.worksiteName!.isNotEmpty)
        ? emp.worksiteName!
        : 'المقر الرئيسي المعتمد';

    return Container(
      padding: EdgeInsets.all(context.w(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'البيانات الوظيفية',
            style: TextStyle(fontSize: context.sp(14.5), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          context.gapH(12),
          _buildRow('الرقم الوظيفي الرسمي', code, isHighlight: true),
          context.gapH(10),
          _buildRow('المنشأة التابع لها', org),
          context.gapH(10),
          _buildRow('القسم / الإدارة', dept),
          context.gapH(10),
          _buildRow('موقع العمل المعتمد', worksite),
          context.gapH(10),
          _buildRow('الدوام المعتمد', 'الدوام الرسمي الموحد للمنشأة'),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(BuildContext context) {
    final devices = widget.employee?.devices ?? [];
    final activeDev = devices.where((d) => d.isApproved).firstOrNull;
    final latestDev = activeDev ?? devices.firstOrNull;

    final statusText = latestDev != null ? latestDev.statusDisplay : 'لم يتم ربط جهاز بعد';
    final modelText = latestDev != null
        ? '${latestDev.manufacturer} ${latestDev.model} (${latestDev.osVersion})'.trim()
        : 'غير مسجل';
    final idText = latestDev != null && latestDev.installationId.isNotEmpty
        ? (latestDev.installationId.length > 16
            ? '${latestDev.installationId.substring(0, 16)}...'
            : latestDev.installationId)
        : '—';

    return Container(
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
              Icon(Icons.phonelink_lock_rounded, size: context.w(20), color: AppColors.primary),
              context.gapW(8),
              Text(
                'توثيق وأمان الجهاز المعتمد',
                style: TextStyle(fontSize: context.sp(14.5), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
            ],
          ),
          context.gapH(12),
          _buildRow('حالة الهاتف المعتمد', statusText),
          context.gapH(10),
          _buildRow('طراز الهاتف المسجل', modelText),
          context.gapH(10),
          _buildRow('معرف الجهاز المعتمد', idText, isCopyable: latestDev != null),
        ],
      ),
    );
  }

  Widget _buildAdminActions(BuildContext context) {
    final isActive = _currentStatus == 'ACTIVE';

    return Column(
      children: [
        CustomButton(
          text: 'تحميل كشف الدوام البيومتري المعتمد (PDF)',
          icon: Icons.picture_as_pdf_rounded,
          backgroundColor: AppColors.brandNavy,
          onPressed: _downloadAttendancePdf,
        ),
        context.gapH(12),
        CustomButton(
          text: isActive ? 'تعليق حساب الموظف مؤقتاً' : 'تفعيل وتنشيط حساب الموظف',
          icon: isActive ? Icons.block_rounded : Icons.check_circle_outline_rounded,
          backgroundColor: isActive ? AppColors.checkoutRose : AppColors.checkinEmerald,
          isLoading: _isUpdatingStatus,
          onPressed: _toggleEmployeeStatus,
        ),
        context.gapH(12),
        CustomButton(
          text: 'إعادة تعيين وفك ارتباط هاتف الموظف',
          icon: Icons.restart_alt_rounded,
          isOutlined: true,
          onPressed: _resetDeviceBinding,
        ),
      ],
    );
  }

  Widget _buildRow(String title, String value, {bool isHighlight = false, bool isCopyable = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(fontSize: context.sp(12.5), color: AppColors.textMuted)),
        context.gapW(10),
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: context.sp(13),
                    fontWeight: isHighlight ? FontWeight.w800 : FontWeight.w600,
                    color: isHighlight ? AppColors.primary : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isCopyable) ...[
                context.gapW(6),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: value));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم النسخ إلى الحافظة'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                  child: const Icon(Icons.copy_rounded, size: 16, color: AppColors.primary),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
