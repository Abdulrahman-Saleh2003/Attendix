class DeviceModel {
  final String id;
  final String employeeId;
  final String employeeName;
  final String? employeeCode;
  final String? employeeEmail;
  final String installationId;
  final String manufacturer;
  final String model;
  final String osVersion;
  final String status; // PENDING, APPROVED, REJECTED, RESET
  final String? registeredAt;
  final String? approvedAt;

  DeviceModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    this.employeeCode,
    this.employeeEmail,
    required this.installationId,
    required this.manufacturer,
    required this.model,
    required this.osVersion,
    required this.status,
    this.registeredAt,
    this.approvedAt,
  });

  bool get isPending => status == 'PENDING';
  bool get isApproved => status == 'APPROVED' || status == 'ACTIVE';
  bool get isRejected => status == 'REJECTED';
  bool get isReset => status == 'RESET' || status == 'REVOKED';

  String get statusDisplay {
    switch (status) {
      case 'APPROVED':
      case 'ACTIVE':
        return 'معتمد وموثق';
      case 'REJECTED':
        return 'مرفوض';
      case 'RESET':
      case 'REVOKED':
        return 'تم إلغاء الربط';
      case 'PENDING':
      default:
        return 'بانتظار اعتماد المدير';
    }
  }

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    // دعم هياكل البيانات المتنوعة من السيرفر
    final emp = json['employee'] is Map ? json['employee'] as Map<String, dynamic> : null;

    return DeviceModel(
      id: json['id']?.toString() ?? '',
      employeeId: emp?['id']?.toString() ??
          json['employee_id']?.toString() ??
          (json['employee'] is String ? json['employee'] as String : ''),
      employeeName: emp?['full_name']?.toString() ?? json['employee_name']?.toString() ?? 'موظف',
      employeeCode: emp?['employee_code']?.toString() ?? json['employee_code']?.toString(),
      employeeEmail: emp?['email']?.toString() ?? json['employee_email']?.toString(),
      installationId: json['installation_id']?.toString() ?? '',
      manufacturer: json['manufacturer']?.toString() ?? 'Android',
      model: json['model']?.toString() ?? 'جهاز ذكي',
      osVersion: json['os_version']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      registeredAt: json['created_at']?.toString() ?? json['registered_at']?.toString(),
      approvedAt: json['approved_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employee_id': employeeId,
      'employee_name': employeeName,
      'employee_code': employeeCode,
      'employee_email': employeeEmail,
      'installation_id': installationId,
      'manufacturer': manufacturer,
      'model': model,
      'os_version': osVersion,
      'status': status,
      'registered_at': registeredAt,
      'approved_at': approvedAt,
    };
  }
}
