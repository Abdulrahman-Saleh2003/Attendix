import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../controllers/attendance/attendance_provider.dart';
import '../../controllers/auth/auth_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/geocoding_service.dart';
import '../../core/services/location_service.dart';
import '../../core/size.dart';

class PunchAttendanceScreen extends ConsumerStatefulWidget {
  const PunchAttendanceScreen({super.key});

  @override
  ConsumerState<PunchAttendanceScreen> createState() => _PunchAttendanceScreenState();
}

class _PunchAttendanceScreenState extends ConsumerState<PunchAttendanceScreen> {
  late Timer _clockTimer;
  String _currentTime = '';

  // حالة مشاركة ورصد الموقع المباشر
  bool _isLocationSharingEnabled = true;
  bool _isLocating = false;
  double? _currentAccuracy;
  double? _distanceToWorksite;
  bool _isInsideWorksite = true;
  String? _detectedLocationName;
  bool _isResolvingAddress = false;

  // إحداثيات موقع العمل المعتمد للمنشأة
  double _worksiteLat = 24.7136;
  double _worksiteLng = 46.6753;
  double _worksiteRadius = 100.0;
  String _worksiteName = 'المقر الرئيسي';

  @override
  void initState() {
    super.initState();
    _updateClock();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _updateClock());
    Future.microtask(() async {
      _loadWorksiteSettings();
      await ref.read(adminProvider.notifier).fetchWorksiteLocation();
      if (mounted) _loadWorksiteSettings();
      await _fetchLiveLocation();
      if (mounted) {
        ref.read(attendanceProvider.notifier).syncOfflineRecords();
      }
    });
  }

  void _updateClock() {
    if (!mounted) return;
    final now = DateTime.now();
    setState(() {
      _currentTime = DateFormat('hh:mm:ss a', 'ar').format(now);
    });
  }

  void _loadWorksiteSettings() {
    final storage = ref.read(storageServiceProvider);
    final savedName = storage.prefs.getString('worksite_name');
    final savedLat = storage.prefs.getDouble('worksite_lat');
    final savedLng = storage.prefs.getDouble('worksite_lng');
    final savedRadius = storage.prefs.getDouble('worksite_radius');

    if (savedName != null) _worksiteName = savedName;
    if (savedLat != null) _worksiteLat = savedLat;
    if (savedLng != null) _worksiteLng = savedLng;
    if (savedRadius != null) _worksiteRadius = savedRadius;
  }

  // التقاط الموقع الجغرافي المباشر للموظف وحساب المسافة
  Future<void> _fetchLiveLocation() async {
    if (!_isLocationSharingEnabled) return;

    setState(() => _isLocating = true);

    try {
      final locService = LocationService();
      final result = await locService.getCurrentLocation();

      if (!mounted) return;

      if (result.isSuccess) {
        final distance = Geolocator.distanceBetween(
          result.latitude,
          result.longitude,
          _worksiteLat,
          _worksiteLng,
        );

        final inside = distance <= _worksiteRadius;

        setState(() {
          _isLocating = false;
          _currentAccuracy = result.accuracy;
          _distanceToWorksite = distance;
          _isInsideWorksite = inside;
        });

        // استخراج العنوان واسم المكان بدقة (سواء داخل الشركة أو في شارع/حي خارجها)
        _resolveLiveAddress(result.latitude, result.longitude, inside);
      } else {
        setState(() => _isLocating = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  /// التعرف على العنوان الجغرافي الحالي للموظف بالعربية
  Future<void> _resolveLiveAddress(double lat, double lng, bool isInside) async {
    setState(() => _isResolvingAddress = true);
    try {
      final addr = await GeocodingService.getAddressFromCoordinates(
        latitude: lat,
        longitude: lng,
        worksiteLat: _worksiteLat,
        worksiteLng: _worksiteLng,
        worksiteRadius: _worksiteRadius,
        worksiteName: _worksiteName,
      );
      if (mounted) {
        setState(() {
          _detectedLocationName = addr;
          _isResolvingAddress = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isResolvingAddress = false);
    }
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  Future<void> _handlePunch(String eventType) async {
    // التأكد من تفعيل مشاركة الموقع
    if (!_isLocationSharingEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى تفعيل زر مشاركة الموقع المباشر أولاً ليتمكن النظام من توثيق حركتك.'),
          backgroundColor: AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // جلب أحدث إحداثيات موقع حيّة
    await _fetchLiveLocation();
    if (!mounted) return;

    final attendanceNotifier = ref.read(attendanceProvider.notifier);
    final success = await attendanceNotifier.punchAttendance(eventType: eventType);

    if (!mounted) return;

    final isOutside = (_distanceToWorksite != null && _distanceToWorksite! > _worksiteRadius);
    final distanceText = _distanceToWorksite != null
        ? (_distanceToWorksite! > 1000
            ? '${(_distanceToWorksite! / 1000).toStringAsFixed(1)} كم'
            : '${_distanceToWorksite!.round()} متر')
        : 'خارج النطاق';

    if (success) {
      final attendanceState = ref.read(attendanceProvider);
      final isOfflinePunch = attendanceState.lastEvent?.isPendingSync == true;

      if (isOfflinePunch) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            icon: const Icon(Icons.wifi_off_rounded, color: AppColors.brandNavy, size: 48),
            title: const Text('تم تسجيل البصمة بنجاح (وضع أوفلاين) 📴', textAlign: TextAlign.center),
            content: Text(
              'تم حفظ حركة (${eventType == 'CHECK_IN' ? 'الحضور' : 'الانصراف'}) محلياً على هاتفك بدقة، مع توثيق البصمة وإحداثيات GPS.\n\nسيقوم التطبيق بمزامنتها تلقائياً مع السيرفر فور توفر الإنترنت دون الحاجة لأي تدخل منك ✅',
              style: TextStyle(fontSize: context.sp(13), height: 1.5),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandNavy,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('حسناً، فهمت', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      } else if (isOutside) {
        // تنبيه بأن الحركة مسجلة بلون أحمر وغير محسوبة للتدقيق
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            icon: const Icon(Icons.warning_amber_rounded, color: AppColors.checkoutRose, size: 48),
            title: const Text('تم رصدك خارج نطاق مقر العمل ⚠️'),
            content: Text(
              'تم إرسال طلب الحضور بنجاح.\n\n📍 مكان التسجيل الحالي: ${_detectedLocationName ?? "خارج النطاق"}\n📏 المسافة عن المقر: $distanceText من $_worksiteName.\n\nسيظهر طلبك باللون الأحمر كـ "غير محسوب" لدى الإدارة لمراجعته وتدقيقه.',
              style: TextStyle(fontSize: context.sp(13), height: 1.5),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.brandNavy),
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('حسناً، فهمت', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم تسجيل ${eventType == 'CHECK_IN' ? 'حضورك' : 'انصرافك'} في "${_detectedLocationName ?? _worksiteName}" واحتسابه نظامياً بنجاح ✅'),
            backgroundColor: AppColors.checkinEmerald,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      final attendanceState = ref.read(attendanceProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(attendanceState.errorMessage ?? 'فشل تسجيل الحركة، يرجى المحاولة ثانية.'),
          backgroundColor: AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final attendanceState = ref.watch(attendanceProvider);
    final todayStr = DateFormat('EEEE، d MMMM yyyy', 'ar').format(DateTime.now());
    final buttonSize = context.w(190).clamp(160.0, 220.0);

    final distanceM = _distanceToWorksite?.round() ?? 0;
    final distanceText = distanceM > 1000 ? '${(distanceM / 1000).toStringAsFixed(1)} كم' : '$distanceM متر';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveWrapper(
          child: SingleChildScrollView(
            padding: context.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // بانر التزامن التلقائي لحركات الأوفلاين إن وجدت
                if (attendanceState.pendingOfflineCount > 0) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: EdgeInsets.symmetric(horizontal: context.w(14), vertical: context.h(10)),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(context.w(16)),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_upload_rounded, color: Color(0xFF2563EB), size: 26),
                        context.gapW(10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'لديك (${attendanceState.pendingOfflineCount}) حركات مسجلة دون إنترنت 📴',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: context.sp(12.5),
                                  color: const Color(0xFF1E3A8A),
                                ),
                              ),
                              context.gapH(2),
                              Text(
                                'محفوظة محلياً وسيتم مزامنتها تلقائياً مع السيرفر',
                                style: TextStyle(
                                  fontSize: context.sp(11),
                                  color: const Color(0xFF3B82F6),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: attendanceState.isSyncingOffline
                              ? null
                              : () => ref.read(attendanceProvider.notifier).syncOfflineRecords(),
                          child: attendanceState.isSyncingOffline
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('مزامنة الآن', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],

                // كارت الترحيب وساعة الخادم الحية
                Container(
                  padding: EdgeInsets.all(context.w(18)),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(context.w(20)),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'مرحباً، ${user?.fullName ?? "الموظف"} 👋',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: context.sp(17),
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                context.gapH(4),
                                Text(
                                  'الرقم الوظيفي: ${user?.employeeCode ?? user?.organizationCode ?? user?.email ?? ""}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: context.sp(11.5), color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          context.gapW(8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.checkinEmerald.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              children: [
                                CircleAvatar(radius: 4, backgroundColor: AppColors.checkinEmerald),
                                SizedBox(width: 6),
                                Text(
                                  'متصل بالنظام',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.checkinEmerald,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24, color: AppColors.border),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.secondary),
                              const SizedBox(width: 6),
                              Text(
                                todayStr,
                                style: TextStyle(fontSize: context.sp(12), color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                          Text(
                            _currentTime,
                            style: TextStyle(
                              fontSize: context.sp(15),
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandNavy,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                context.gapH(16),

                // بطاقة مشاركة الموقع الجغرافي المباشر (Live GPS Tracking Card)
                Container(
                  padding: EdgeInsets.all(context.w(16)),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(context.w(18)),
                    border: Border.all(
                      color: !_isLocationSharingEnabled
                          ? AppColors.border
                          : (_isInsideWorksite ? AppColors.checkinEmerald.withValues(alpha: 0.5) : AppColors.checkoutRose),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.my_location_rounded,
                                color: _isLocationSharingEnabled ? AppColors.primary : AppColors.textMuted,
                                size: context.w(20),
                              ),
                              context.gapW(8),
                              Text(
                                'مشاركة الموقع المباشر (GPS)',
                                style: TextStyle(
                                  fontSize: context.sp(13.5),
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          Switch.adaptive(
                            value: _isLocationSharingEnabled,
                            activeThumbColor: AppColors.checkinEmerald,
                            onChanged: (val) {
                              setState(() => _isLocationSharingEnabled = val);
                              if (val) _fetchLiveLocation();
                            },
                          ),
                        ],
                      ),

                      if (_isLocationSharingEnabled) ...[
                        const Divider(height: 16, color: AppColors.border),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _isInsideWorksite
                                    ? AppColors.checkinEmerald.withValues(alpha: 0.1)
                                    : AppColors.checkoutRose.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isInsideWorksite ? Icons.check_circle_rounded : Icons.warning_rounded,
                                size: 18,
                                color: _isInsideWorksite ? AppColors.checkinEmerald : AppColors.checkoutRose,
                              ),
                            ),
                            context.gapW(10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isLocating
                                        ? 'جاري التقاط إشارة الـ GPS الدقيقة...'
                                        : (_isInsideWorksite
                                            ? 'داخل مقر العمل · الحضور محسوب نظامياً ✅'
                                            : 'خارج نطاق العمل (يبعد $distanceText) ⚠️'),
                                    style: TextStyle(
                                      fontSize: context.sp(12.5),
                                      fontWeight: FontWeight.w700,
                                      color: _isInsideWorksite ? AppColors.checkinEmerald : AppColors.checkoutRose,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _isInsideWorksite
                                        ? 'مقر: $_worksiteName (دقة الإشارة: ±${_currentAccuracy?.round() ?? 10}م)'
                                        : 'سيتم إرسال الحركة باللون الأحمر كـ "غير محسوب" للتدقيق',
                                    style: TextStyle(fontSize: context.sp(11), color: AppColors.textMuted),
                                  ),
                                  if (_detectedLocationName != null || _isResolvingAddress) ...[
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.place_rounded,
                                          size: 13,
                                          color: _isInsideWorksite ? AppColors.checkinEmerald : AppColors.checkoutRose,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            _isResolvingAddress
                                                ? 'جاري التحقق من اسم المكان...'
                                                : 'الموقع: $_detectedLocationName',
                                            style: TextStyle(
                                              fontSize: context.sp(11),
                                              fontWeight: FontWeight.w600,
                                              color: _isInsideWorksite ? AppColors.brandNavy : AppColors.checkoutRose,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              icon: _isLocating
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.refresh_rounded, size: 20, color: AppColors.primary),
                              tooltip: 'تحديث الموقع الآن',
                              onPressed: _isLocating ? null : _fetchLiveLocation,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                context.gapH(32),

                // زر التبصيم التفاعلي الضخم (Interactive Pulse Button)
                Center(
                  child: GestureDetector(
                    onTap: attendanceState.isPunching
                        ? null
                        : () => _handlePunch('CHECK_IN'),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: buttonSize,
                      height: buttonSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            _isInsideWorksite ? const Color(0xFF2563EB) : const Color(0xFFDC2626),
                            _isInsideWorksite ? AppColors.brandNavy : const Color(0xFF991B1B),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (_isInsideWorksite ? AppColors.brandNavy : AppColors.checkoutRose).withValues(alpha: 0.35),
                            blurRadius: 30,
                            spreadRadius: 8,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Center(
                        child: attendanceState.isPunching
                            ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 3)
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.fingerprint, size: context.w(60), color: Colors.white),
                                  context.gapH(8),
                                  Text(
                                    'تسجيل حضور',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: context.sp(17),
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _isInsideWorksite ? 'CHECK IN' : 'خارج النطاق',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: context.sp(11),
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
                context.gapH(32),

                // أزرار العمليات الإضافية (انصراف، خروج مؤقت)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: attendanceState.isPunching ? null : () => _handlePunch('CHECK_OUT'),
                        icon: const Icon(Icons.logout, size: 18, color: AppColors.checkoutRose),
                        label: Text('تسجيل انصراف', style: TextStyle(color: AppColors.checkoutRose, fontSize: context.sp(13), fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.checkoutRose),
                          padding: EdgeInsets.symmetric(vertical: context.h(13)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    context.gapW(12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: attendanceState.isPunching ? null : () => _handlePunch('BREAK_OUT'),
                        icon: const Icon(Icons.coffee_outlined, size: 18, color: AppColors.amberWarning),
                        label: Text('استراحة مؤقتة', style: TextStyle(color: AppColors.amberWarning, fontSize: context.sp(13), fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.amberWarning),
                          padding: EdgeInsets.symmetric(vertical: context.h(13)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
    );
  }
}
