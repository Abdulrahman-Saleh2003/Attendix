import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/super_admin/super_admin_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../models/user_model.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/status_badge.dart';

class SuperAdminAdminsScreen extends ConsumerStatefulWidget {
  const SuperAdminAdminsScreen({super.key});

  @override
  ConsumerState<SuperAdminAdminsScreen> createState() => _SuperAdminAdminsScreenState();
}

class _SuperAdminAdminsScreenState extends ConsumerState<SuperAdminAdminsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedStatusFilter = 'ALL'; // ALL, ACTIVE, SUSPENDED, PENDING

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(superAdminProvider.notifier).fetchAdmins();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddAdminDialog() {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final orgNameController = TextEditingController();
    final orgCodeController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ResponsiveWrapper(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + ctx.h(20),
            left: ctx.w(20),
            right: ctx.w(20),
            top: ctx.h(20),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: ctx.w(40),
                    height: ctx.h(4),
                    decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                ctx.gapH(16),
                Text('إضافة مدير منشأة جديد', style: TextStyle(fontSize: ctx.sp(18), fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                ctx.gapH(6),
                Text('بصفتك سوبر أدمن، يمكنك إنشاء مدير وتعيين منشأته وكودها', style: TextStyle(fontSize: ctx.sp(12), color: AppColors.textMuted)),
                ctx.gapH(20),
                CustomTextField(controller: nameController, label: 'اسم المدير', hint: 'سعد العتيبي'),
                ctx.gapH(12),
                CustomTextField(controller: emailController, label: 'البريد الإلكتروني', hint: 'admin@company.com', keyboardType: TextInputType.emailAddress),
                ctx.gapH(12),
                CustomTextField(controller: passwordController, label: 'كلمة المرور', hint: '••••••••', obscureText: true),
                ctx.gapH(12),
                CustomTextField(controller: phoneController, label: 'رقم الهاتف', hint: '05XXXXXXXX', keyboardType: TextInputType.phone),
                ctx.gapH(12),
                CustomTextField(controller: orgNameController, label: 'اسم المنشأة / الشركة', hint: 'شركة الأفق للتقنية'),
                ctx.gapH(12),
                CustomTextField(controller: orgCodeController, label: 'كود المنشأة (اتركه فارغاً للتوليد التلقائي)', hint: 'مثال: ORG-101'),
                ctx.gapH(24),
                CustomButton(
                  text: 'إنشاء المدير والمنشأة',
                  onPressed: () async {
                    if (emailController.text.trim().isEmpty || passwordController.text.isEmpty || nameController.text.isEmpty) return;
                    Navigator.of(ctx).pop();
                    final ok = await ref.read(superAdminProvider.notifier).createAdmin(
                      email: emailController.text,
                      password: passwordController.text,
                      fullName: nameController.text,
                      phone: phoneController.text,
                      organizationName: orgNameController.text,
                      organizationCode: orgCodeController.text,
                    );
                    if (ok && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم إنشاء المدير وتفعيل المنشأة بنجاح ✅'), backgroundColor: AppColors.checkinEmerald),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // معاينة تفاصيل المدير الشاملة
  void _showAdminDetailsModal(UserModel admin) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ResponsiveWrapper(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: ctx.w(20), vertical: ctx.h(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: ctx.w(40),
                  height: ctx.h(4),
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              ctx.gapH(16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'الملف التعريفي للمدير',
                      style: TextStyle(fontSize: ctx.sp(17), fontWeight: FontWeight.w800, color: AppColors.brandNavy),
                    ),
                  ),
                  StatusBadge(status: admin.accountStatus),
                ],
              ),
              ctx.gapH(18),
              _buildDetailItem(Icons.person_outline_rounded, 'الاسم الكامل', admin.fullName),
              _buildDetailItem(Icons.email_outlined, 'البريد الإلكتروني', admin.email),
              _buildDetailItem(Icons.phone_outlined, 'رقم الهاتف', admin.phone?.isNotEmpty == true ? admin.phone! : 'غير محدد'),
              _buildDetailItem(Icons.apartment_rounded, 'اسم المنشأة', admin.organizationName ?? 'غير محدد'),
              _buildDetailItem(Icons.tag_rounded, 'كود المنشأة', admin.organizationCode ?? 'غير محدد'),
              _buildDetailItem(Icons.shield_outlined, 'نوع الحساب', admin.role == 'ADMIN' ? 'مدير منشأة رئيسي' : 'نائب مدير'),
              if (admin.createdAt != null)
                _buildDetailItem(Icons.calendar_today_outlined, 'تاريخ التسجيل', admin.createdAt!),
              ctx.gapH(20),
              CustomButton(
                text: 'إغلاق',
                isOutlined: true,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.h(5)),
      child: Row(
        children: [
          Icon(icon, size: context.w(18), color: AppColors.textMuted),
          context.gapW(8),
          Text('$label: ', style: TextStyle(fontSize: context.sp(12.5), color: AppColors.textMuted)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: context.sp(13), fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // تبديل حالة المدير (تفعيل / إيقاف)
  Future<void> _handleToggleStatus(UserModel admin) async {
    final willActivate = !admin.isActive;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(willActivate ? 'تأكيد تفعيل الحساب' : 'تأكيد إيقاف حساب المدير'),
        content: Text(
          willActivate
              ? 'هل ترغب في إعادة تفعيل حساب المدير (${admin.fullName}) ومنحه حق الدخول للمنظومة؟'
              : 'هل ترغب في تعليق/إيقاف حساب المدير (${admin.fullName})؟ لن يتمكن من تسجيل الدخول لحين إعادة التفعيل.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: willActivate ? AppColors.checkinEmerald : AppColors.checkoutRose,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(willActivate ? 'تفعيل الآن' : 'إيقاف الحساب', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final success = await ref.read(superAdminProvider.notifier).toggleAdminStatus(
          adminId: admin.id,
          activate: willActivate,
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(willActivate ? 'تم تفعيل حساب المدير بنجاح ✅' : 'تم إيقاف حساب المدير ⏸️'),
          backgroundColor: willActivate ? AppColors.checkinEmerald : AppColors.brandNavy,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // حذف المدير
  Future<void> _handleDeleteAdmin(UserModel admin) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: AppColors.checkoutRose, size: 40),
        title: const Text('حذف حساب المدير والمنشأة نهائياً'),
        content: Text(
          'تحذير: سيتم حذف المدير (${admin.fullName}) وكافة بيانات المنشأة المرتبطة به نهائياً. هل أنت متأكد؟',
          style: TextStyle(fontSize: context.sp(13)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.checkoutRose),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('تأكيد الحذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final success = await ref.read(superAdminProvider.notifier).deleteAdmin(adminId: admin.id);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حذف حساب المدير والمنشأة بنجاح.'),
          backgroundColor: AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final saState = ref.watch(superAdminProvider);

    final filteredAdmins = saState.admins.where((admin) {
      final matchesSearch = _searchQuery.isEmpty ||
          admin.fullName.contains(_searchQuery) ||
          admin.email.contains(_searchQuery) ||
          (admin.organizationName?.contains(_searchQuery) ?? false);

      if (!matchesSearch) return false;

      if (_selectedStatusFilter == 'ACTIVE') return admin.isActive;
      if (_selectedStatusFilter == 'SUSPENDED') return admin.isSuspended;
      if (_selectedStatusFilter == 'PENDING') return admin.isPending;

      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('إدارة المدراء والمنشآت', style: TextStyle(fontSize: context.sp(17), fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'تحديث',
            onPressed: () => ref.read(superAdminProvider.notifier).fetchAdmins(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // حقل البحث السريع
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(8)),
              child: CustomTextField(
                controller: _searchController,
                hint: 'بحث بالاسم، البريد أو المنشأة...',
                prefixIcon: Icons.search_rounded,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
              ),
            ),

            // فلاتر الحالة
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(4)),
              child: Row(
                children: [
                  _buildFilterChip('ALL', 'الكل (${saState.admins.length})'),
                  context.gapW(8),
                  _buildFilterChip('ACTIVE', 'النشطون'),
                  context.gapW(8),
                  _buildFilterChip('SUSPENDED', 'الموقوفون'),
                  context.gapW(8),
                  _buildFilterChip('PENDING', 'المعلقون'),
                ],
              ),
            ),

            context.gapH(6),

            // قائمة المدراء
            Expanded(
              child: (saState.isLoading && filteredAdmins.isEmpty)
                  ? const Center(child: CircularProgressIndicator())
                  : filteredAdmins.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.admin_panel_settings_outlined,
                                size: context.w(64),
                                color: AppColors.textMuted.withValues(alpha: 0.5),
                              ),
                              context.gapH(14),
                              Text('لا توجد نتائج مطابقة', style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(14))),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () async {
                            await ref.read(superAdminProvider.notifier).fetchAdmins();
                          },
                          child: ListView.separated(
                            padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(10)),
                            itemCount: filteredAdmins.length,
                            separatorBuilder: (_, _) => context.gapH(12),
                            itemBuilder: (context, index) {
                              final admin = filteredAdmins[index];
                              return _buildAdminCard(admin);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddAdminDialog,
        backgroundColor: AppColors.brandNavy,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: Text(
          'إضافة مدير',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: context.sp(13.5)),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedStatusFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.brandNavy,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        fontSize: context.sp(12),
      ),
      onSelected: (_) => setState(() => _selectedStatusFilter = value),
    );
  }

  // بطاقة المدير المحدثة الخالية من أي Overflow
  Widget _buildAdminCard(UserModel admin) {
    final isActive = admin.isActive;

    return Container(
      padding: EdgeInsets.all(context.w(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: !isActive ? AppColors.checkoutRose.withValues(alpha: 0.4) : AppColors.border,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // رأس الكارت: الأيقونة + الاسم والبريد (محمية بـ Expanded) + شارة الحالة
          Row(
            children: [
              CircleAvatar(
                radius: context.w(20).clamp(16.0, 22.0),
                backgroundColor: AppColors.brandNavy.withValues(alpha: 0.08),
                child: Icon(Icons.shield_outlined, color: AppColors.brandNavy, size: context.w(18)),
              ),
              context.gapW(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      admin.fullName,
                      style: TextStyle(
                        fontSize: context.sp(14.5),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      admin.email,
                      style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              context.gapW(8),
              StatusBadge(status: admin.accountStatus),
            ],
          ),

          const Divider(height: 18, color: AppColors.border),

          // تفاصيل المنشأة وكودها (محمية بـ Expanded)
          Row(
            children: [
              Icon(Icons.apartment_rounded, size: 16, color: AppColors.secondary),
              context.gapW(6),
              Expanded(
                child: Text(
                  admin.organizationName ?? 'منشأة عامة',
                  style: TextStyle(
                    fontSize: context.sp(12.5),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              context.gapW(8),
              Container(
                padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(2)),
                decoration: BoxDecoration(
                  color: AppColors.skyInteractive.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'كود: ${admin.organizationCode ?? "-"}',
                  style: TextStyle(
                    fontSize: context.sp(11),
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),

          context.gapH(12),

          // صف أزرار العمليات والتحكم: تفعيل/إيقاف + تفاصيل + حذف
          Row(
            children: [
              // زر تفعيل / إيقاف الحساب
              Expanded(
                flex: 3,
                child: ElevatedButton.icon(
                  icon: Icon(
                    isActive ? Icons.pause_circle_outline_rounded : Icons.check_circle_outline_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isActive ? 'إيقاف الحساب' : 'تفعيل الحساب',
                      style: TextStyle(
                        fontSize: context.sp(11.5),
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isActive ? const Color(0xFFE65100) : AppColors.checkinEmerald,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: EdgeInsets.symmetric(vertical: context.h(8), horizontal: 4),
                  ),
                  onPressed: () => _handleToggleStatus(admin),
                ),
              ),
              context.gapW(6),

              // زر التفاصيل
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brandNavy,
                    side: const BorderSide(color: AppColors.brandNavy),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: EdgeInsets.symmetric(vertical: context.h(8), horizontal: 4),
                  ),
                  onPressed: () => _showAdminDetailsModal(admin),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'التفاصيل',
                      style: TextStyle(fontSize: context.sp(11.5), fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
              context.gapW(6),

              // زر الحذف السريع
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.checkoutRose),
                tooltip: 'حذف المدير والمنشأة',
                onPressed: () => _handleDeleteAdmin(admin),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
