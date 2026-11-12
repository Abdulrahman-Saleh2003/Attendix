import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_colors.dart';
import '../network/api_client.dart';
import '../providers/core_providers.dart';

class PdfExportService {
  final ApiClient _api;

  PdfExportService(this._api);

  /// تحميل ملف PDF لسجل الحضور والانصراف (لموظف واحد أو للمنشأة كاملة) وحفظه مباشرة على الجهاز
  Future<void> downloadAttendancePdf(
    BuildContext context, {
    String? employeeId,
    String? employeeName,
    String? startDate,
    String? endDate,
    String? status,
  }) async {
    // 1. عرض مؤشر انتظار أنيق أثناء إنشاء وتجهيز التقرير
    if (!context.mounted) return;
    final isSingleEmployee = employeeName != null && employeeName.isNotEmpty;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Row(
            children: [
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.8,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.brandNavy),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Text(
                  isSingleEmployee
                      ? 'جارِ توليد كشف الدوام البيومتري لـ $employeeName...'
                      : 'جارِ توليد وتحميل تقرير الحضور كـ PDF...',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      final queryParams = <String, dynamic>{};
      if (employeeId != null) queryParams['employee_id'] = employeeId;
      if (startDate != null) queryParams['start_date'] = startDate;
      if (endDate != null) queryParams['end_date'] = endDate;
      if (status != null) queryParams['status'] = status;

      // 2. طلب ملف الـ PDF الثنائي من الخادم
      final response = await _api.dio.get<List<int>>(
        ApiEndpoints.adminExportPdf,
        queryParameters: queryParams,
        options: Options(responseType: ResponseType.bytes),
      );

      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // إغلاق مؤشر التحميل
      }

      if (response.data == null || response.data!.isEmpty) {
        throw Exception('الملف المستلم فارغ من الخادم.');
      }

      // 3. تحديد مسار الحفظ على جهاز الأدمن (مجلد التنزيلات أو المستندات)
      Directory? targetDir;
      if (Platform.isAndroid) {
        final standardDownload = Directory('/storage/emulated/0/Download');
        if (await standardDownload.exists()) {
          targetDir = standardDownload;
        } else {
          targetDir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
        }
      } else {
        targetDir = await getApplicationDocumentsDirectory();
      }

      // 4. تسمية الملف بالاسم العربي المعتمد (استبدال الملف القديم دائماً Overwrite)
      final safeName = (employeeName != null && employeeName.trim().isNotEmpty)
          ? employeeName.trim().replaceAll(RegExp(r'\s+'), '_')
          : null;
      final fileName = safeName != null
          ? 'كشف_دوام_$safeName.pdf'
          : 'سجل_نشاط_الموظفين.pdf';
      final file = File('${targetDir.path}/$fileName');

      // 5. كتابة واستبدال الملف القديم بالكامل (Overwrite) إذا كان موجوداً
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      await file.writeAsBytes(response.data!, flush: true);

      if (!context.mounted) return;

      // 6. عرض حوار نجاح مع إمكانية فتح الملف مباشرة
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          icon: const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF107C41),
            size: 50,
          ),
          title: const Text(
            'تم تحميل التقرير بنجاح ✅',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تم حفظ ملف التقرير على جهازك باسم:',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD32F2F), size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        fileName,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '📁 المسار: ${file.path}',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إغلاق'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandNavy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await OpenFilex.open(file.path);
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('فتح الملف الآن'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) {
        // التأكد من إغلاق نافذة الانتظار إن كانت مفتوحة
        Navigator.of(context, rootNavigator: true).maybePop();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل تحميل تقرير الـ PDF: ${e.toString()}'),
            backgroundColor: AppColors.checkoutRose,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

final pdfExportServiceProvider = Provider<PdfExportService>((ref) {
  final api = ref.watch(apiClientProvider);
  return PdfExportService(api);
});
