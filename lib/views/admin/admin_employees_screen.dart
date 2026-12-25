import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/pdf_export_service.dart';
import '../../core/size.dart';
import '../../models/user_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/status_badge.dart';

class AdminEmployeesScreen extends ConsumerStatefulWidget {
  const AdminEmployeesScreen({super.key});

  @override
  ConsumerState<AdminEmployeesScreen> createState() => _AdminEmployeesScreenState();
}

class _AdminEmployeesScreenState extends ConsumerState<AdminEmployeesScreen> {
  String _searchQuery = '';
  String _selectedDepartment = 'الكل';

  final List<String> _departments = [
    'الكل',
    'تقنية المعلومات',
    'الموارد البشرية',
    'المالية والمحاسبة',
    'العمليات والتشغيل',
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchEmployees();
    });
  }

  // نافذة تصدير وتحميل سجل الموظفين كـ Excel أو PDF
  void _showExportDialog(List<UserModel> employees) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: EdgeInsets.all(context.w(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.download_rounded, color: AppColors.primary),
                ),
                context.gapW(12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تحميل وتصدير سجل الموظفين',
                      style: TextStyle(
                        fontSize: context.sp(16),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'إجمالي السجلات: ${employees.length} موظف',
                      style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted),
                    ),
                  ],
                ),
              ],
            ),
            context.gapH(20),

            // خيار إكسل (Excel / CSV)
            _buildExportOption(
              context,
              title: 'تحميل كـ ملف Excel (CSV / XLSX)',
              subtitle: 'جدول بيانات مفصل بالأسماء، الأرقام الوظيفية، والأقسام',
              icon: Icons.table_chart_rounded,
              color: const Color(0xFF107C41),
              onTap: () {
                Navigator.of(ctx).pop();
                _exportAsExcel(employees);
              },
            ),

            context.gapH(12),

            // خيار PDF
            _buildExportOption(
              context,
              title: 'تحميل كـ تقرير PDF رسمي',
              subtitle: 'تقرير مطبوع جاهز للأرشفة والموارد البشرية',
              icon: Icons.picture_as_pdf_rounded,
              color: const Color(0xFFD32F2F),
              onTap: () {
                Navigator.of(ctx).pop();
                _exportAsPdf(employees);
              },
            ),

            context.gapH(16),
          ],
        ),
      ),
    );
  }

  void _exportAsExcel(List<UserModel> employees) {
    final buffer = StringBuffer();
    buffer.writeln('الرقم,الاسم الكامل,البريد الإلكتروني,رقم الهاتف,الرقم الوظيفي,المنشأة,حالة الحساب');

    for (int i = 0; i < employees.length; i++) {
      final e = employees[i];
      buffer.writeln('${i + 1},"${e.fullName}","${e.email}","${e.phone ?? ""}","${e.employeeCode ?? "EMP-${e.id.substring(0, 4)}"}","${e.organizationName ?? ""}","${e.accountStatus}"');
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم إنشاء جدول Excel (CSV) ونسخه للحافظة جاهزاً للفتح بـ Excel أو Google Sheets ✅'),
        backgroundColor: Color(0xFF107C41),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 4),
      ),
    );
  }

  void _exportAsPdf(List<UserModel> employees) {
    ref.read(pdfExportServiceProvider).downloadAttendancePdf(context);
  }

  Widget _buildExportOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(context.w(14)),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: context.w(22)),
            ),
            context.gapW(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: context.sp(14),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  context.gapH(2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: context.sp(11.5), color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: context.w(14), color: color),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminState = ref.watch(adminProvider);
    final allEmployees = adminState.employees;

    final dynamicDepartments = <String>{'الكل'};
    for (final emp in allEmployees) {
      if (emp.departmentName != null && emp.departmentName!.trim().isNotEmpty) {
        dynamicDepartments.add(emp.departmentName!.trim());
      }
    }
    final deptOptions = dynamicDepartments.length > 1 ? dynamicDepartments.toList() : _departments;

    final filtered = allEmployees.where((emp) {
      final q = _searchQuery.toLowerCase();
      final matchQuery = emp.fullName.toLowerCase().contains(q) ||
          emp.email.toLowerCase().contains(q) ||
          (emp.employeeCode?.toLowerCase().contains(q) ?? false) ||
          (emp.phone != null && emp.phone!.contains(q));

      final matchDept = _selectedDepartment == 'الكل' ||
          (emp.departmentName != null && emp.departmentName == _selectedDepartment);

      return matchQuery && matchDept;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('دليل موظفي المنشأة', style: TextStyle(fontSize: context.sp(18), fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, color: AppColors.primary),
            tooltip: 'تحميل سجل الموظفين',
            onPressed: () => _showExportDialog(allEmployees),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(adminProvider.notifier).fetchEmployees(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // بطاقة شريط البحث والإحصائيات
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(10)),
              child: Column(
                children: [
                  // شريط البحث
                  TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'ابحث بالاسم، البريد، أو رقم الهاتف...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                      fillColor: AppColors.surface,
                      contentPadding: EdgeInsets.symmetric(horizontal: context.w(14), vertical: context.h(12)),
                    ),
                  ),

                  context.gapH(10),

                  // شريط الأقسام السريع
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: deptOptions.length,
                      separatorBuilder: (_, _) => context.gapW(8),
                      itemBuilder: (context, index) {
                        final dept = deptOptions[index];
                        final isSelected = _selectedDepartment == dept;
                        return ChoiceChip(
                          label: Text(dept),
                          selected: isSelected,
                          selectedColor: AppColors.brandNavy,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: context.sp(11.5),
                          ),
                          onSelected: (_) => setState(() => _selectedDepartment = dept),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // قائمة الموظفين
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: context.w(64),
                            color: AppColors.textMuted.withValues(alpha: 0.5),
                          ),
                          context.gapH(12),
                          Text(
                            allEmployees.isEmpty
                                ? 'لا يوجد موظفون مسجلون في هذه المنشأة بعد'
                                : 'لا توجد نتائج مطابقة لبحثك',
                            style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(14)),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(8)),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => context.gapH(10),
                      itemBuilder: (context, index) {
                        final emp = filtered[index];
                        return InkWell(
                          onTap: () {
                            Navigator.of(context).pushNamed(
                              AppRoutes.employeeDetail,
                              arguments: emp,
                            );
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: EdgeInsets.all(context.w(14)),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: context.w(22).clamp(18.0, 26.0),
                                  backgroundColor: AppColors.brandNavy.withValues(alpha: 0.1),
                                  child: Text(
                                    emp.fullName.isNotEmpty ? emp.fullName.characters.first : 'E',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.brandNavy,
                                      fontSize: context.sp(14),
                                    ),
                                  ),
                                ),
                                context.gapW(12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        emp.fullName,
                                        style: TextStyle(
                                          fontSize: context.sp(14.5),
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      context.gapH(2),
                                      Text(
                                        '${emp.email} • ${emp.phone ?? ""}',
                                        style: TextStyle(fontSize: context.sp(11.5), color: AppColors.textMuted),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                context.gapW(4),
                                IconButton(
                                  icon: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD32F2F), size: 20),
                                  tooltip: 'تحميل كشف دوام ${emp.fullName} (PDF)',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    ref.read(pdfExportServiceProvider).downloadAttendancePdf(
                                      context,
                                      employeeId: emp.id,
                                      employeeName: emp.fullName,
                                    );
                                  },
                                ),
                                StatusBadge(status: emp.accountStatus),
                                context.gapW(4),
                                const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
