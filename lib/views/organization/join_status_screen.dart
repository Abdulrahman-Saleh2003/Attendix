import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/auth/auth_provider.dart';
import '../../controllers/organization/organization_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../models/user_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/custom_button.dart';

class JoinStatusScreen extends ConsumerStatefulWidget {
  const JoinStatusScreen({super.key});

  @override
  ConsumerState<JoinStatusScreen> createState() => _JoinStatusScreenState();
}

class _JoinStatusScreenState extends ConsumerState<JoinStatusScreen> {
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _checkStatus();
    });
  }

  Future<void> _checkStatus() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);

    try {
      // 1. تحديث بيانات المستخدم العامة
      await ref.read(authProvider.notifier).refreshProfile();

      final currentUser = ref.read(authProvider).user;

      // 2. إذا كان موظفاً، نتحقق أيضاً من حالة طلب الانضمام عبر الـ organizationProvider
      if (currentUser != null && currentUser.isEmployee) {
        final orgNotifier = ref.read(organizationProvider.notifier);
        await orgNotifier.checkJoinStatus();
      }

      if (!mounted) return;

      // 3. التحقق إذا كان الحساب قد تم اعتماده وأصبح نشطاً
      final updatedUser = ref.read(authProvider).user;
      final orgState = ref.read(organizationProvider);

      if (updatedUser != null) {
        if (updatedUser.isAdmin && updatedUser.isActive) {
          // تم اعتماد المدير من قبل السوبر أدمن بنجاح
          Navigator.of(context).pushReplacementNamed(AppRoutes.mainNavigation);
          return;
        }

        if (updatedUser.isEmployee && (updatedUser.isActive || orgState.isJoined)) {
          // تم اعتماد الموظف من قبل المدير بنجاح
          Navigator.of(context).pushReplacementNamed(AppRoutes.mainNavigation);
          return;
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  // تسجيل الخروج وإعادة التوجيه لصفحة تسجيل الدخول
  Future<void> _handleLogout() async {
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (_) => false,
    );
  }

  // العودة لإعادة إنشاء حساب جديد كلياً ومسح الجلسة السابقة
  Future<void> _handleRecreateAccount() async {
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.register,
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final orgState = ref.watch(organizationProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'حالة اعتماد الحساب',
          style: TextStyle(fontSize: context.sp(18), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: _isChecking
                ? SizedBox(
                    width: context.w(18),
                    height: context.w(18),
                    child: const CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandNavy),
                  )
                : const Icon(Icons.refresh),
            onPressed: _isChecking ? null : _checkStatus,
            tooltip: 'تحديث الحالة',
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.checkoutRose),
            onPressed: _handleLogout,
            tooltip: 'تسجيل الخروج',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(24)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _buildBodyContent(user, orgState),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBodyContent(UserModel? user, dynamic orgState) {
    if (_isChecking && user == null) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: context.h(80)),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    // إذا كان الحساب لمدير منشأة (Admin)
    if (user != null && user.isAdmin) {
      return _buildAdminStatusView(user);
    }

    // إذا كان الحساب لموظف (Employee)
    return _buildEmployeeStatusView(user, orgState);
  }

  // ==========================================
  // واجهة متابعة حالة المدير (اعتماد السوبر أدمن)
  // ==========================================
  Widget _buildAdminStatusView(UserModel user) {
    final isApproved = user.isActive;
    final isRejected = user.isRejected;

    final orgName = user.organizationName ?? 'منشأتك';
    final orgCode = user.organizationCode ?? '';

    if (isApproved) {
      return _buildApprovedCard(
        title: 'تم اعتماد المنشأة وتفعيل الحساب!',
        subtitle: 'تهانينا، تمت الموافقة على منشأة "$orgName" من قبل المشرف العام (Super Admin)، وحسابك كمدير نشط الآن.',
        orgName: orgName,
        orgCode: orgCode,
        buttonText: 'الدخول إلى لوحة التحكم',
        onButtonPressed: () {
          Navigator.of(context).pushReplacementNamed(AppRoutes.mainNavigation);
        },
      );
    }

    if (isRejected) {
      return _buildRejectedCard(
        title: 'تم رفض طلب تأسيس المنشأة',
        subtitle: 'نعتذر، لم تتم الموافقة على طلب تأسيس منشأة "$orgName" من قبل المشرف العام (Super Admin).',
        rejectionReason: 'يمكنك مراجعة إدارة النظام أو العودة لإعادة إنشاء الحساب وتقديم طلب جديد ببيانات مصححة.',
        roleLabel: 'حساب مدير منشأة',
      );
    }

    // الحالة المعلقة (Pending)
    return _buildPendingCard(
      title: 'طلب المنشأة قيد المعالجة',
      subtitle: 'تم إرسال طلب تأسيس واعتماد منشأة:\n"$orgName"\nوبانتظار مراجعة واعتماد المشرف العام (Super Admin).',
      reviewerLabel: 'المشرف العام (Super Admin)',
      orgName: orgName,
      orgCode: orgCode,
      noteText: '💡 سيتم تفعيل لوحة تحكم المنشأة بالكامل فور اعتماد السوبر أدمن لطلبك، لتتمكن من إضافة الموظفين وضبط مواعيد العمل.',
    );
  }

  // ==========================================
  // واجهة متابعة حالة الموظف (اعتماد الأدمن)
  // ==========================================
  Widget _buildEmployeeStatusView(UserModel? user, dynamic orgState) {
    final pending = orgState.pendingRequest;
    final allRequests = orgState.allRequests as List? ?? [];
    final lastRequest = allRequests.isNotEmpty ? allRequests.first : null;

    final isUserActive = user?.isActive == true;
    final isJoined = orgState.isJoined == true || isUserActive;
    final isRejected = (lastRequest != null && lastRequest.isRejected && pending == null) || (user?.isRejected == true);
    final isPending = pending != null || user?.isPending == true || (!isJoined && !isRejected && user?.organizationId != null);

    if (isJoined) {
      final targetOrg = user?.organizationName ?? orgState.currentOrgName ?? 'منشأتك';
      return _buildApprovedCard(
        title: 'تمت الموافقة واعتماد انضمامك!',
        subtitle: 'تهانينا، تمت الموافقة على انضمامك إلى منشأة "$targetOrg" من قبل مدير المنشأة، وحسابك أصبح نشطاً بالكامل.',
        orgName: targetOrg,
        orgCode: user?.organizationCode ?? '',
        employeeCode: user?.employeeCode,
        buttonText: 'الدخول إلى التطبيق والتبصيم',
        onButtonPressed: () {
          Navigator.of(context).pushReplacementNamed(AppRoutes.mainNavigation);
        },
      );
    }

    if (isRejected) {
      final rejOrgName = lastRequest?.organizationName ?? user?.organizationName ?? 'المنشأة';
      final comment = lastRequest?.adminComment;
      return _buildRejectedCard(
        title: 'تم رفض طلب الانضمام',
        subtitle: 'نعتذر، لم تتم الموافقة على طلب انضمامك إلى منشأة "$rejOrgName" من قبل مدير المنشأة.',
        rejectionReason: (comment != null && comment.toString().isNotEmpty) ? comment.toString() : null,
        roleLabel: 'حساب موظف',
        canChooseOtherOrg: true,
      );
    }

    if (isPending) {
      final pendingOrg = pending?.organizationName ?? user?.organizationName ?? 'المنشأة المحددة';
      final pendingCode = pending?.organizationCode ?? user?.organizationCode ?? '';
      return _buildPendingCard(
        title: 'طلبك قيد المراجعة والمعالجة',
        subtitle: 'تم إرسال طلب انضمامك إلى منشأة:\n"$pendingOrg"\nوبانتظار موافقة واعتماد مدير المنشأة (الأدمن).',
        reviewerLabel: 'مدير المنشأة (الأدمن)',
        orgName: pendingOrg,
        orgCode: pendingCode,
        noteText: '🏷️ سيتم توليد وتعيين رقمك الوظيفي الرسمي تلقائياً وتفعيل تسجيل الحضور بالبصمة فور اعتماد المدير لطلبك.',
      );
    }

    // لم يختر منشأة بعد
    return _buildNoOrganizationCard();
  }

  // ==========================================
  // مكونات الكروت الاحترافية (Approved / Pending / Rejected)
  // ==========================================

  // 1. كارت القيد / المعالجة (Pending Card)
  Widget _buildPendingCard({
    required String title,
    required String subtitle,
    required String reviewerLabel,
    required String orgName,
    required String orgCode,
    required String noteText,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(22)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: context.w(86).clamp(70.0, 100.0),
            height: context.w(86).clamp(70.0, 100.0),
            decoration: BoxDecoration(
              color: AppColors.amberWarning.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.hourglass_top_rounded,
              color: AppColors.amberWarning,
              size: context.w(44).clamp(36.0, 52.0),
            ),
          ),
          context.gapH(18),
          Text(
            title,
            style: TextStyle(
              fontSize: context.sp(20),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          context.gapH(8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: context.sp(13.5), color: AppColors.textMuted, height: 1.5),
          ),
          context.gapH(16),

          // كود المنشأة إن وجد
          if (orgCode.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: context.w(14), vertical: context.h(10)),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'كود المنشأة: ',
                    style: TextStyle(fontSize: context.sp(12.5), color: AppColors.textMuted),
                  ),
                  Text(
                    orgCode,
                    style: TextStyle(
                      fontSize: context.sp(14),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: AppColors.primary,
                    ),
                  ),
                  context.gapW(8),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: orgCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم نسخ كود المنشأة إلى الحافظة'),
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
              ),
            ),
            context.gapH(12),
          ],

          // شارة الحالة
          Container(
            padding: EdgeInsets.symmetric(horizontal: context.w(14), vertical: context.h(6)),
            decoration: BoxDecoration(
              color: AppColors.amberWarning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.amberWarning.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.amberWarning,
                    shape: BoxShape.circle,
                  ),
                ),
                context.gapW(8),
                Flexible(
                  child: Text(
                    'جاري المعالجة · بانتظار موافقة $reviewerLabel',
                    style: TextStyle(
                      fontSize: context.sp(12),
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFB45309),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          context.gapH(14),

          // ملاحظة توجيهية
          Container(
            padding: EdgeInsets.all(context.w(12)),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              noteText,
              style: TextStyle(fontSize: context.sp(12), color: AppColors.textSecondary, height: 1.4),
              textAlign: TextAlign.center,
            ),
          ),
          context.gapH(24),

          // زر التحديث
          CustomButton(
            text: _isChecking ? 'جاري فحص الحالة...' : 'فحص وتحديث الحالة الآن',
            icon: Icons.refresh,
            isLoading: _isChecking,
            onPressed: _checkStatus,
          ),
        ],
      ),
    );
  }

  // 2. كارت الموافقة والاعتماد (Approved Card)
  Widget _buildApprovedCard({
    required String title,
    required String subtitle,
    required String orgName,
    required String orgCode,
    String? employeeCode,
    required String buttonText,
    required VoidCallback onButtonPressed,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(22)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.checkinEmerald.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.checkinEmerald.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: context.w(86).clamp(70.0, 100.0),
            height: context.w(86).clamp(70.0, 100.0),
            decoration: BoxDecoration(
              color: AppColors.checkinEmerald.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_rounded,
              color: AppColors.checkinEmerald,
              size: context.w(48).clamp(40.0, 56.0),
            ),
          ),
          context.gapH(18),
          Text(
            title,
            style: TextStyle(
              fontSize: context.sp(20),
              fontWeight: FontWeight.w800,
              color: AppColors.checkinEmerald,
            ),
            textAlign: TextAlign.center,
          ),
          context.gapH(8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: context.sp(13.5), color: AppColors.textPrimary, height: 1.5),
          ),
          context.gapH(18),

          // تفاصيل المنشأة والاعتماد
          Container(
            padding: EdgeInsets.all(context.w(14)),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _buildRowDetail('المنشأة المعتمدة:', orgName),
                if (orgCode.isNotEmpty) ...[
                  context.gapH(6),
                  _buildRowDetail('كود المنشأة:', orgCode),
                ],
                if (employeeCode != null && employeeCode.isNotEmpty) ...[
                  context.gapH(6),
                  _buildRowDetail('رقمك الوظيفي الرسمي:', employeeCode, isHighlight: true),
                ],
                context.gapH(6),
                _buildRowDetail('حالة الحساب:', 'نشط ومفعل بالكامل ✅'),
              ],
            ),
          ),
          context.gapH(24),

          CustomButton(
            text: buttonText,
            icon: Icons.arrow_forward_rounded,
            backgroundColor: AppColors.checkinEmerald,
            onPressed: onButtonPressed,
          ),
        ],
      ),
    );
  }

  // 3. كارت الرفض مع زر إعادة إنشاء حساب (Rejected Card)
  Widget _buildRejectedCard({
    required String title,
    required String subtitle,
    String? rejectionReason,
    required String roleLabel,
    bool canChooseOtherOrg = false,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(22)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.checkoutRose.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.checkoutRose.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: context.w(86).clamp(70.0, 100.0),
            height: context.w(86).clamp(70.0, 100.0),
            decoration: BoxDecoration(
              color: AppColors.checkoutRose.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.cancel_outlined,
              color: AppColors.checkoutRose,
              size: context.w(48).clamp(40.0, 56.0),
            ),
          ),
          context.gapH(18),
          Text(
            title,
            style: TextStyle(
              fontSize: context.sp(20),
              fontWeight: FontWeight.w800,
              color: AppColors.checkoutRose,
            ),
            textAlign: TextAlign.center,
          ),
          context.gapH(8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: context.sp(13.5), color: AppColors.textPrimary, height: 1.5),
          ),

          if (rejectionReason != null) ...[
            context.gapH(14),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(context.w(12)),
              decoration: BoxDecoration(
                color: AppColors.checkoutRose.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.checkoutRose.withValues(alpha: 0.15)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: AppColors.checkoutRose, size: 20),
                  context.gapW(8),
                  Expanded(
                    child: Text(
                      'ملاحظة الإدارة: $rejectionReason',
                      style: TextStyle(fontSize: context.sp(12.5), color: AppColors.textPrimary, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
          context.gapH(24),

          // زر العودة لإعادة إنشاء حساب جديد (الطلب الرئيسي للمستخدم)
          CustomButton(
            text: 'العودة لإعادة إنشاء حساب جديد',
            icon: Icons.person_add_alt_1_rounded,
            backgroundColor: AppColors.brandNavy,
            onPressed: _handleRecreateAccount,
          ),

          if (canChooseOtherOrg) ...[
            context.gapH(12),
            CustomButton(
              text: 'اختيار منشأة أخرى وإرسال طلب جديد',
              icon: Icons.apartment_rounded,
              isOutlined: true,
              onPressed: () {
                Navigator.of(context).pushReplacementNamed(AppRoutes.chooseOrganization);
              },
            ),
          ],
        ],
      ),
    );
  }

  // 4. كارت عدم وجود طلب بعد
  Widget _buildNoOrganizationCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(22)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.business,
            size: context.w(70).clamp(55.0, 90.0),
            color: AppColors.textMuted.withValues(alpha: 0.5),
          ),
          context.gapH(16),
          Text(
            'لم تنضم إلى أي منشأة بعد',
            style: TextStyle(fontSize: context.sp(19), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          context.gapH(8),
          Text(
            'يرجى اختيار المنشأة التي تعمل بها وإرسال طلب الانضمام إلى مديرها لتتمكن من استخدام التطبيق.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(13.5), height: 1.4),
          ),
          context.gapH(24),
          CustomButton(
            text: 'اختيار منشأة الآن',
            icon: Icons.add_business,
            onPressed: () {
              Navigator.of(context).pushReplacementNamed(AppRoutes.chooseOrganization);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRowDetail(String label, String value, {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: context.sp(12.5), color: AppColors.textMuted),
        ),
        context.gapW(8),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontSize: context.sp(13),
              fontWeight: isHighlight ? FontWeight.w800 : FontWeight.w600,
              color: isHighlight ? AppColors.checkinEmerald : AppColors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
