import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../models/join_request_model.dart';
import '../../widgets/status_badge.dart';

class AdminJoinRequestsScreen extends ConsumerStatefulWidget {
  const AdminJoinRequestsScreen({super.key});

  @override
  ConsumerState<AdminJoinRequestsScreen> createState() => _AdminJoinRequestsScreenState();
}

class _AdminJoinRequestsScreenState extends ConsumerState<AdminJoinRequestsScreen> {
  /// IDs of requests currently being processed (shows per-item spinner)
  final Set<String> _processingIds = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchJoinRequests();
    });
  }

  Future<void> _handleDecision(String requestId, String action) async {
    String? comment;
    if (action == 'REJECT') {
      final commentController = TextEditingController();
      final shouldProceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('سبب الرفض', style: TextStyle(fontSize: ctx.sp(17))),
          content: TextField(
            controller: commentController,
            style: TextStyle(fontSize: ctx.sp(14)),
            decoration: const InputDecoration(
              hintText: 'اذكر سبب الرفض لتوضيحه للموظف...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('إلغاء', style: TextStyle(fontSize: ctx.sp(14))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.checkoutRose),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('تأكيد الرفض', style: TextStyle(fontSize: ctx.sp(14))),
            ),
          ],
        ),
      );

      if (shouldProceed != true) return;
      comment = commentController.text.trim();
    }

    // Mark this item as processing → shows spinner on its buttons
    setState(() => _processingIds.add(requestId));

    final ok = await ref.read(adminProvider.notifier).decideJoinRequest(
      requestId: requestId,
      action: action,
      comment: comment,
    );

    if (mounted) setState(() => _processingIds.remove(requestId));

    if (ok && mounted) {
      final state = ref.read(adminProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.successMessage ?? 'تم تنفيذ الإجراء.'),
          backgroundColor: action == 'APPROVE' ? AppColors.checkinEmerald : AppColors.checkoutRose,
        ),
      );
    } else if (!ok && mounted) {
      final state = ref.read(adminProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.errorMessage ?? 'حدث خطأ، يُرجى المحاولة مجدداً.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminState = ref.watch(adminProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('طلبات انضمام الموظفين', style: TextStyle(fontSize: context.sp(18))),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(adminProvider.notifier).fetchJoinRequests(),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          child: (adminState.isLoading && adminState.joinRequests.isEmpty)
              ? const Center(child: CircularProgressIndicator())
              : adminState.joinRequests.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_add_disabled_outlined,
                            size: context.w(70).clamp(50.0, 90.0),
                            color: AppColors.textMuted.withValues(alpha: 0.5),
                          ),
                          context.gapH(16),
                          Text(
                            'لا توجد طلبات انضمام واردة حالياً',
                            style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(15)),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(16)),
                      itemCount: adminState.joinRequests.length,
                      separatorBuilder: (_, _) => context.gapH(14),
                      itemBuilder: (context, index) {
                        final req = adminState.joinRequests[index];
                        return _buildRequestItem(
                          req,
                          isProcessing: _processingIds.contains(req.id),
                        );
                      },
                    ),
        ),
      ),
    );
  }

  Widget _buildRequestItem(JoinRequestModel req, {bool isProcessing = false}) {
    return Container(
      padding: EdgeInsets.all(context.w(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                req.employeeName ?? 'موظف جديد',
                style: TextStyle(fontSize: context.sp(16), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              StatusBadge(status: req.status, label: req.statusDisplay),
            ],
          ),
          context.gapH(6),
          Text(
            'الرقم الوظيفي: ${req.employeeCode ?? "-"} • الإيميل: ${req.employeeEmail ?? "-"}',
            style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted),
          ),
          if (req.employeePhone != null && req.employeePhone!.isNotEmpty) ...[
            context.gapH(2),
            Text(
              'الهاتف: ${req.employeePhone}',
              style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted),
            ),
          ],
          if (req.isPending) ...[
            Divider(height: context.h(20), color: AppColors.border),
            if (isProcessing)
              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: context.h(8)),
                  child: const CircularProgressIndicator(),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _handleDecision(req.id, 'APPROVE'),
                      icon: Icon(Icons.check, size: context.w(18)),
                      label: Text('قبول وتفعيل', style: TextStyle(fontSize: context.sp(13))),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.checkinEmerald,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: EdgeInsets.symmetric(vertical: context.h(10)),
                      ),
                    ),
                  ),
                  context.gapW(10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _handleDecision(req.id, 'REJECT'),
                      icon: Icon(Icons.close, size: context.w(18), color: AppColors.checkoutRose),
                      label: Text('رفض الطلب', style: TextStyle(color: AppColors.checkoutRose, fontSize: context.sp(13))),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.checkoutRose),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: EdgeInsets.symmetric(vertical: context.h(10)),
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
}
