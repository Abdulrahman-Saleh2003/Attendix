import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/auth/auth_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../models/organization_model.dart';
import '../../repositories/organization_repository.dart';
import '../../routes/app_routes.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../core/functions/account_creation_notifier.dart';

enum RegisterRole {
  employee,
  admin,
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // الدور المحدد حالياً (الافتراضي: موظف)
  RegisterRole _selectedRole = RegisterRole.employee;

  // الحقول المشتركة
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // حقول خاصة بالموظف
  final _jobTitleController = TextEditingController();
  final _selectedOrgDisplayController = TextEditingController();
  String? _selectedOrgCode;

  // حقول خاصة بالمدير
  final _organizationNameController = TextEditingController();

  bool _isConfirmPasswordVisible = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _jobTitleController.dispose();
    _selectedOrgDisplayController.dispose();
    _organizationNameController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('كلمة المرور وتأكيدها غير متطابقين'),
          backgroundColor: AppColors.checkoutRose,
        ),
      );
      return;
    }

    final authNotifier = ref.read(authProvider.notifier);

    if (_selectedRole == RegisterRole.employee) {
      // 1. تسجيل موظف جديد (الرقم الوظيفي يتولد تلقائياً فور الاعتماد من المدير)
      final user = await authNotifier.registerEmployee(
        email: _emailController.text,
        password: _passwordController.text,
        fullName: _fullNameController.text,
        phone: _phoneController.text,
        jobTitle: _jobTitleController.text,
        organizationCode: _selectedOrgCode,
      );

      if (!mounted) return;

      if (user != null) {
        // إرسال إشعار تلقائي للسوبر أدمن بالموقع الجغرافي واسم الشخص ونوع الحساب
        notifySuperAdminOnAccountCreated(
          fullName: _fullNameController.text.trim(),
          role: 'EMPLOYEE',
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          organizationName: _selectedOrgCode,
        );

        // إذا اختار منشأة مسبقاً، ننتقل مباشرة لشاشة متابعة الطلب، وإلا لاختيار المنشأة
        if (_selectedOrgCode != null && _selectedOrgCode!.isNotEmpty) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.joinStatus,
            (route) => false,
          );
        } else {
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.chooseOrganization,
            (route) => false,
          );
        }
      } else {
        final authState = ref.read(authProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authState.errorMessage ?? 'فشل إنشاء الحساب، يرجى المحاولة لاحقاً'),
            backgroundColor: AppColors.checkoutRose,
          ),
        );
      }
    } else {
      // 2. تسجيل مدير منشأة جديد (توليد الكود تلقائياً في الباك إند وعرضه فوراً)
      final user = await authNotifier.registerAdmin(
        email: _emailController.text,
        password: _passwordController.text,
        fullName: _fullNameController.text,
        organizationName: _organizationNameController.text,
        phone: _phoneController.text,
      );

      if (!mounted) return;

      if (user != null) {
        // إرسال إشعار تلقائي للسوبر أدمن بالموقع الجغرافي واسم الشخص والمنشأة
        notifySuperAdminOnAccountCreated(
          fullName: _fullNameController.text.trim(),
          role: 'ADMIN',
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          organizationName: _organizationNameController.text.trim(),
        );

        if (user.isActive) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.mainNavigation,
            (route) => false,
          );
          return;
        }

        // عرض رسالة تأكيد واضحة مع كود المنشأة ثم التوجيه لتسجيل الدخول
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            icon: const Icon(Icons.hourglass_top_rounded, color: AppColors.amberWarning, size: 48),
            title: const Text('تم إرسال طلب تأسيس المنشأة ✅', textAlign: TextAlign.center),
            content: Text(
              'تم تسجيل طلبك لإنشاء منشأة "${user.organizationName ?? _organizationNameController.text.trim()}" بنجاح.\n'
              '${user.organizationCode != null ? "كود المنشأة المقترح: ${user.organizationCode}\n\n" : ""}'
              'حسابك الآن بانتظار موافقة واعتماد المشرف العام (السوبر أدمن)، وبمجرد القبول يمكنك تسجيل الدخول مباشرة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: context.sp(13), height: 1.5),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.brandNavy),
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('العودة لتسجيل الدخول', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
        if (!mounted) return;
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.login,
          (route) => false,
        );
      } else {
        final authState = ref.read(authProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authState.errorMessage ?? 'فشل إنشاء حساب المنشأة، يرجى المحاولة لاحقاً'),
            backgroundColor: AppColors.checkoutRose,
          ),
        );
      }
    }
  }

  /// نافذة سفلية لاختيار المنشأة من قائمة المنشآت النشطة المسجلة في النظام
  void _openOrganizationPickerSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: Colors.white,
      builder: (sheetCtx) {
        return _OrganizationPickerBottomSheet(
          onSelected: (org) {
            setState(() {
              _selectedOrgCode = org.code;
              _selectedOrgDisplayController.text = '${org.name} (${org.code})';
            });
            Navigator.of(sheetCtx).pop();
          },
          onManualCodeEntered: (code) {
            setState(() {
              _selectedOrgCode = code;
              _selectedOrgDisplayController.text = code;
            });
            Navigator.of(sheetCtx).pop();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('إنشاء حساب جديد', style: TextStyle(fontSize: context.sp(18), fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: context.w(24),
              vertical: context.h(16),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // رسالة الترحيب والتعريف
                  Text(
                    'مرحباً بك في بصمتي',
                    style: TextStyle(
                      fontSize: context.sp(22),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  context.gapH(6),
                  Text(
                    'حدد نوع الحساب الذي ترغب في إنشائه للمتابعة:',
                    style: TextStyle(
                      fontSize: context.sp(14),
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                  context.gapH(18),

                  // منتقي الدور (Role Selector Cards)
                  _buildRoleSelector(),

                  context.gapH(24),

                  // عنوان القسم الديناميكي بحسب الدور
                  Row(
                    children: [
                      Container(
                        width: context.w(4),
                        height: context.h(18),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      context.gapW(8),
                      Text(
                        _selectedRole == RegisterRole.employee
                            ? 'بيانات الموظف والمنشأة'
                            : 'بيانات المدير وتأسيس المنشأة',
                        style: TextStyle(
                          fontSize: context.sp(16),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  context.gapH(16),

                  // حقل الاسم الكامل (مشترك)
                  CustomTextField(
                    controller: _fullNameController,
                    label: _selectedRole == RegisterRole.employee
                        ? 'الاسم الكامل الثلاثي'
                        : 'اسم المدير الثلاثي',
                    hint: _selectedRole == RegisterRole.employee
                        ? 'مثال: محمد أحمد السالم'
                        : 'مثال: م. عبد العزيز بن فهد',
                    prefixIcon: Icons.badge_outlined,
                    validator: (val) => val == null || val.trim().isEmpty ? 'يرجى إدخال الاسم الكامل' : null,
                  ),
                  context.gapH(14),

                  // الحقول الخاصة بالموظف
                  if (_selectedRole == RegisterRole.employee) ...[
                    // اختيار المنشأة التابع لها (يضغط ويختار المنشآت ويظهر الكود)
                    InkWell(
                      onTap: _openOrganizationPickerSheet,
                      borderRadius: BorderRadius.circular(12),
                      child: IgnorePointer(
                        child: CustomTextField(
                          controller: _selectedOrgDisplayController,
                          label: 'المنشأة التابع لها / كود المنشأة',
                          hint: 'اضغط هنا لاختيار منشأتك من القائمة',
                          prefixIcon: Icons.apartment_rounded,
                          suffixIcon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primary,
                            size: context.w(26),
                          ),
                          validator: (val) {
                            if (_selectedOrgCode == null || _selectedOrgCode!.isEmpty) {
                              return 'يرجى اختيار المنشأة التي تعمل بها';
                            }
                            return null;
                          },
                        ),
                      ),
                    ),
                    context.gapH(10),

                    // تنبيه ذكي للموظف بأن الرقم الوظيفي يتولد تلقائياً فور الاعتماد
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: context.w(12), vertical: context.h(10)),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.badge_outlined, color: AppColors.primary, size: context.w(18)),
                          context.gapW(8),
                          Expanded(
                            child: Text(
                              'لا حاجة لكتابة رقم وظيفي، سيتم تعيين رقمك الوظيفي الرسمي تلقائياً فور موافقة المنشأة على طلبك.',
                              style: TextStyle(
                                fontSize: context.sp(12),
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    context.gapH(14),

                    // المسمى الوظيفي
                    CustomTextField(
                      controller: _jobTitleController,
                      label: 'المسمى الوظيفي (اختياري)',
                      hint: 'مثال: مهندس برمجيات / محاسب',
                      prefixIcon: Icons.work_outline,
                    ),
                    context.gapH(14),
                  ],

                  // الحقول الخاصة بالمدير
                  if (_selectedRole == RegisterRole.admin) ...[
                    // اسم المنشأة / الشركة
                    CustomTextField(
                      controller: _organizationNameController,
                      label: 'اسم المنشأة أو الشركة',
                      hint: 'مثال: شركة الحلول المتقدمة للتقنية',
                      prefixIcon: Icons.apartment_outlined,
                      validator: (val) =>
                          val == null || val.trim().isEmpty ? 'يرجى إدخال اسم المنشأة' : null,
                    ),
                    context.gapH(10),

                    // تنبيه ذكي بأن كود المنشأة يتم توليده تلقائياً
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: context.w(12), vertical: context.h(10)),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: context.w(18)),
                          context.gapW(8),
                          Expanded(
                            child: Text(
                              'سيقوم النظام بتوليد كود منشأة تعريفي فريد تلقائياً وتقديمه لك فور إنشاء الحساب.',
                              style: TextStyle(
                                fontSize: context.sp(12),
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    context.gapH(14),
                  ],

                  // البريد الإلكتروني (مشترك)
                  CustomTextField(
                    controller: _emailController,
                    label: 'البريد الإلكتروني',
                    hint: _selectedRole == RegisterRole.employee
                        ? 'employee@company.com'
                        : 'admin@company.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'يرجى إدخال البريد الإلكتروني';
                      if (!val.contains('@') || !val.contains('.')) {
                        return 'يرجى إدخال بريد إلكتروني صحيح';
                      }
                      return null;
                    },
                  ),
                  context.gapH(14),

                  // رقم الجوال (مشترك)
                  CustomTextField(
                    controller: _phoneController,
                    label: 'رقم الهاتف الجوال',
                    hint: '05xxxxxxxx',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (val) =>
                        val == null || val.trim().isEmpty ? 'يرجى إدخال رقم الهاتف' : null,
                  ),
                  context.gapH(14),

                  // كلمة المرور
                  CustomTextField(
                    controller: _passwordController,
                    label: 'كلمة المرور',
                    hint: '••••••••',
                    prefixIcon: Icons.lock_outline,
                    obscureText: !authState.isPasswordVisible,
                    suffixIcon: IconButton(
                      icon: Icon(
                        authState.isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                        color: AppColors.textMuted,
                        size: context.w(20),
                      ),
                      onPressed: () {
                        ref.read(authProvider.notifier).togglePasswordVisibility();
                      },
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) return 'يرجى إدخال كلمة المرور';
                      if (val.length < 6) return 'كلمة المرور لا تقل عن 6 أحرف';
                      return null;
                    },
                  ),
                  context.gapH(14),

                  // تأكيد كلمة المرور
                  CustomTextField(
                    controller: _confirmPasswordController,
                    label: 'تأكيد كلمة المرور',
                    hint: '••••••••',
                    prefixIcon: Icons.lock_reset_outlined,
                    obscureText: !_isConfirmPasswordVisible,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isConfirmPasswordVisible ? Icons.visibility_off : Icons.visibility,
                        color: AppColors.textMuted,
                        size: context.w(20),
                      ),
                      onPressed: () {
                        setState(() {
                          _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
                        });
                      },
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) return 'يرجى تأكيد كلمة المرور';
                      if (val != _passwordController.text) return 'كلمة المرور غير متطابقة';
                      return null;
                    },
                  ),
                  context.gapH(16),

                  // بطاقة توجيهية وإرشادية
                  _buildGuidanceCard(),

                  context.gapH(24),

                  // زر إنشاء الحساب
                  CustomButton(
                    text: _selectedRole == RegisterRole.employee
                        ? 'إنشاء حساب الموظف والمتابعة'
                        : 'تأسيس المنشأة والدخول للوحة التحكم',
                    isLoading: authState.isLoading,
                    onPressed: _handleRegister,
                  ),
                  context.gapH(16),

                  // رابط تسجيل الدخول للمستخدمين المسجلين مسبقاً
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'لديك حساب بالفعل؟',
                        style: TextStyle(
                          fontSize: context.sp(14),
                          color: AppColors.textMuted,
                        ),
                      ),
                      context.gapW(6),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).pushReplacementNamed(AppRoutes.login);
                        },
                        child: Text(
                          'تسجيل الدخول',
                          style: TextStyle(
                            fontSize: context.sp(14),
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  context.gapH(20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// أداة التبديل التفاعلية الأنيقة لاختيار نوع الحساب (موظف / أدمن)
  Widget _buildRoleSelector() {
    return Row(
      children: [
        // خيار موظف
        Expanded(
          child: _buildRoleCard(
            role: RegisterRole.employee,
            title: 'حساب موظف',
            subtitle: 'لتسجيل الحضور بالبصمة والطلبات',
            icon: Icons.person_rounded,
            isSelected: _selectedRole == RegisterRole.employee,
          ),
        ),
        context.gapW(12),
        // خيار مدير منشأة
        Expanded(
          child: _buildRoleCard(
            role: RegisterRole.admin,
            title: 'مدير منشأة',
            subtitle: 'لتأسيس وإدارة المنشأة وموظفيها',
            icon: Icons.business_center_rounded,
            isSelected: _selectedRole == RegisterRole.admin,
          ),
        ),
      ],
    );
  }

  Widget _buildRoleCard({
    required RegisterRole role,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedRole = role;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: context.w(12),
          vertical: context.h(14),
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.cardBorder,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: EdgeInsets.all(context.w(8)),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: context.w(20),
                    color: isSelected ? Colors.white : AppColors.textMuted,
                  ),
                ),
                Icon(
                  isSelected ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
                  color: isSelected ? AppColors.primary : AppColors.textMuted.withValues(alpha: 0.5),
                  size: context.w(20),
                ),
              ],
            ),
            context.gapH(10),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: context.sp(15),
                  fontWeight: FontWeight.w700,
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
            context.gapH(4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                subtitle,
                style: TextStyle(
                  fontSize: context.sp(11),
                  color: AppColors.textMuted,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuidanceCard() {
    final isEmployee = _selectedRole == RegisterRole.employee;

    return Container(
      padding: EdgeInsets.all(context.w(14)),
      decoration: BoxDecoration(
        color: isEmployee
            ? AppColors.primary.withValues(alpha: 0.05)
            : AppColors.accentGold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isEmployee
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.accentGold.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isEmployee ? Icons.phonelink_lock_rounded : Icons.security_rounded,
            color: isEmployee ? AppColors.primary : AppColors.accentGold,
            size: context.w(22),
          ),
          context.gapW(10),
          Expanded(
            child: Text(
              isEmployee
                  ? 'سيتم تسجيل بصمة جهازك الحالي وإرسال طلب انضمامك إلى المنشأة المختارة، حيث يُنشأ رقمك الوظيفي الرسمي تلقائياً فور الاعتماد.'
                  : 'بصفتك مديراً، ستتمكن من اعتماد موظفيك، تحديد مواقع العمل بنطاقات الـ GPS، وضبط الورديات فور تفعيل حسابك.',
              style: TextStyle(
                fontSize: context.sp(12),
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ودجت القائمة السفلية الذكية لاختيار المنشأة مع مربع بحث
class _OrganizationPickerBottomSheet extends ConsumerStatefulWidget {
  final ValueChanged<OrganizationModel> onSelected;
  final ValueChanged<String> onManualCodeEntered;

  const _OrganizationPickerBottomSheet({
    required this.onSelected,
    required this.onManualCodeEntered,
  });

  @override
  ConsumerState<_OrganizationPickerBottomSheet> createState() =>
      _OrganizationPickerBottomSheetState();
}

class _OrganizationPickerBottomSheetState
    extends ConsumerState<_OrganizationPickerBottomSheet> {
  final _searchController = TextEditingController();
  final _manualCodeController = TextEditingController();
  List<OrganizationModel> _allOrgs = [];
  List<OrganizationModel> _filteredOrgs = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _showManualInput = false;

  @override
  void initState() {
    super.initState();
    _loadOrganizations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _manualCodeController.dispose();
    super.dispose();
  }

  Future<void> _loadOrganizations() async {
    try {
      final repo = ref.read(organizationRepositoryProvider);
      final orgs = await repo.getAvailableOrganizations();
      if (!mounted) return;
      setState(() {
        _allOrgs = orgs;
        _filteredOrgs = orgs;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'تعذر تحميل قائمة المنشآت، يمكنك إدخال الكود يدوياً.';
        _isLoading = false;
        _showManualInput = true;
      });
    }
  }

  void _filterOrgs(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _filteredOrgs = _allOrgs;
      });
      return;
    }

    final lower = query.toLowerCase();
    setState(() {
      _filteredOrgs = _allOrgs.where((org) {
        return org.name.toLowerCase().contains(lower) ||
            org.code.toLowerCase().contains(lower) ||
            (org.adminName != null && org.adminName!.toLowerCase().contains(lower));
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.only(
        top: context.h(16),
        left: context.w(20),
        right: context.w(20),
        bottom: MediaQuery.of(context).viewInsets.bottom + context.h(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // مقبض السحب العلوي
          Center(
            child: Container(
              width: context.w(40),
              height: context.h(4),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          context.gapH(16),

          // العنوان
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'اختر المنشأة التابع لها',
                style: TextStyle(
                  fontSize: context.sp(18),
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _showManualInput = !_showManualInput;
                  });
                },
                icon: Icon(
                  _showManualInput ? Icons.list_rounded : Icons.edit_note_rounded,
                  size: context.w(18),
                  color: AppColors.primary,
                ),
                label: Text(
                  _showManualInput ? 'القائمة' : 'كود يدوي',
                  style: TextStyle(fontSize: context.sp(13), color: AppColors.primary),
                ),
              ),
            ],
          ),
          context.gapH(10),

          // خيار الإدخال اليدوي إذا تم تفعيله
          if (_showManualInput) ...[
            Container(
              padding: EdgeInsets.all(context.w(14)),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'أدخل كود المنشأة الخاص بك',
                    style: TextStyle(
                      fontSize: context.sp(13),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  context.gapH(8),
                  TextField(
                    controller: _manualCodeController,
                    decoration: InputDecoration(
                      hintText: 'مثال: TECH-101',
                      prefixIcon: const Icon(Icons.tag_rounded, color: AppColors.primary),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                  context.gapH(10),
                  CustomButton(
                    text: 'تأكيد الكود',
                    onPressed: () {
                      final code = _manualCodeController.text.trim();
                      if (code.isNotEmpty) {
                        widget.onManualCodeEntered(code);
                      }
                    },
                  ),
                ],
              ),
            ),
            context.gapH(14),
          ],

          // مربع البحث السريع
          TextField(
            controller: _searchController,
            onChanged: _filterOrgs,
            decoration: InputDecoration(
              hintText: 'ابحث باسم المنشأة أو الكود...',
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(12)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
          context.gapH(14),

          // قائمة المنشآت
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: AppColors.checkoutRose, fontSize: context.sp(13)),
                        ),
                      )
                    : _filteredOrgs.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.apartment_rounded, size: context.w(48), color: AppColors.textMuted),
                                context.gapH(8),
                                Text(
                                  'لا توجد منشأة تطابق بحثك',
                                  style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(14)),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: _filteredOrgs.length,
                            separatorBuilder: (_, _) => context.gapH(10),
                            itemBuilder: (ctx, index) {
                              final org = _filteredOrgs[index];
                              return InkWell(
                                onTap: () => widget.onSelected(org),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: context.w(16),
                                    vertical: context.h(12),
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.cardBorder),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.02),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: context.w(42),
                                        height: context.w(42),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(alpha: 0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.apartment_rounded,
                                          color: AppColors.primary,
                                          size: context.w(22),
                                        ),
                                      ),
                                      context.gapW(12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              org.name,
                                              style: TextStyle(
                                                fontSize: context.sp(15),
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            if (org.adminName != null) ...[
                                              context.gapH(2),
                                              Text(
                                                'المدير: ${org.adminName}',
                                                style: TextStyle(
                                                  fontSize: context.sp(12),
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: context.w(10),
                                          vertical: context.h(6),
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(alpha: 0.08),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: AppColors.primary.withValues(alpha: 0.2),
                                          ),
                                        ),
                                        child: Text(
                                          org.code,
                                          style: TextStyle(
                                            fontSize: context.sp(13),
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
