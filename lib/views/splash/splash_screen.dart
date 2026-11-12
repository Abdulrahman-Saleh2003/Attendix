import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/auth/auth_provider.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/middleware/auth_middleware.dart';
import '../../core/providers/core_providers.dart';
import '../../routes/app_routes.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _handleRouting();
  }

  Future<void> _handleRouting() async {
    // إبقاء الشاشة الترحيبية لمدة 3.2 ثانية لإتاحة ظهور حركات animate_do المتتالية
    await Future.delayed(const Duration(milliseconds: 3200));
    if (!mounted) return;

    final storage = ref.read(storageServiceProvider);
    final authState = ref.read(authProvider);

    // تسجيل أن التطبيق تم فتحه لأول مرة بنجاح
    await storage.setHasOpenedBefore(true);

    if (!mounted) return;

    if (storage.isAuthenticated && authState.user != null) {
      final route = AuthMiddleware.resolvePostLoginRoute(authState.user!);
      Navigator.of(context).pushReplacementNamed(route);
    } else {
      if (storage.isTokenExpired && storage.isRefreshTokenExpired) {
        await storage.clearAuth();
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final logoWidth = (screenWidth * 0.62).clamp(210.0, 260.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: Column(
            children: [
              // 1. مساحة علوية محسوبة ليكون الشعار أعلى بقليل من منتصف الشاشة
              const Spacer(flex: 3),

              // 2. شعار التطبيق الرسمي Attendix (الصورة attendix_app2.jpg) بتأثير انبثاق ناعم
              ZoomIn(
                duration: const Duration(milliseconds: 750),
                child: SizedBox(
                  width: logoWidth,
                  child: Image.asset(
                    AppAssets.appSplash,
                    fit: BoxFit.contain,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 3. خط الهوية الجمالي بلون العلامة التجارية
              FadeIn(
                delay: const Duration(milliseconds: 350),
                duration: const Duration(milliseconds: 500),
                child: Container(
                  width: 46,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 4. الوصف الرسمي للمنظومة يظهر بتلاشٍ هادئ
              FadeIn(
                delay: const Duration(milliseconds: 600),
                duration: const Duration(milliseconds: 500),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'المنظومة الذكية لإدارة الحضور والانصراف البيومتري',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

              // 5. مساحة سفلية أكبر لضمان تموضع الشعار أعلى بقليل من المنتصف
              const Spacer(flex: 4),

              // 6. مؤشر التحميل والإصدار في الأسفل
              FadeIn(
                delay: const Duration(milliseconds: 900),
                duration: const Duration(milliseconds: 500),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Column(
                    children: [
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.brandNavy,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Smart Biometric Attendance • v2.0',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted.withValues(alpha: 0.6),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
