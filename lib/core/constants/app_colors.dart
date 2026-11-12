import 'package:flutter/material.dart';

class AppColors {
  // الألوان الأساسية المتطابقة مع تصاميم Figma & Stitch
  static const Color brandNavy = Color(0xFF1E40AF);       // أزرق بحري أساسي
  static const Color brandNavyDark = Color(0xFF0F172A);   // كحلي داكن
  static const Color skyInteractive = Color(0xFF38BDF8);  // أزرق سماوي تفاعلي
  static const Color secondary = Color(0xFF2563EB);       // أزرق ثانوي

  // اختصارات وتسميات معيارية متوافقة
  static const Color primary = brandNavy;
  static const Color primaryLight = skyInteractive;
  static const Color accentGold = Color(0xFFD97706);
  static const Color cardBorder = Color(0xFFE2E8F0);

  // ألوان الحالات والعمليات
  static const Color checkinEmerald = Color(0xFF10B981);  // أخضر حضور / نجاح
  static const Color checkoutRose = Color(0xFFEF4444);    // أحمر انصراف / رفض
  static const Color amberWarning = Color(0xFFF59E0B);    // برتقالي تأخير / معلق
  static const Color infoBlue = Color(0xFF0284C7);        // أزرق معلوماتي

  // ألوان الخلفيات والأسطح
  static const Color background = Color(0xFFF8FAFC);      // خلفية التطبيق العامة
  static const Color surface = Color(0xFFFFFFFF);         // كروت وبطاقات بيضاء
  static const Color surfaceContainer = Color(0xFFF1F5F9); // خلفيات رمادية خفيفة
  static const Color surfaceContainerLow = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE2E8F0);          // حواف وإطارات
  static const Color divider = Color(0xFFCBD5E1);

  // ألوان النصوص
  static const Color textPrimary = Color(0xFF0F172A);     // نص رئيسي داكن
  static const Color textSecondary = Color(0xFF475569);   // نص ثانوي
  static const Color textMuted = Color(0xFF64748B);       // نص توضيحي باهت
  static const Color textOnPrimary = Color(0xFFFFFFFF);   // نص أبيض على الأزرار الداكنة
}
