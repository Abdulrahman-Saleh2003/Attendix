import '../../models/user_model.dart';
import '../../routes/app_routes.dart';
import '../services/storage_service.dart';

/// ميدلوير مركزي لإدارة الصلاحيات وحماية المسارات وتحديد نقطة الانطلاق الأولى للتطبيق
class AuthMiddleware {
  // المسارات العامة المتاحة دون تسجيل الدخول
  static const List<String> publicRoutes = [
    AppRoutes.splash,
    AppRoutes.login,
    AppRoutes.register,
  ];

  // مسارات السوبر أدمن فقط
  static const List<String> superAdminOnlyRoutes = [
    AppRoutes.superAdminAdmins,
    AppRoutes.superAdminAudit,
  ];

  // مسارات مدير المنشأة والمعاون
  static const List<String> adminRoutes = [
    AppRoutes.adminDashboard,
    AppRoutes.adminJoinRequests,
    AppRoutes.adminEmployees,
  ];

  /// تحديد مسار الانطلاق المناسب للتطبيق (initialRoute) بناءً على حالة فتح التطبيق وصلاحية التوكن
  /// 1. أول مرة يفتح التطبيق -> AppRoutes.splash
  /// 2. إذا لم يكن أول مرة:
  ///    - إذا كان التوكن فارغاً -> AppRoutes.login
  ///    - إذا كان التوكن شغالاً وغير منتهٍ -> AppRoutes.mainNavigation (أو شاشة الاعتماد المناسبة)
  ///    - إذا كان التوكن غير شغال أو منتهي الصلاحية -> AppRoutes.login
  static String determineInitialRoute(StorageService storage) {
    // 1. إذا كان التطبيق يُفتح لأول مرة
    if (!storage.hasOpenedBefore) {
      return AppRoutes.splash;
    }

    // 2. إذا كان التوكن فارغاً
    if (!storage.hasToken) {
      return AppRoutes.login;
    }

    // 3. إذا كان التوكن منتهي الصلاحية بالكامل (الوصول والتجديد معاً)
    if (!storage.isAuthenticated) {
      // تنظيف الجلسة المنتهية لضمان الأمان
      storage.clearAuth();
      return AppRoutes.login;
    }

    // 4. إذا كان التوكن شغالاً وليس منتهياً
    final userData = storage.user;
    if (userData != null) {
      try {
        final user = UserModel.fromJson(userData);
        return resolvePostLoginRoute(user);
      } catch (_) {
        return AppRoutes.mainNavigation;
      }
    }

    return AppRoutes.mainNavigation;
  }

  /// التحقق من المسار المستهدف وإرجاع مسار بديل في حال عدم توفر الصلاحية
  /// يعيد null إذا كان الانتقال مسموحاً
  static String? guardRoute({
    required String? targetRoute,
    required UserModel? user,
    required bool isAuthenticated,
  }) {
    if (targetRoute == null) return null;

    // 1. إذا كان المسار عاماً ومتاحاً للجميع
    if (publicRoutes.contains(targetRoute)) {
      // إذا كان مسجل دخول وحاول الرجوع إلى شاشة الدخول أو التسجيل
      if (isAuthenticated && user != null && (targetRoute == AppRoutes.login || targetRoute == AppRoutes.register)) {
        return resolvePostLoginRoute(user);
      }
      return null;
    }

    // 2. إذا لم يكن مسجل الدخول وحاول الوصول لمسار محمي
    if (!isAuthenticated || user == null) {
      return AppRoutes.login;
    }

    // 3. التحقق من حالة الموظف واختيار المنشأة وحالة الاعتماد
    if (user.isEmployee) {
      if (user.organizationId == null) {
        if (user.hasPendingJoinRequest) {
          if (targetRoute != AppRoutes.joinStatus) {
            return AppRoutes.joinStatus;
          }
        } else if (targetRoute != AppRoutes.chooseOrganization) {
          return AppRoutes.chooseOrganization;
        }
      } else if (user.isPending || user.isRejected) {
        if (targetRoute != AppRoutes.joinStatus) {
          return AppRoutes.joinStatus;
        }
      }
    }

    // 4. التحقق من حالة المدير إذا كان بانتظار موافقة السوبر أدمن أو مرفوضاً
    if (user.role == 'ADMIN') {
      if (user.isPending || user.isRejected) {
        if (targetRoute != AppRoutes.joinStatus) {
          return AppRoutes.joinStatus;
        }
      }
    }

    // 5. حماية مسارات السوبر أدمن
    if (superAdminOnlyRoutes.contains(targetRoute) && !user.isSuperAdmin) {
      return AppRoutes.mainNavigation;
    }

    // 6. حماية مسارات المدير
    if (adminRoutes.contains(targetRoute) && !(user.role == 'ADMIN' || user.isDeputy || user.isSuperAdmin)) {
      return AppRoutes.mainNavigation;
    }

    return null;
  }

  /// تحديد الواجهة المناسبة بعد تسجيل الدخول أو بعد سبلاش سكرين
  static String resolvePostLoginRoute(UserModel user) {
    if (user.isSuperAdmin) {
      return AppRoutes.mainNavigation;
    }

    // للمدير: التحقق من اعتماد السوبر أدمن
    if (user.role == 'ADMIN') {
      if (user.isPending || user.isRejected) {
        return AppRoutes.joinStatus;
      }
      return AppRoutes.mainNavigation;
    }

    // للموظف: التحقق من المنشأة وحالة اعتماد الأدمن
    if (user.isEmployee) {
      if (user.organizationId == null) {
        if (user.hasPendingJoinRequest) {
          return AppRoutes.joinStatus;
        }
        return AppRoutes.chooseOrganization;
      }
      if (user.isPending || user.isRejected) {
        return AppRoutes.joinStatus;
      }
      return AppRoutes.mainNavigation;
    }

    return AppRoutes.mainNavigation;
  }
}
