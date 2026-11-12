import 'package:flutter/material.dart';

/// كلاس احترافي وذكي لإدارة الأبعاد والقياسات وجعل الواجهات ريسبونسف (Responsive)
/// تتكيف بسلاسة مع جميع مقاسات الهواتف والشاشات المختلفة.
class AppSize {
  // الأبعاد المعيارية لتصميم الجوال الأساسي (Standard Mobile Baseline)
  static const double baseWidth = 390.0;
  static const double baseHeight = 844.0;

  // أبعاد الشاشة الحالية
  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;
  static double height(BuildContext context) => MediaQuery.sizeOf(context).height;

  // نسبة مئوية من عرض وارتفاع الشاشة (0.0 إلى 1.0)
  static double wp(BuildContext context, double percentage) => width(context) * percentage;
  static double hp(BuildContext context, double percentage) => height(context) * percentage;

  // القياس المتكيف التناسبي للعرض (Scaled Width)
  static double scaleWidth(BuildContext context, double size) {
    final scale = width(context) / baseWidth;
    return size * scale.clamp(0.85, 1.4);
  }

  // القياس المتكيف التناسبي للارتفاع (Scaled Height)
  static double scaleHeight(BuildContext context, double size) {
    final scale = height(context) / baseHeight;
    return size * scale.clamp(0.85, 1.3);
  }

  // حجم الخطوط المتكيف مع حماية من الصغر الشديد أو الكبر المفرط (Clamped Font Size)
  static double scaleFont(BuildContext context, double fontSize) {
    final scale = width(context) / baseWidth;
    return (fontSize * scale).clamp(fontSize * 0.85, fontSize * 1.25);
  }

  // فحص نوع وحجم الشاشة (Breakpoints)
  static bool isSmallPhone(BuildContext context) => width(context) < 360;
  static bool isMobile(BuildContext context) => width(context) < 600;
  static bool isTablet(BuildContext context) => width(context) >= 600 && width(context) < 1024;
  static bool isDesktop(BuildContext context) => width(context) >= 1024;

  // اختيار القيمة تلقائياً حسب حجم الشاشة
  static T responsive<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop(context) && desktop != null) return desktop;
    if (isTablet(context) && tablet != null) return tablet;
    return mobile;
  }

  // هوامش متكيفة مع حجم الشاشة
  static EdgeInsets screenPadding(BuildContext context) {
    final horizontal = responsive<double>(context, mobile: 20, tablet: 32, desktop: 48);
    final vertical = responsive<double>(context, mobile: 16, tablet: 24, desktop: 32);
    return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
  }
}

/// ملحق (Extension) ذكي على BuildContext للوصول المباشر والفوري للأبعاد من أي ويدجت
extension ResponsiveContext on BuildContext {
  // أبعاد الشاشة
  double get screenWidth => AppSize.width(this);
  double get screenHeight => AppSize.height(this);

  // نسب مئوية: context.wp(0.5) يعني 50% من عرض الشاشة
  double wp(double percentage) => AppSize.wp(this, percentage);
  double hp(double percentage) => AppSize.hp(this, percentage);

  // قياسات متكيفة تناسبية: context.w(20), context.h(40), context.sp(16)
  double w(double size) => AppSize.scaleWidth(this, size);
  double h(double size) => AppSize.scaleHeight(this, size);
  double sp(double fontSize) => AppSize.scaleFont(this, fontSize);

  // فحص الشاشات
  bool get isSmallPhone => AppSize.isSmallPhone(this);
  bool get isMobile => AppSize.isMobile(this);
  bool get isTablet => AppSize.isTablet(this);
  bool get isDesktop => AppSize.isDesktop(this);

  // مسافات رأسية وأفقية متكيفة: context.gapH(16), context.gapW(12)
  Widget gapH(double height) => SizedBox(height: h(height));
  Widget gapW(double width) => SizedBox(width: w(width));

  // الهامش المعياري المتكيف
  EdgeInsets get screenPadding => AppSize.screenPadding(this);

  // قيمة متكيفة تلقائياً
  T responsive<T>({required T mobile, T? tablet, T? desktop}) =>
      AppSize.responsive(this, mobile: mobile, tablet: tablet, desktop: desktop);
}

/// ويدجت تغليف لحماية الواجهات من التمدد المفرط على التابلت والشاشات الكبيرة.
///
/// يستخدم [Align] بدلاً من [Center] حتى يحترم قيود الارتفاع الواردة (tight height)
/// ويمنع crash الـ h=0.0 الذي يحدث عند وضعه داخل body/IndexedStack.
class ResponsiveWrapper extends StatelessWidget {
  final Widget child;
  final double maxContentWidth;

  const ResponsiveWrapper({
    super.key,
    required this.child,
    this.maxContentWidth = 600.0,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth),
        child: child,
      ),
    );
  }
}
