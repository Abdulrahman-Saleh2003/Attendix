import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/size.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final String? label;

  const StatusBadge({
    super.key,
    required this.status,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String text = label ?? status;

    switch (status.toUpperCase()) {
      case 'PENDING_SYNC':
      case 'OFFLINE':
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF2563EB);
        if (label == null) {
          text = 'في انتظار المزامنة';
        }
        break;
      case 'ACTIVE':
      case 'APPROVED':
      case 'ACCEPTED':
      case 'PRESENT':
        bg = AppColors.checkinEmerald.withValues(alpha: 0.12);
        fg = AppColors.checkinEmerald;
        if (label == null) {
          text = status == 'ACTIVE' ? 'نشط ومفعل' : (status == 'APPROVED' ? 'معتمد' : 'مقبول');
        }
        break;
      case 'PENDING':
      case 'REVIEW_REQUIRED':
      case 'LATE':
        bg = AppColors.amberWarning.withValues(alpha: 0.12);
        fg = AppColors.amberWarning;
        if (label == null) {
          text = status == 'PENDING' ? 'قيد المراجعة' : 'يحتاج تدقيق';
        }
        break;
      case 'REJECTED':
      case 'SUSPENDED':
      case 'REVOKED':
      case 'ABSENT':
        bg = AppColors.checkoutRose.withValues(alpha: 0.12);
        fg = AppColors.checkoutRose;
        if (label == null) {
          text = status == 'REJECTED' ? 'مرفوض' : (status == 'SUSPENDED' ? 'موقوف' : 'ملغى');
        }
        break;
      default:
        bg = AppColors.surfaceContainer;
        fg = AppColors.textSecondary;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.w(10).clamp(8.0, 14.0),
        vertical: context.h(4).clamp(3.0, 6.0),
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: context.sp(12),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
