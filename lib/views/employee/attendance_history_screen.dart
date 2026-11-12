import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../controllers/attendance/attendance_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../models/attendance_model.dart';
import '../../widgets/status_badge.dart';

class AttendanceHistoryScreen extends ConsumerStatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  ConsumerState<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends ConsumerState<AttendanceHistoryScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(attendanceProvider.notifier).fetchHistory();
      ref.read(attendanceProvider.notifier).syncOfflineRecords();
    });
  }

  @override
  Widget build(BuildContext context) {
    final attendanceState = ref.watch(attendanceProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('سجل الحضور والانصراف', style: TextStyle(fontSize: context.sp(18))),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(attendanceProvider.notifier).fetchHistory();
              ref.read(attendanceProvider.notifier).syncOfflineRecords();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          child: Column(
            children: [
              // بانر التزامن التلقائي لحركات الأوفلاين إن وجدت
              if (attendanceState.pendingOfflineCount > 0)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(8)),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: context.w(14), vertical: context.h(10)),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(context.w(14)),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_upload_rounded, color: Color(0xFF2563EB), size: 24),
                        context.gapW(10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'لديك (${attendanceState.pendingOfflineCount}) حركات مسجلة أوفلاين',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: context.sp(12),
                                  color: const Color(0xFF1E3A8A),
                                ),
                              ),
                              Text(
                                'ستتم مزامنتها تلقائياً مع السيرفر',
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
                              : const Text('مزامنة', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await ref.read(attendanceProvider.notifier).fetchHistory();
                    await ref.read(attendanceProvider.notifier).syncOfflineRecords();
                  },
                  child: attendanceState.isLoadingHistory && attendanceState.events.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : attendanceState.events.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.history_toggle_off,
                                    size: context.w(70).clamp(50.0, 90.0),
                                    color: AppColors.textMuted.withValues(alpha: 0.5),
                                  ),
                                  context.gapH(16),
                                  Text(
                                    'لا توجد حركات مسجلة حتى الآن',
                                    style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(15)),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(12)),
                              itemCount: attendanceState.events.length,
                              separatorBuilder: (_, _) => context.gapH(12),
                              itemBuilder: (context, index) {
                                final event = attendanceState.events[index];
                                return _buildEventCard(event);
                              },
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEventCard(AttendanceEventModel event) {
    DateTime? dt = DateTime.tryParse(event.serverTimestamp);
    String formattedTime = dt != null ? DateFormat('hh:mm a', 'ar').format(dt) : event.serverTimestamp;
    String formattedDate = dt != null ? DateFormat('d MMMM yyyy', 'ar').format(dt) : '';

    final isCheckIn = event.eventType == 'CHECK_IN' || event.eventType == 'BREAK_IN';

    return Container(
      padding: EdgeInsets.all(context.w(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: event.isPendingSync ? const Color(0xFFBFDBFE) : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(context.w(10)),
            decoration: BoxDecoration(
              color: event.isPendingSync
                  ? const Color(0xFFEFF6FF)
                  : (isCheckIn
                      ? AppColors.checkinEmerald.withValues(alpha: 0.12)
                      : AppColors.checkoutRose.withValues(alpha: 0.12)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              event.isPendingSync
                  ? Icons.cloud_off_rounded
                  : (isCheckIn ? Icons.login_rounded : Icons.logout_rounded),
              color: event.isPendingSync
                  ? const Color(0xFF2563EB)
                  : (isCheckIn ? AppColors.checkinEmerald : AppColors.checkoutRose),
              size: context.w(24).clamp(20.0, 28.0),
            ),
          ),
          context.gapW(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.eventTypeDisplay,
                  style: TextStyle(
                    fontSize: context.sp(15),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                context.gapH(4),
                Text(
                  formattedDate,
                  style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted),
                ),
                if (event.distanceM != null && !event.isPendingSync) ...[
                  context.gapH(2),
                  Text(
                    'المسافة عن المقر: ${event.distanceM!.round()} متر',
                    style: TextStyle(fontSize: context.sp(11), color: AppColors.textSecondary),
                  ),
                ],
                if (event.isPendingSync) ...[
                  context.gapH(2),
                  Text(
                    'مسجلة محلياً بدون إنترنت 📴',
                    style: TextStyle(fontSize: context.sp(11), color: const Color(0xFF2563EB), fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formattedTime,
                style: TextStyle(
                  fontSize: context.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandNavy,
                ),
              ),
              context.gapH(6),
              StatusBadge(status: event.verificationStatus, label: event.verificationStatusDisplay),
            ],
          ),
        ],
      ),
    );
  }
}
