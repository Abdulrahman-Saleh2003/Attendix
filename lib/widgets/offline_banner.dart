import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/attendance/attendance_provider.dart';
import '../core/constants/app_colors.dart';
import '../core/network/network_status_provider.dart';

/// شريط تنبيه أنيق وغير مزعج يظهر في أعلى الشاشة عند انقطاع الإنترنت (مثل فيسبوك وتويتر)
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(networkStatusProvider);
    final pendingCount = ref.watch(attendanceProvider).pendingOfflineCount;

    // إذا كان متصلاً بالإنترنت ولا توجد حركات معلقة، لا نعرض شيئاً
    if (isOnline && pendingCount == 0) {
      return const SizedBox.shrink();
    }

    final isOffline = !isOnline;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isOffline ? const Color(0xFFFEF3C7) : const Color(0xFFEFF6FF), // Soft Amber / Soft Blue
        border: Border(
          bottom: BorderSide(
            color: isOffline ? const Color(0xFFFDE68A) : const Color(0xFFBFDBFE),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isOffline ? Icons.cloud_off_rounded : Icons.sync_rounded,
            size: 16,
            color: isOffline ? const Color(0xFFB45309) : AppColors.brandNavy,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              isOffline
                  ? (pendingCount > 0
                      ? 'وضع عدم الاتصال: عرض البيانات المحفوظة • لديك ($pendingCount) حركات بانتظار المزامنة'
                      : 'وضع عدم الاتصال: يتم عرض آخر بيانات محفوظة محلياً')
                  : 'جارِ مزامنة ($pendingCount) حركات حضور مع السيرفر...',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isOffline ? const Color(0xFF92400E) : AppColors.brandNavy,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isOffline) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: () => ref.read(networkStatusProvider.notifier).checkConnection(),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  'إعادة المحاولة',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFB45309),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
