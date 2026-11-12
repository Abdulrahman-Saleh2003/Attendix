import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../models/device_model.dart';
import '../../widgets/custom_button.dart';

class AdminDevicesScreen extends ConsumerStatefulWidget {
  const AdminDevicesScreen({super.key});

  @override
  ConsumerState<AdminDevicesScreen> createState() => _AdminDevicesScreenState();
}

class _AdminDevicesScreenState extends ConsumerState<AdminDevicesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchEmployees();
      ref.read(adminProvider.notifier).fetchDevices();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adminState = ref.watch(adminProvider);
    final devices = adminState.devices;

    // تصفية الأجهزة بالبحث
    final filteredDevices = devices.where((d) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return d.employeeName.toLowerCase().contains(q) ||
          d.model.toLowerCase().contains(q) ||
          d.manufacturer.toLowerCase().contains(q) ||
          (d.employeeCode?.toLowerCase().contains(q) ?? false);
    }).toList();

    final pendingDevices = filteredDevices.where((d) => d.isPending).toList();
    final approvedDevices = filteredDevices.where((d) => d.isApproved).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'اعتماد وإدارة أجهزة الموظفين',
          style: TextStyle(fontSize: context.sp(17), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.brandNavy,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.brandNavy,
          indicatorWeight: 3,
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('بانتظار الاعتماد'),
                  if (pendingDevices.isNotEmpty) ...[
                    context.gapW(6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.amberWarning,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${pendingDevices.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(text: 'الأجهزة المعتمدة (${approvedDevices.length})'),
            Tab(text: 'الكل (${filteredDevices.length})'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // حقل البحث
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(12)),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'البحث باسم الموظف، الموديل، أو الكود الوظيفي...',
                  prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: EdgeInsets.symmetric(horizontal: context.w(14), vertical: context.h(12)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),

            // قائمة الأجهزة
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildDeviceList(pendingDevices, 'لا توجد أجهزة بانتظار الاعتماد حالياً'),
                  _buildDeviceList(approvedDevices, 'لا توجد أجهزة معتمدة مطابقة للبحث'),
                  _buildDeviceList(filteredDevices, 'لا توجد أي أجهزة مسجلة'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceList(List<DeviceModel> list, String emptyMessage) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.devices_other_rounded, size: 64, color: AppColors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Text(
              emptyMessage,
              style: TextStyle(fontSize: context.sp(14), color: AppColors.textMuted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(adminProvider.notifier).fetchDevices();
      },
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(8)),
        itemCount: list.length,
        separatorBuilder: (_, _) => context.gapH(12),
        itemBuilder: (context, index) {
          final device = list[index];
          return _buildDeviceCard(device);
        },
      ),
    );
  }

  Widget _buildDeviceCard(DeviceModel device) {
    Color statusColor;
    Color statusBg;
    IconData statusIcon;

    if (device.isApproved) {
      statusColor = AppColors.checkinEmerald;
      statusBg = AppColors.checkinEmerald.withValues(alpha: 0.1);
      statusIcon = Icons.check_circle_rounded;
    } else if (device.isPending) {
      statusColor = AppColors.amberWarning;
      statusBg = AppColors.amberWarning.withValues(alpha: 0.12);
      statusIcon = Icons.hourglass_top_rounded;
    } else if (device.isRejected) {
      statusColor = AppColors.checkoutRose;
      statusBg = AppColors.checkoutRose.withValues(alpha: 0.1);
      statusIcon = Icons.cancel_rounded;
    } else {
      statusColor = AppColors.textMuted;
      statusBg = Colors.grey.withValues(alpha: 0.1);
      statusIcon = Icons.device_unknown_rounded;
    }

    return Container(
      padding: EdgeInsets.all(context.w(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: device.isPending ? AppColors.amberWarning.withValues(alpha: 0.4) : AppColors.border,
          width: device.isPending ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // رأس الكارت: اسم الموظف وشارة الحالة
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: context.w(20),
                      backgroundColor: AppColors.brandNavy.withValues(alpha: 0.08),
                      child: Icon(Icons.person_outline_rounded, color: AppColors.brandNavy, size: context.w(22)),
                    ),
                    context.gapW(10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.employeeName,
                            style: TextStyle(
                              fontSize: context.sp(15),
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            device.employeeCode != null ? 'الكود: ${device.employeeCode}' : (device.employeeEmail ?? ''),
                            style: TextStyle(fontSize: context.sp(11.5), color: AppColors.textMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 13, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      device.statusDisplay,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: statusColor),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 20, color: AppColors.border),

          // تفاصيل عتاد الجهاز
          Container(
            padding: EdgeInsets.all(context.w(12)),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  icon: Icons.smartphone_rounded,
                  label: 'طراز الجهاز والشركة:',
                  value: '${device.manufacturer} ${device.model}',
                ),
                context.gapH(8),
                _buildInfoRow(
                  icon: Icons.system_update_alt_rounded,
                  label: 'نظام التشغيل:',
                  value: device.osVersion.isNotEmpty ? device.osVersion : 'Android / iOS',
                ),
                context.gapH(8),
                _buildInfoRow(
                  icon: Icons.fingerprint_rounded,
                  label: 'معرف التثبيت (Installation ID):',
                  value: device.installationId.length > 20
                      ? '${device.installationId.substring(0, 18)}...'
                      : device.installationId,
                ),
              ],
            ),
          ),

          context.gapH(14),

          // أزرار اتخاذ القرار من قبل المدير
          if (device.isPending) ...[
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    text: 'اعتماد الجهاز ✅',
                    icon: Icons.verified_user_rounded,
                    backgroundColor: AppColors.checkinEmerald,
                    fontSize: context.sp(12.5),
                    onPressed: () => _handleDecide(device.id, 'APPROVE'),
                  ),
                ),
                context.gapW(10),
                Expanded(
                  child: CustomButton(
                    text: 'رفض الجهاز',
                    isOutlined: true,
                    textColor: AppColors.checkoutRose,
                    fontSize: context.sp(12.5),
                    onPressed: () => _handleDecide(device.id, 'REJECT'),
                  ),
                ),
              ],
            ),
          ] else if (device.isApproved) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.sync_disabled_rounded, size: 16, color: AppColors.checkoutRose),
                    label: Text(
                      'إلغاء ربط وتصفير الجهاز (Reset)',
                      style: TextStyle(fontSize: context.sp(12), color: AppColors.checkoutRose),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.checkoutRose),
                      padding: EdgeInsets.symmetric(vertical: context.h(10), horizontal: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _handleReset(device.employeeId, device.employeeName),
                  ),
                ),
              ],
            ),
          ] else ...[
            Center(
              child: TextButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('إعادة فتح إمكانية ربط جهاز جديد لهذا الموظف'),
                onPressed: () => _handleReset(device.employeeId, device.employeeName),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow({required IconData icon, required String label, required String value}) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.secondary),
        context.gapW(8),
        Text(
          label,
          style: TextStyle(fontSize: context.sp(11.5), color: AppColors.textMuted),
        ),
        context.gapW(8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(fontSize: context.sp(11.5), fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Future<void> _handleDecide(String deviceId, String action) async {
    await ref.read(adminProvider.notifier).decideDevice(
          deviceId: deviceId,
          action: action,
        );

    if (!mounted) return;

    final adminState = ref.read(adminProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(adminState.successMessage ?? (action == 'APPROVE' ? 'تم اعتماد الجهاز' : 'تم رفض الجهاز')),
        backgroundColor: action == 'APPROVE' ? AppColors.checkinEmerald : AppColors.checkoutRose,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleReset(String employeeId, String employeeName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد إلغاء ربط الجهاز'),
        content: Text('هل أنت متأكد من رغبتك في إلغاء ربط وتصفير جهاز الموظف ($employeeName)؟ سيتعين على الموظف ربط جهازه مجدداً.'),
        actions: [
          TextButton(
            child: const Text('إلغاء'),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.checkoutRose),
            child: const Text('نعم، إلغاء الربط', style: TextStyle(color: Colors.white)),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final success = await ref.read(adminProvider.notifier).resetEmployeeDevice(employeeId: employeeId);

    if (!mounted) return;

    final adminState = ref.read(adminProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(adminState.successMessage ?? 'تم إلغاء ربط الجهاز بنجاح'),
        backgroundColor: success ? AppColors.checkinEmerald : AppColors.checkoutRose,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
