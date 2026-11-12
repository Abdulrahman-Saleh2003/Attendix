class EmployeeRequestModel {
  final String id;
  final String? employeeName;
  final String requestType; // EARLY_LEAVE, VACATION, CORRECTION, DEVICE_CHANGE
  final String requestTypeDisplay;
  final String status; // PENDING, APPROVED, REJECTED
  final String statusDisplay;
  final String reason;
  final String? managerComment;
  final String requestedAt;
  final String? decidedAt;

  EmployeeRequestModel({
    required this.id,
    this.employeeName,
    required this.requestType,
    required this.requestTypeDisplay,
    required this.status,
    required this.statusDisplay,
    required this.reason,
    this.managerComment,
    required this.requestedAt,
    this.decidedAt,
  });

  bool get isPending => status == 'PENDING';
  bool get isApproved => status == 'APPROVED';
  bool get isRejected => status == 'REJECTED';

  factory EmployeeRequestModel.fromJson(Map<String, dynamic> json) {
    return EmployeeRequestModel(
      id: json['id']?.toString() ?? '',
      employeeName: json['employee_name']?.toString(),
      requestType: json['request_type']?.toString() ?? '',
      requestTypeDisplay: json['request_type_display']?.toString() ?? json['request_type']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      statusDisplay: json['status_display']?.toString() ?? json['status']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      managerComment: json['manager_comment']?.toString(),
      requestedAt: json['requested_at']?.toString() ?? '',
      decidedAt: json['decided_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employee_name': employeeName,
      'request_type': requestType,
      'request_type_display': requestTypeDisplay,
      'status': status,
      'status_display': statusDisplay,
      'reason': reason,
      'manager_comment': managerComment,
      'requested_at': requestedAt,
      'decided_at': decidedAt,
    };
  }
}
