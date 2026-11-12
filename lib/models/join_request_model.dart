class JoinRequestModel {
  final String id;
  final String organizationName;
  final String organizationCode;
  final String? adminName;
  final String? employeeName;
  final String? employeeCode;
  final String? employeeEmail;
  final String? employeePhone;
  final String status; // PENDING, APPROVED, REJECTED
  final String statusDisplay;
  final String? notes;
  final String? adminComment;
  final String requestedAt;
  final String? decidedAt;

  JoinRequestModel({
    required this.id,
    required this.organizationName,
    required this.organizationCode,
    this.adminName,
    this.employeeName,
    this.employeeCode,
    this.employeeEmail,
    this.employeePhone,
    required this.status,
    required this.statusDisplay,
    this.notes,
    this.adminComment,
    required this.requestedAt,
    this.decidedAt,
  });

  bool get isPending => status == 'PENDING';
  bool get isApproved => status == 'APPROVED';
  bool get isRejected => status == 'REJECTED';

  factory JoinRequestModel.fromJson(Map<String, dynamic> json) {
    return JoinRequestModel(
      id: json['id']?.toString() ?? '',
      organizationName: json['organization_name']?.toString() ?? '',
      organizationCode: json['organization_code']?.toString() ?? '',
      adminName: json['admin_name']?.toString(),
      employeeName: json['employee_name']?.toString(),
      employeeCode: json['employee_code']?.toString(),
      employeeEmail: json['employee_email']?.toString(),
      employeePhone: json['employee_phone']?.toString(),
      status: json['status']?.toString() ?? 'PENDING',
      statusDisplay: json['status_display']?.toString() ?? json['status']?.toString() ?? '',
      notes: json['notes']?.toString(),
      adminComment: json['admin_comment']?.toString(),
      requestedAt: json['requested_at']?.toString() ?? '',
      decidedAt: json['decided_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'organization_name': organizationName,
      'organization_code': organizationCode,
      'admin_name': adminName,
      'employee_name': employeeName,
      'employee_code': employeeCode,
      'employee_email': employeeEmail,
      'employee_phone': employeePhone,
      'status': status,
      'status_display': statusDisplay,
      'notes': notes,
      'admin_comment': adminComment,
      'requested_at': requestedAt,
      'decided_at': decidedAt,
    };
  }
}
