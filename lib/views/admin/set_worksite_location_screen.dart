import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/geocoding_service.dart';
import '../../core/services/location_service.dart';
import '../../core/size.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class SetWorksiteLocationScreen extends ConsumerStatefulWidget {
  const SetWorksiteLocationScreen({super.key});

  @override
  ConsumerState<SetWorksiteLocationScreen> createState() => _SetWorksiteLocationScreenState();
}

class _SetWorksiteLocationScreenState extends ConsumerState<SetWorksiteLocationScreen> {
  final _nameController = TextEditingController(text: 'المقر الرئيسي - مبنى الإدارة');
  final _latController = TextEditingController(text: '24.7136');
  final _lngController = TextEditingController(text: '46.6753');

  double _radiusInMeters = 100.0;
  bool _isLocating = false;
  String? _statusMessage;
  bool _isSaved = false;
  String? _detectedAddress;
  bool _isResolvingAddress = false;

  @override
  void initState() {
    super.initState();
    _loadSavedLocation();
    Future.microtask(() async {
      await ref.read(adminProvider.notifier).fetchWorksiteLocation();
      if (mounted) _loadSavedLocation();
    });
  }

  void _loadSavedLocation() {
    final storage = ref.read(storageServiceProvider);
    final savedName = storage.prefs.getString('worksite_name');
    final savedLat = storage.prefs.getDouble('worksite_lat');
    final savedLng = storage.prefs.getDouble('worksite_lng');
    final savedRadius = storage.prefs.getDouble('worksite_radius');
    final savedAddress = storage.prefs.getString('worksite_address');

    if (savedName != null) _nameController.text = savedName;
    if (savedLat != null) _latController.text = savedLat.toStringAsFixed(6);
    if (savedLng != null) _lngController.text = savedLng.toStringAsFixed(6);
    if (savedRadius != null) _radiusInMeters = savedRadius;
    if (savedAddress != null) {
      _detectedAddress = savedAddress;
    } else if (savedLat != null && savedLng != null) {
      _resolveAddress(savedLat, savedLng);
    }
  }

