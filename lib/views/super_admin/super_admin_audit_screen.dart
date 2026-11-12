import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/super_admin/super_admin_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';

class SuperAdminAuditScreen extends ConsumerStatefulWidget {
  const SuperAdminAuditScreen({super.key});

  @override
  ConsumerState<SuperAdminAuditScreen> createState() => _SuperAdminAuditScreenState();
}

class _SuperAdminAuditScreenState extends ConsumerState<SuperAdminAuditScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(superAdminProvider.notifier).fetchAuditLogs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final saState = ref.watch(superAdminProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('السجل الرقابي العام (Audit Logs)', style: TextStyle(fontSize: context.sp(17))),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(superAdminProvider.notifier).fetchAuditLogs(),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          child: saState.auditLogs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.security_outlined, size: context.w(70).clamp(50.0, 90.0), color: AppColors.textMuted.withValues(alpha: 0.5)),
                      context.gapH(16),
                      Text('لا توجد سجلات تدقيق حالياً', style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(14))),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(16)),
                  itemCount: saState.auditLogs.length,
                  separatorBuilder: (_, _) => context.gapH(10),
                  itemBuilder: (context, index) {
                    final log = saState.auditLogs[index];
                    final action = log['action']?.toString() ?? 'ACTION';
                    final actor = log['actor_name']?.toString() ?? log['actor_email']?.toString() ?? 'النظام';
                    final entity = log['entity_type']?.toString() ?? '';
                    final date = log['created_at']?.toString() ?? '';

                    return Container(
                      padding: EdgeInsets.all(context.w(14)),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  action,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: context.sp(13), color: AppColors.brandNavy),
                                ),
                              ),
                              context.gapW(8),
                              Text(
                                date.length > 16 ? date.substring(0, 16).replaceAll('T', ' ') : date,
                                style: TextStyle(fontSize: context.sp(11), color: AppColors.textMuted),
                              ),
                            ],
                          ),
                          context.gapH(4),
                          Text('الفاعل: $actor • الكيان: $entity', style: TextStyle(fontSize: context.sp(12), color: AppColors.textSecondary)),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
