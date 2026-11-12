import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/auth/auth_provider.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/middleware/auth_middleware.dart';
import '../../core/size.dart';
import '../../routes/app_routes.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final authNotifier = ref.read(authProvider.notifier);
    final success = await authNotifier.login(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    final authState = ref.read(authProvider);

    if (success && authState.user != null) {
      final target = AuthMiddleware.resolvePostLoginRoute(authState.user!);
      Navigator.of(context).pushReplacementNamed(target);
    } else if (authState.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authState.errorMessage!),
          backgroundColor: AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final logoSize = context.w(86).clamp(70.0, 110.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ResponsiveWrapper(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: context.w(24),
                vertical: context.h(20),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // الشعار
                    Center(
                      child: Container(
                        width: logoSize,
                        height: logoSize,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.brandNavy.withValues(alpha: 0.12),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(AppAssets.appSplash, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                    context.gapH(20),

                    // الترويسة
                    Text(
                      'تسجيل الدخول',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.sp(24),
                        fontWeight: FontWeight.w800,
                        color: AppColors.brandNavy,
                      ),
                    ),
                    context.gapH(6),
                    Text(
                      'أهلاً بك مجدداً في نظام بصمتي الذكي',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.sp(14),
                        color: AppColors.textMuted,
                      ),
                    ),
                    context.gapH(32),

                    // حقل البريد الإلكتروني
                    CustomTextField(
                      controller: _emailController,
                      label: 'البريد الإلكتروني',
                      hint: 'example@company.com',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'يرجى إدخال البريد الإلكتروني';
                        if (!val.contains('@')) return 'يرجى إدخال بريد إلكتروني صحيح';
                        return null;
                      },
                    ),
                    context.gapH(18),

                    // حقل كلمة المرور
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
                    context.gapH(28),

                    // زر تسجيل الدخول
                    CustomButton(
                      text: 'تسجيل الدخول',
                      isLoading: authState.isLoading,
                      onPressed: _handleLogin,
                    ),
                    context.gapH(22),

                    // رابط إنشاء حساب للموظفين الجدد
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'موظف جديد؟ ',
                          style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(14)),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).pushNamed(AppRoutes.register);
                          },
                          child: Text(
                            'إنشاء حساب جديد',
                            style: TextStyle(
                              color: AppColors.brandNavy,
                              fontWeight: FontWeight.w700,
                              fontSize: context.sp(14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
