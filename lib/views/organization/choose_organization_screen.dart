import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/organization/organization_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../models/organization_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/custom_button.dart';

class ChooseOrganizationScreen extends ConsumerStatefulWidget {
  const ChooseOrganizationScreen({super.key});

  @override
  ConsumerState<ChooseOrganizationScreen> createState() => _ChooseOrganizationScreenState();
}

class _ChooseOrganizationScreenState extends ConsumerState<ChooseOrganizationScreen> {
  final _searchController = TextEditingController();
  final _manualCodeController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(organizationProvider.notifier).fetchAvailableOrganizations();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _manualCodeController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest(String code) async {
    final orgNotifier = ref.read(organizationProvider.notifier);
    final success = await orgNotifier.sendJoinRequest(organizationCode: code);

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.joinStatus);
    } else {
      final state = ref.read(organizationProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.errorMessage ?? 'فشل إرسال الطلب'),
          backgroundColor: AppColors.checkoutRose,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orgState = ref.watch(organizationProvider);

    final filteredOrgs = orgState.organizations.where((org) {
      final q = _searchQuery.toLowerCase();
      return org.name.toLowerCase().contains(q) || org.code.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('اختيار المنشأة / الإدارة', style: TextStyle(fontSize: context.sp(18))),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          child: Column(
            children: [
              // ترويسة توضيحية
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'اختر المنشأة التابع لها',
                      style: TextStyle(
                        fontSize: context.sp(18),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    context.gapH(4),
                    Text(
                      'اختر من القائمة أدناه أو أدخل كود المنشأة لإرسال طلب الانضمام إلى المدير.',
                      style: TextStyle(fontSize: context.sp(13), color: AppColors.textMuted),
                    ),
                    context.gapH(16),

                    // شريط البحث
                    TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      style: TextStyle(fontSize: context.sp(14)),
                      decoration: InputDecoration(
                        hintText: 'ابحث باسم المنشأة أو الكود...',
                        prefixIcon: Icon(Icons.search, size: context.w(20), color: AppColors.textMuted),
                        contentPadding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(12)),
                        fillColor: AppColors.surface,
                      ),
                    ),
                  ],
                ),
              ),

              // قائمة المنشآت
              Expanded(
                child: orgState.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredOrgs.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.business_outlined,
                                  size: context.w(60),
                                  color: AppColors.textMuted.withValues(alpha: 0.5),
                                ),
                                context.gapH(12),
                                Text(
                                  'لا توجد منشآت مطابقة للبحث',
                                  style: TextStyle(color: AppColors.textMuted, fontSize: context.sp(14)),
                                ),
                                context.gapH(16),
                                TextButton(
                                  onPressed: _showManualCodeDialog,
                                  child: Text('إدخال كود المنشأة يدوياً', style: TextStyle(fontSize: context.sp(14))),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.symmetric(horizontal: context.w(20), vertical: context.h(8)),
                            itemCount: filteredOrgs.length,
                            separatorBuilder: (_, _) => context.gapH(12),
                            itemBuilder: (context, index) {
                              final org = filteredOrgs[index];
                              return _buildOrgCard(org);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ResponsiveWrapper(
        child: Container(
          padding: EdgeInsets.all(context.w(16)),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: CustomButton(
            text: 'إدخال كود منشأة يدوياً',
            isOutlined: true,
            icon: Icons.qr_code,
            onPressed: _showManualCodeDialog,
          ),
        ),
      ),
    );
  }

  Widget _buildOrgCard(OrganizationModel org) {
    return Container(
      padding: EdgeInsets.all(context.w(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: context.w(48).clamp(42.0, 56.0),
            height: context.w(48).clamp(42.0, 56.0),
            decoration: BoxDecoration(
              color: AppColors.brandNavy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.apartment_rounded, color: AppColors.brandNavy, size: context.w(24)),
          ),
          context.gapW(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  org.name,
                  style: TextStyle(
                    fontSize: context.sp(15),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                context.gapH(4),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: context.w(8), vertical: context.h(2)),
                      decoration: BoxDecoration(
                        color: AppColors.skyInteractive.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        org.code,
                        style: TextStyle(
                          fontSize: context.sp(12),
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                    if (org.adminName != null) ...[
                      context.gapW(8),
                      Expanded(
                        child: Text(
                          'المسؤول: ${org.adminName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          context.gapW(8),
          ElevatedButton(
            onPressed: () => _submitRequest(org.code),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandNavy,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: EdgeInsets.symmetric(horizontal: context.w(14), vertical: context.h(10)),
            ),
            child: Text('انضمام', style: TextStyle(fontSize: context.sp(13), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _showManualCodeDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('إدخال كود المنشأة', style: TextStyle(fontSize: context.sp(17))),
        content: TextField(
          controller: _manualCodeController,
          style: TextStyle(fontSize: context.sp(14)),
          decoration: const InputDecoration(
            hintText: 'مثال: ORG-101',
            labelText: 'كود المنشأة',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('إلغاء', style: TextStyle(fontSize: context.sp(14))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              if (_manualCodeController.text.trim().isNotEmpty) {
                _submitRequest(_manualCodeController.text.trim());
              }
            },
            child: Text('إرسال الطلب', style: TextStyle(fontSize: context.sp(14))),
          ),
        ],
      ),
    );
  }
}
