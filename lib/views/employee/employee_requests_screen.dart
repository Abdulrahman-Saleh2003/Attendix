import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/requests/requests_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../models/employee_request_model.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/status_badge.dart';

class EmployeeRequestsScreen extends ConsumerStatefulWidget {
  const EmployeeRequestsScreen({super.key});

  @override
  ConsumerState<EmployeeRequestsScreen> createState() => _EmployeeRequestsScreenState();
}

class _EmployeeRequestsScreenState extends ConsumerState<EmployeeRequestsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(requestsProvider.notifier).fetchRequests();
    });
  }

  void _showNewRequestDialog() {
    String selectedType = 'EARLY_LEAVE';
    final reasonController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ResponsiveWrapper(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + ctx.h(20),
              left: ctx.w(20),
              right: ctx.w(20),
              top: ctx.h(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: ctx.w(40),
                    height: ctx.h(4),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                ctx.gapH(16),
                Text(
                  'تقديم طلب جديد',
                  style: TextStyle(fontSize: ctx.sp(18), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                ctx.gapH(16),
                Text('نوع الطلب', style: TextStyle(fontSize: ctx.sp(13), fontWeight: FontWeight.w600)),
                ctx.gapH(8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: ctx.w(16)),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedType,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'EARLY_LEAVE', child: Text('مغادرة مبكرة')),
                        DropdownMenuItem(value: 'VACATION', child: Text('طلب إجازة')),
                        DropdownMenuItem(value: 'CORRECTION', child: Text('تصحيح بصمة')),
                        DropdownMenuItem(value: 'DEVICE_CHANGE', child: Text('تغيير هاتف')),
                      ],
                      onChanged: (val) {
                        if (val != null) setModalState(() => selectedType = val);
                      },
                    ),
                  ),
                ),
                ctx.gapH(16),
                CustomTextField(
                  controller: reasonController,
                  label: 'السبب والمبرر',
                  hint: 'اذكر تفاصيل ومبرر الطلب...',
                  maxLines: 3,
                ),
                ctx.gapH(24),
                CustomButton(
                  text: 'إرسال الطلب للمدير',
                  onPressed: () async {
                    if (reasonController.text.trim().isEmpty) return;
                    Navigator.of(ctx).pop();
                    final reqNotifier = ref.read(requestsProvider.notifier);
                    final ok = await reqNotifier.submitRequest(
                      requestType: selectedType,
                      reason: reasonController.text,
                    );
                    if (ok && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم إرسال الطلب بنجاح.'),
                          backgroundColor: AppColors.checkinEmerald,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reqState = ref.watch(requestsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('الطلبات والإجازات', style: TextStyle(fontSize: context.sp(18))),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(requestsProvider.notifier).fetchRequests(),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          child: (reqState.isLoading && reqState.requests.isEmpty)
              ? const Center(child: CircularProgressIndicator())
              : reqState.requests.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            size: context.w(70).clamp(50.0, 90.0),
                            color: AppColors.textMuted.withValues(alpha: 0.5),
                          ),
                          context.gapH(16),
                          Text('لا توجد طلبات سابقة', style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(15))),
                          context.gapH(12),
                          TextButton.icon(
                            onPressed: _showNewRequestDialog,
                            icon: const Icon(Icons.add),
                            label: Text('تقديم أول طلب', style: TextStyle(fontSize: context.sp(14))),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(16)),
                      itemCount: reqState.requests.length,
                      separatorBuilder: (_, _) => context.gapH(12),
                      itemBuilder: (context, index) {
                        final req = reqState.requests[index];
                        return _buildRequestCard(req);
                      },
                    ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showNewRequestDialog,
        backgroundColor: AppColors.brandNavy,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('طلب جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: context.sp(14))),
      ),
    );
  }

  Widget _buildRequestCard(EmployeeRequestModel req) {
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
                req.requestTypeDisplay,
                style: TextStyle(fontSize: context.sp(15), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              StatusBadge(status: req.status, label: req.statusDisplay),
            ],
          ),
          context.gapH(8),
          Text(
            req.reason,
            style: TextStyle(fontSize: context.sp(13), color: AppColors.textSecondary, height: 1.4),
          ),
          if (req.managerComment != null && req.managerComment!.isNotEmpty) ...[
            context.gapH(8),
            Container(
              padding: EdgeInsets.all(context.w(8)),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'رد المدير: ${req.managerComment}',
                style: TextStyle(fontSize: context.sp(12), color: AppColors.textPrimary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
