import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/super_admin/super_admin_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../models/user_model.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/status_badge.dart';

class SuperAdminRequestsScreen extends ConsumerStatefulWidget {
  const SuperAdminRequestsScreen({super.key});

  @override
  ConsumerState<SuperAdminRequestsScreen> createState() => _SuperAdminRequestsScreenState();
}

class _SuperAdminRequestsScreenState extends ConsumerState<SuperAdminRequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    Future.microtask(() {
      ref.read(superAdminProvider.notifier).fetchPendingAdmins();
      ref.read(superAdminProvider.notifier).fetchAdmins();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // معاينة تفاصيل الطلب الكاملة مع إجراء القرار
  void _showRequestDetailsModal(UserModel admin) {
    final notesController = TextEditingController();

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
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                ctx.gapH(16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'تفاصيل طلب تسجيل المدير والمنشأة',
                        style: TextStyle(
                          fontSize: ctx.sp(17),
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandNavy,
                        ),
                      ),
                    ),
                    StatusBadge(status: admin.accountStatus),
                  ],
                ),
                ctx.gapH(6),
                Text(
                  'مراجعة وتدقيق بيانات صاحب المنشأة قبل اتخاذ القرار بالنظام',
                  style: TextStyle(fontSize: ctx.sp(12), color: AppColors.textMuted),
                ),
                ctx.gapH(18),

                // بيانات المدير
                _buildSectionHeader('بيانات صاحب الطلب / المدير'),
                context.gapH(8),
                _buildDetailRow(Icons.person_outline_rounded, 'الاسم الكامل', admin.fullName),
                _buildDetailRow(Icons.email_outlined, 'البريد الإلكتروني', admin.email),
                _buildDetailRow(Icons.phone_outlined, 'رقم التواصل', admin.phone?.isNotEmpty == true ? admin.phone! : 'غير محدد'),
                _buildDetailRow(Icons.badge_outlined, 'الدور الوظيفي', admin.role == 'ADMIN' ? 'مدير منشأة (Admin)' : 'نائب مدير'),

                ctx.gapH(16),

                // بيانات المنشأة المقترحة
                _buildSectionHeader('بيانات المنشأة المقترحة'),
                context.gapH(8),
                _buildDetailRow(Icons.apartment_rounded, 'اسم المنشأة', admin.organizationName ?? 'غير محدد'),
                _buildDetailRow(Icons.tag_rounded, 'كود المنشأة', admin.organizationCode ?? 'توليد تلقائي'),
                if (admin.createdAt != null)
                  _buildDetailRow(Icons.calendar_today_outlined, 'تاريخ التقديم', admin.createdAt!),

                ctx.gapH(16),

                // حقل الملاحظات الاختياري
                CustomTextField(
                  controller: notesController,
                  label: 'ملاحظات أو سبب القرار (اختياري)',
                  hint: 'اكتب سبباً للرفض أو ملاحظات ترحيبية بالاعتماد...',
                  maxLines: 2,
                ),

                ctx.gapH(20),

                // أزرار القرار للسوبر أدمن
                if (admin.isPending) ...[
                  Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          text: 'اعتماد وتفعيل المنشأة ✅',
                          backgroundColor: AppColors.checkinEmerald,
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await _handleDecision(admin.id, 'APPROVE', notesController.text);
                          },
                        ),
                      ),
                      context.gapW(10),
                      Expanded(
                        child: CustomButton(
                          text: 'رفض الطلب ❌',
                          backgroundColor: AppColors.checkoutRose,
                          isOutlined: true,
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await _handleDecision(admin.id, 'REJECT', notesController.text);
                          },
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  CustomButton(
                    text: 'إغلاق التفاصيل',
                    isOutlined: true,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: context.w(10), vertical: context.h(4)),
      decoration: BoxDecoration(
        color: AppColors.brandNavy.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: context.sp(12.5),
          fontWeight: FontWeight.w700,
          color: AppColors.brandNavy,
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.h(4)),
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

  Future<void> _handleDecision(String adminId, String action, String notes) async {
    final success = await ref.read(superAdminProvider.notifier).decideAdminRequest(
          adminId: adminId,
          action: action,
          notes: notes,
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == 'APPROVE'
                ? 'تمت الموافقة على الطلب وتفعيل حساب المدير ومنشأته بنجاح ✅'
                : 'تم رفض طلب التسجيل بنجاح.',
          ),
          backgroundColor: action == 'APPROVE' ? AppColors.checkinEmerald : AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final state = ref.read(superAdminProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.errorMessage ?? 'فشلت معالجة الطلب، يرجى المحاولة ثانية.'),
          backgroundColor: AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final saState = ref.watch(superAdminProvider);

    final pendingList = saState.pendingAdmins.where((a) {
      if (_searchQuery.isEmpty) return true;
      return a.fullName.contains(_searchQuery) ||
          a.email.contains(_searchQuery) ||
          (a.organizationName?.contains(_searchQuery) ?? false);
    }).toList();

    final allAdmins = saState.admins.where((a) {
      if (_searchQuery.isEmpty) return true;
      return a.fullName.contains(_searchQuery) ||
          a.email.contains(_searchQuery) ||
          (a.organizationName?.contains(_searchQuery) ?? false);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'طلبات تسجيل المدراء والمنشآت',
          style: TextStyle(fontSize: context.sp(17), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.brandNavy,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.brandNavy,
          indicatorWeight: 3,
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('طلبات معلقة'),
                  if (saState.pendingAdmins.isNotEmpty) ...[
                    context.gapW(6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${saState.pendingAdmins.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(text: 'جميع المدراء المسجلين (${saState.admins.length})'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // شريط البحث السريع
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(10)),
              child: CustomTextField(
                controller: _searchController,
                hint: 'بحث بالاسم، البريد أو المنشأة...',
                prefixIcon: Icons.search_rounded,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
              ),
            ),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPendingTab(pendingList),
                  _buildAllTab(allAdmins),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingTab(List<UserModel> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 64,
              color: AppColors.checkinEmerald.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            Text(
              'لا توجد طلبات تسجيل مدراء جديدة معلقة',
              style: TextStyle(fontSize: context.sp(14), color: AppColors.textMuted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(superAdminProvider.notifier).fetchPendingAdmins();
      },
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(10)),
        itemCount: list.length,
        separatorBuilder: (_, _) => context.gapH(12),
        itemBuilder: (context, index) {
          final admin = list[index];
          return _buildRequestCard(admin, isPending: true);
        },
      ),
    );
  }

  Widget _buildAllTab(List<UserModel> list) {
    if (list.isEmpty) {
      return Center(
        child: Text(
          'لا يوجد مدراء مسجلين بالنظام حالياً',
          style: TextStyle(fontSize: context.sp(14), color: AppColors.textMuted),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(superAdminProvider.notifier).fetchAdmins();
      },
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(10)),
        itemCount: list.length,
        separatorBuilder: (_, _) => context.gapH(12),
        itemBuilder: (context, index) {
          final admin = list[index];
          return _buildRequestCard(admin, isPending: false);
        },
      ),
    );
  }

  Widget _buildRequestCard(UserModel admin, {required bool isPending}) {
    return Container(
      padding: EdgeInsets.all(context.w(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPending ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border,
          width: isPending ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // رأس الكارت: اسم المدير وشارة الحالة
          Row(
            children: [
              CircleAvatar(
                radius: context.w(20).clamp(16.0, 24.0),
                backgroundColor: AppColors.brandNavy.withValues(alpha: 0.08),
                child: Icon(Icons.shield_outlined, color: AppColors.brandNavy, size: context.w(20)),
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

          const Divider(height: 20, color: AppColors.border),

          // تفاصيل المنشأة
          Row(
            children: [
              Icon(Icons.apartment_rounded, size: 16, color: AppColors.secondary),
              context.gapW(6),
              Expanded(
                child: Text(
                  'المنشأة: ${admin.organizationName ?? "غير محددة"}',
                  style: TextStyle(
                    fontSize: context.sp(12.5),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (admin.organizationCode != null) ...[
                context.gapW(8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(2)),
                  decoration: BoxDecoration(
                    color: AppColors.brandNavy.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'كود: ${admin.organizationCode}',
                    style: TextStyle(
                      fontSize: context.sp(11),
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandNavy,
                    ),
                  ),
                ),
              ],
            ],
          ),

          context.gapH(12),

          // أزرار العمليات
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.info_outline_rounded, size: 16),
                  label: const Text('تفاصيل الطلب', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brandNavy,
                    side: const BorderSide(color: AppColors.brandNavy),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: EdgeInsets.symmetric(vertical: context.h(8), horizontal: 4),
                  ),
                  onPressed: () => _showRequestDetailsModal(admin),
                ),
              ),
              if (isPending) ...[
                context.gapW(8),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                    label: const Text('اعتماد سريع', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.checkinEmerald,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: EdgeInsets.symmetric(vertical: context.h(8), horizontal: 4),
                    ),
                    onPressed: () => _handleDecision(admin.id, 'APPROVE', ''),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
