import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/pdf_export_service.dart';
import '../../core/size.dart';
import '../../models/attendance_model.dart';

class AdminAttendanceRecordsScreen extends ConsumerStatefulWidget {
  const AdminAttendanceRecordsScreen({super.key});

  @override
  ConsumerState<AdminAttendanceRecordsScreen> createState() => _AdminAttendanceRecordsScreenState();
}

class _AdminAttendanceRecordsScreenState extends ConsumerState<AdminAttendanceRecordsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Set<String> _processingRecordIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchAttendanceRecords();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _getDurationColor(AttendanceEventModel record) {
    if (record.isOutOfBounds) return AppColors.checkoutRose;
    switch (record.statusColor) {
      case 'GREEN':
        return AppColors.checkinEmerald;
      case 'ORANGE':
        return const Color(0xFFEA580C);
      case 'YELLOW':
        return const Color(0xFFD97706);
      case 'BLUE':
        return const Color(0xFF2563EB);
      case 'RED':
      default:
        return AppColors.checkoutRose;
    }
  }

  IconData _getDurationIcon(AttendanceEventModel record) {
    if (record.isOutOfBounds) return Icons.location_off_rounded;
    switch (record.statusColor) {
      case 'GREEN':
        return Icons.verified_rounded;
      case 'ORANGE':
        return Icons.timelapse_rounded;
      case 'YELLOW':
        return Icons.warning_amber_rounded;
      case 'BLUE':
        return Icons.run_circle_outlined;
      case 'RED':
      default:
        return Icons.cancel_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminState = ref.watch(adminProvider);
    final allRecords = adminState.attendanceRecords;

    final outOfBoundsRecords = allRecords.where((r) => r.isOutOfBounds).toList();
    final fullDayRecords = allRecords.where((r) => r.isFullDay && !r.isOutOfBounds).toList();
    final shortDayRecords = allRecords.where((r) => (r.isShortDay || r.isPartialDay) && !r.isOutOfBounds).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'سجل حركات الحضور والتدقيق',
          style: TextStyle(fontSize: context.sp(17), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'تحميل كـ تقرير PDF رسمي (Overwrite)',
            icon: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD32F2F)),
            onPressed: () {
              ref.read(pdfExportServiceProvider).downloadAttendancePdf(context);
            },
          ),
          IconButton(
            tooltip: 'تحديث السجل',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.read(adminProvider.notifier).fetchAttendanceRecords();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.brandNavy,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.brandNavy,
          indicatorWeight: 3,
          tabs: [
            Tab(text: 'كافة الحركات (${allRecords.length})'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('دوام كامل 🟢'),
                  if (fullDayRecords.isNotEmpty) ...[
                    context.gapW(6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.checkinEmerald,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${fullDayRecords.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('دوام قصير / مبكر 🟡'),
                  if (shortDayRecords.isNotEmpty) ...[
                    context.gapW(6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${shortDayRecords.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('خارج النطاق 🔴'),
                  if (outOfBoundsRecords.isNotEmpty) ...[
                    context.gapW(6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.checkoutRose,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${outOfBoundsRecords.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: adminState.isLoading && allRecords.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildRecordsList(allRecords),
                  _buildRecordsList(fullDayRecords, emptyMessage: 'لا توجد حركات دوام كامل مسجلة بعد'),
                  _buildRecordsList(shortDayRecords, emptyMessage: 'رائع! لا توجد حركات انصراف مبكر أو دوام ناقص'),
                  _buildRecordsList(outOfBoundsRecords, isWarningOnly: true, emptyMessage: 'رائع! لا توجد أي حركات خارج النطاق الجغرافي'),
                ],
              ),
      ),
    );
  }

  Widget _buildRecordsList(
    List<AttendanceEventModel> list, {
    bool isWarningOnly = false,
    String? emptyMessage,
  }) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isWarningOnly ? Icons.check_circle_outline_rounded : Icons.history_rounded,
              size: 64,
              color: isWarningOnly ? AppColors.checkinEmerald : AppColors.textMuted.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              emptyMessage ?? (isWarningOnly ? 'لا توجد أي حركات خارج النطاق الجغرافي' : 'لا توجد حركات مسجلة'),
              style: TextStyle(fontSize: context.sp(14), color: AppColors.textMuted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(adminProvider.notifier).fetchAttendanceRecords();
      },
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(14)),
        itemCount: list.length,
        separatorBuilder: (_, _) => context.gapH(12),
        itemBuilder: (context, index) {
          final record = list[index];
          return _buildRecordCard(record);
        },
      ),
    );
  }

  Widget _buildRecordCard(AttendanceEventModel record) {
    final isOut = record.isOutOfBounds;
    final distance = record.distanceM?.round() ?? 0;
    final distanceText = distance > 1000 ? '${(distance / 1000).toStringAsFixed(1)} كم' : '$distance متر';
    final durationColor = _getDurationColor(record);
    final durationIcon = _getDurationIcon(record);

    return Container(
      padding: EdgeInsets.all(context.w(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOut
              ? AppColors.checkoutRose
              : (record.isShortDay ? const Color(0xFFD97706) : AppColors.border),
          width: (isOut || record.isShortDay) ? 1.6 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isOut ? AppColors.checkoutRose.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // رأس الكارت: اسم الموظف وشارة النطاق والاحتساب
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.employeeName ?? 'موظف المنشأة',
                      style: TextStyle(fontSize: context.sp(15), fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${record.eventType == 'CHECK_IN' ? 'تسجيل حضور' : 'تسجيل انصراف'} · ${record.serverTimestamp}',
                      style: TextStyle(fontSize: context.sp(11.5), color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isOut ? AppColors.checkoutRose.withValues(alpha: 0.12) : AppColors.checkinEmerald.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isOut ? AppColors.checkoutRose : AppColors.checkinEmerald, width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isOut ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
                      size: 14,
                      color: isOut ? AppColors.checkoutRose : AppColors.checkinEmerald,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isOut ? 'خارج النطاق (غير محسوب)' : 'محسوب نظامياً',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: isOut ? AppColors.checkoutRose : AppColors.checkinEmerald,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // شريط احتساب مدة وساعات الدوام بالألوان المعتمدة
          if (record.durationStatusDisplay != null || record.workedDurationDisplay != null) ...[
            context.gapH(12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: durationColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: durationColor, width: 1.2),
              ),
              child: Row(
                children: [
                  Icon(durationIcon, size: 20, color: durationColor),
                  context.gapW(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.durationStatusDisplay ?? 'حالة الدوام',
                          style: TextStyle(
                            fontSize: context.sp(13),
                            fontWeight: FontWeight.w800,
                            color: durationColor,
                          ),
                        ),
                        if (record.workedDurationDisplay != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            '⏱️ مدة العمل الفعلية: ${record.workedDurationDisplay} · الدوام المعتمد: ${record.shiftSummary ?? "8 ساعات"}',
                            style: TextStyle(
                              fontSize: context.sp(11),
                              fontWeight: FontWeight.w600,
                              color: durationColor.withValues(alpha: 0.9),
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

          // تنبيه بارز في حال سجل الموظف حضور وانصرف بعد وقت قصير
          if (record.isShortDay || (record.workedMinutes != null && record.workedMinutes! < 300 && record.workedMinutes! > 0)) ...[
            context.gapH(8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFFB45309)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '⚠️ تنبيه: انصراف مبكر جداً - الموظف لم يكمل الدوام الرسمي ولا يُحتسب يوماً كاملاً!',
                      style: TextStyle(fontSize: context.sp(11), fontWeight: FontWeight.bold, color: const Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const Divider(height: 18, color: AppColors.border),

          // تفاصيل المسافة والموقع الجغرافي
          Container(
            padding: EdgeInsets.all(context.w(12)),
            decoration: BoxDecoration(
              color: isOut ? AppColors.checkoutRose.withValues(alpha: 0.05) : AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isOut ? AppColors.checkoutRose.withValues(alpha: 0.2) : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.location_on_rounded,
                  size: 20,
                  color: isOut ? AppColors.checkoutRose : AppColors.secondary,
                ),
                context.gapW(8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isOut ? 'موقع الموظف يبعد عن مقر العمل: $distanceText' : 'ضمن نطاق المنشأة (المسافة: $distanceText)',
                        style: TextStyle(
                          fontSize: context.sp(12.5),
                          fontWeight: FontWeight.w700,
                          color: isOut ? AppColors.checkoutRose : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isOut
                            ? '📍 مكان التسجيل: ${record.failureReason?.contains("(") == true ? "موقع خارج نطاق العمل الجغرافي" : (record.failureReason ?? "خارج النطاق")}'
                            : '📍 مكان التسجيل: ${record.worksiteName ?? "المقر الرئيسي"} (مقر العمل المعتمد)',
                        style: TextStyle(
                          fontSize: context.sp(11.5),
                          fontWeight: FontWeight.w600,
                          color: isOut ? AppColors.checkoutRose : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // أزرار إجراء المدير في حال كان الطلب خارج النطاق وغير محسوب
          if (isOut) ...[
            context.gapH(14),
            if (_processingRecordIds.contains(record.id))
              const Center(
                child: SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.checkinEmerald,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: EdgeInsets.symmetric(vertical: context.h(10), horizontal: 4),
                      ),
                      onPressed: () => _handleDecide(record.id, 'APPROVE'),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                            const SizedBox(width: 4),
                            Text('احتساب استثنائي', style: TextStyle(color: Colors.white, fontSize: context.sp(12), fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  context.gapW(10),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.checkoutRose),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: EdgeInsets.symmetric(vertical: context.h(10), horizontal: 4),
                      ),
                      onPressed: () => _handleDecide(record.id, 'REJECT'),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.close_rounded, size: 16, color: AppColors.checkoutRose),
                            const SizedBox(width: 4),
                            Text('تأكيد الرفض', style: TextStyle(color: AppColors.checkoutRose, fontSize: context.sp(12), fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _handleDecide(String recordId, String action) async {
    setState(() => _processingRecordIds.add(recordId));
    final ok = await ref.read(adminProvider.notifier).decideAttendanceRecord(
          recordId: recordId,
          action: action,
        );
    if (!mounted) return;
    setState(() => _processingRecordIds.remove(recordId));

    final msg = ok
        ? (action == 'APPROVE' ? 'تم اعتماد الحركة بنجاح' : 'تم تأكيد رفض الحركة')
        : (ref.read(adminProvider).errorMessage ?? 'حدث خطأ أثناء معالجة الحركة');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: action == 'APPROVE' ? AppColors.checkinEmerald : AppColors.checkoutRose,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
