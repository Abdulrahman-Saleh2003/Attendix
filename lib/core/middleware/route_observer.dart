import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// مراقب مسارات التطبيق لتسجيل التحركات وحماية التدفق البرمجي
class AppRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (kDebugMode) {
      debugPrint('[Navigator] Push -> ${route.settings.name} (from: ${previousRoute?.settings.name})');
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (kDebugMode) {
      debugPrint('[Navigator] Replace -> ${newRoute?.settings.name} (old: ${oldRoute?.settings.name})');
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (kDebugMode) {
      debugPrint('[Navigator] Pop <- ${route.settings.name} (back to: ${previousRoute?.settings.name})');
    }
  }
}