  /// تحويل إحداثيات GPS إلى عنوان جغرافي مقروء بالعربية
  Future<void> _resolveAddress(double lat, double lng) async {
    setState(() => _isResolvingAddress = true);
    try {
      final address = await GeocodingService.getAddressFromCoordinates(
        latitude: lat,
        longitude: lng,
      );
      if (mounted) {
        setState(() {
          _detectedAddress = address;
          _isResolvingAddress = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isResolvingAddress = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  // التقاط الإحداثيات الحالية عبر GPS الهاتف
  Future<void> _fetchCurrentGPS() async {
    setState(() {
      _isLocating = true;
      _statusMessage = 'جاري الاتصال بالأقمار الصناعية والتقاط إحداثيات GPS الدقيقة...';
    });

    final locationService = LocationService();
    final result = await locationService.getCurrentLocation();

    if (!mounted) return;

    setState(() {
      _isLocating = false;
    });

    if (result.isSuccess) {
      setState(() {
        _latController.text = result.latitude.toStringAsFixed(6);
        _lngController.text = result.longitude.toStringAsFixed(6);
        _statusMessage = 'تم التقاط إحداثيات موقعك بنجاح! دقة الإشارة: ±${result.accuracy.toStringAsFixed(1)} متر.';
      });

      // جلب اسم المكان باللغة العربية فور التقاط الإشارة
      _resolveAddress(result.latitude, result.longitude);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تثبيت إحداثيات موقعك بدقة ±${result.accuracy.toStringAsFixed(1)}م'),
          backgroundColor: AppColors.checkinEmerald,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      setState(() {
        _statusMessage = result.error;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'تعذر تحديد الموقع'),
          backgroundColor: AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // حفظ الموقع
  Future<void> _saveLocation() async {
    final lat = double.tryParse(_latController.text.trim());
    final lng = double.tryParse(_lngController.text.trim());

    if (lat == null || lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى التأكد من إدخال إحداثيات صحيحة'),
          backgroundColor: AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final storage = ref.read(storageServiceProvider);
    await storage.prefs.setString('worksite_name', _nameController.text.trim());
    await storage.prefs.setDouble('worksite_lat', lat);
    await storage.prefs.setDouble('worksite_lng', lng);
    await storage.prefs.setDouble('worksite_radius', _radiusInMeters);
    if (_detectedAddress != null) {
      await storage.prefs.setString('worksite_address', _detectedAddress!);
    }

    // مزامنة مع السيرفر
    final synced = await ref.read(adminProvider.notifier).saveWorksiteLocation(
          name: _nameController.text.trim(),
          lat: lat,
          lng: lng,
          radius: _radiusInMeters,
        );

    if (!mounted) return;

    if (!synced) {
      final adminState = ref.read(adminProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(adminState.errorMessage ?? 'تم الحفظ محلياً، لكن تعذر تحديث الموقع على السيرفر.'),
          backgroundColor: AppColors.amberWarning,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    setState(() => _isSaved = true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم اعتماد وحفظ الموقع الجغرافي للمنشأة بنجاح ✅'),
        backgroundColor: AppColors.checkinEmerald,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 3),
      ),
    );

    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'تحديد الموقع الجغرافي للمنشأة',
          style: TextStyle(fontSize: context.sp(17), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        automaticallyImplyLeading: Navigator.of(context).canPop(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(16)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // بطاقة الرادار التوضيحية
                  _buildRadarCard(context),

                  context.gapH(16),

                  // زر التقاط الـ GPS التلقائي
                  CustomButton(
                    text: _isLocating ? 'جاري التقاط الإشارة...' : 'التقاط موقعي الحالي بالـ GPS',
                    icon: Icons.my_location_rounded,
                    backgroundColor: AppColors.brandNavy,
                    isLoading: _isLocating,
                    onPressed: _fetchCurrentGPS,
                  ),

                  if (_statusMessage != null) ...[
                    context.gapH(10),
                    Container(
                      padding: EdgeInsets.all(context.w(12)),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        _statusMessage!,
                        style: TextStyle(fontSize: context.sp(12), color: AppColors.textSecondary, height: 1.4),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],

                  context.gapH(18),

                  // تفاصيل الموقع
                  Container(
                    padding: EdgeInsets.all(context.w(18)),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'بيانات موقع العمل المعتمد',
                          style: TextStyle(
                            fontSize: context.sp(15),
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        context.gapH(14),

                        // اسم الموقع
                        CustomTextField(
                          controller: _nameController,
                          label: 'اسم الموقع / الفرع',
                          hint: 'مثال: المقر الرئيسي - الرياض',
                          prefixIcon: Icons.apartment_rounded,
                        ),

                        context.gapH(14),

                        // خط العرض وخط الطول
                        Row(
                          children: [
                            Expanded(
                              child: CustomTextField(
                                controller: _latController,
                                label: 'خط العرض (Lat)',
                                hint: '24.7136',
                                prefixIcon: Icons.explore_rounded,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              ),
                            ),
                            context.gapW(12),
                            Expanded(
                              child: CustomTextField(
                                controller: _lngController,
                                label: 'خط الطول (Lng)',
                                hint: '46.6753',
                                prefixIcon: Icons.explore_outlined,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              ),
                            ),
                          ],
                        ),

                        // بطاقة العنوان الفعلي المكتشف باللغة العربية
                        if (_isResolvingAddress || _detectedAddress != null) ...[
                          context.gapH(14),
                          Container(
                            padding: EdgeInsets.all(context.w(12)),
                            decoration: BoxDecoration(
                              color: AppColors.brandNavy.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.brandNavy.withValues(alpha: 0.15)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.location_on_rounded, color: AppColors.brandNavy, size: 22),
                                context.gapW(8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'العنوان الجغرافي الفعلي (الشارع والمدينة):',
                                        style: TextStyle(
                                          fontSize: context.sp(12),
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.brandNavy,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      if (_isResolvingAddress)
                                        Row(
                                          children: [
                                            const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(strokeWidth: 2),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'جاري استخراج اسم الحي والشارع والمدينة...',
                                              style: TextStyle(fontSize: context.sp(11.5), color: AppColors.textMuted),
                                            ),
                                          ],
                                        )
                                      else
                                        Text(
                                          _detectedAddress ?? '',
                                          style: TextStyle(
                                            fontSize: context.sp(12.5),
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                            height: 1.4,
                                          ),
                                        ),
                                      if (_detectedAddress != null && !_isResolvingAddress) ...[
                                        const SizedBox(height: 8),
                                        InkWell(
                                          onTap: () {
                                            setState(() {
                                              _nameController.text = _detectedAddress!;
                                            });
                                          },
                                          child: Text(
                                            '👈 تعيين هذا العنوان كاسم رسمي للمقر',
                                            style: TextStyle(
                                              fontSize: context.sp(11.5),
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                              decoration: TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  context.gapH(16),

                  // تحديد نطاق السماح (Geofence Radius)
                  Container(
                    padding: EdgeInsets.all(context.w(18)),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'نطاق السماح لتسجيل البصمة',
                              style: TextStyle(
                                fontSize: context.sp(14.5),
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: context.w(10), vertical: context.h(4)),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${_radiusInMeters.toInt()} متر',
                                style: TextStyle(
                                  fontSize: context.sp(13),
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        context.gapH(8),
                        Text(
                          'المسافة القصوى المسموح بها للموظف لفتح البصمة حول نقطة العمل:',
                          style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted),
                        ),
                        context.gapH(12),

                        // خيارات سريعة للأمتار
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [50.0, 100.0, 150.0, 200.0, 300.0, 500.0].map((meters) {
                            final isSelected = _radiusInMeters == meters;
                            return ChoiceChip(
                              label: Text('$metersم'),
                              selected: isSelected,
                              selectedColor: AppColors.brandNavy,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: context.sp(12),
                              ),
                              onSelected: (_) {
                                setState(() => _radiusInMeters = meters);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  context.gapH(24),

                  // زر الحفظ النهائي
                  CustomButton(
                    text: _isSaved ? 'تم حفظ الموقع بنجاح' : 'حفظ واعتماد الموقع الجغرافي',
                    icon: Icons.check_circle_outline_rounded,
                    backgroundColor: AppColors.checkinEmerald,
                    onPressed: _saveLocation,
                  ),

                  context.gapH(16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRadarCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.w(20)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.brandNavy, Color(0xFF0F3B82)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // رسمة رادار / حلقة النطاق الجغرافي
          Container(
            width: context.w(100).clamp(80.0, 110.0),
            height: context.w(100).clamp(80.0, 110.0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 2),
            ),
            child: Center(
              child: Container(
                width: context.w(70).clamp(55.0, 80.0),
                height: context.w(70).clamp(55.0, 80.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.skyInteractive.withValues(alpha: 0.2),
                  border: Border.all(color: AppColors.skyInteractive, width: 2),
                ),
                child: Center(
                  child: Container(
                    width: context.w(22).clamp(18.0, 26.0),
                    height: context.w(22).clamp(18.0, 26.0),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.checkoutRose,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          context.gapH(14),
          Text(
            'سياج الحضور الذكي (GPS Geofence)',
            style: TextStyle(
              fontSize: context.sp(16),
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          context.gapH(4),
          Text(
            'يقوم التطبيق بالتحقق آلياً من تواجد هاتف الموظف ضمن هذا النطاق قبل قبول أي بصمة حضور أو انصراف.',
            style: TextStyle(
              fontSize: context.sp(12),
              color: Colors.white70,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
