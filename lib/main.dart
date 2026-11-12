import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/middleware/auth_middleware.dart';
import 'core/middleware/route_observer.dart';
import 'core/providers/core_providers.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'routes/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة خدمة التخزين المشفر بالكامل
  final storageService = await StorageService.init();

  // تحديد مسار البداية وفق شروط الميدلوير:
  // 1. أول مرة يفتح التطبيق -> AppRoutes.splash
  // 2. إذا لم يكن أول مرة:
  //    - إذا التوكن فارغ -> AppRoutes.login
  //    - إذا التوكن شغال وغير منتهي -> AppRoutes.mainNavigation (الهوم)
  //    - إذا التوكن غير شغال أو منتهي الصلاحية -> AppRoutes.login
  final initialRoute = AuthMiddleware.determineInitialRoute(storageService);

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storageService),
      ],
      child: AttendixApp(initialRoute: initialRoute),
    ),
  );
}

class AttendixApp extends StatelessWidget {
  final String initialRoute;

  const AttendixApp({
    super.key,
    required this.initialRoute,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'بصمتي - Attendix',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('ar'),
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: initialRoute,
      onGenerateInitialRoutes: (route) => [
        AppRouter.onGenerateRoute(RouteSettings(name: route)),
      ],
      onGenerateRoute: AppRouter.onGenerateRoute,
      navigatorObservers: [AppRouteObserver()],
    );
  }
}
