class AttendanceEventModel {
  final String id;
  final String? employeeName;
  final String? employeeCode;
  final String eventType; // CHECK_IN, CHECK_OUT, BREAK_OUT, BREAK_IN
  final String eventTypeDisplay;
  final String serverTimestamp;
  final double? distanceM;
  final double? latitude;
  final double? longitude;
  final String verificationStatus; // ACCEPTED, REJECTED, REVIEW_REQUIRED
  final String verificationStatusDisplay;
  final String? failureReason;
  final String? worksiteName;
  final String? idempotencyKey;

  // تفاصيل مدة الدوام الفعلي والتلوين التنبيهي
  final int? workedMinutes;
  final String? workedDurationDisplay;
  final String? durationStatus; // FULL_DAY, PARTIAL_DAY, SHORT_DAY, ON_DUTY, ABSENT, INCOMPLETE
  final String? durationStatusDisplay;
  final String? statusColor; // GREEN, ORANGE, YELLOW, RED, BLUE
  final String? shiftSummary;

  AttendanceEventModel({
    required this.id,
    this.employeeName,
    this.employeeCode,
    required this.eventType,
    required this.eventTypeDisplay,
    required this.serverTimestamp,
    this.distanceM,
    this.latitude,
    this.longitude,
    required this.verificationStatus,
    required this.verificationStatusDisplay,
    this.failureReason,
    this.worksiteName,
    this.idempotencyKey,
    this.workedMinutes,
    this.workedDurationDisplay,
    this.durationStatus,
    this.durationStatusDisplay,
    this.statusColor,
    this.shiftSummary,
  });

  bool get isAccepted => verificationStatus == 'ACCEPTED';
  bool get isReviewRequired => verificationStatus == 'REVIEW_REQUIRED';
  bool get isRejected => verificationStatus == 'REJECTED';
  bool get isPendingSync => verificationStatus == 'PENDING_SYNC';

  /// هل الحركة خارج نطاق العمل أو غير محسوبة وتستوجب اللون الأحمر؟
  bool get isOutOfBounds =>
      !isAccepted &&
      (isRejected ||
          isReviewRequired ||
          (failureReason != null && failureReason!.contains('خارج')) ||
          (distanceM != null && distanceM! > 150));

  bool get isCheckIn => eventType == 'CHECK_IN';
  bool get isCheckOut => eventType == 'CHECK_OUT';

  // تصنيفات الدوام بالألوان للمدير
  bool get isFullDay => statusColor == 'GREEN' || durationStatus == 'FULL_DAY';
  bool get isPartialDay => statusColor == 'ORANGE' || durationStatus == 'PARTIAL_DAY';
  bool get isShortDay => statusColor == 'YELLOW' || durationStatus == 'SHORT_DAY';
  bool get isAbsentDay => statusColor == 'RED' || durationStatus == 'ABSENT';
  bool get isOnDuty => statusColor == 'BLUE' || durationStatus == 'ON_DUTY';

  factory AttendanceEventModel.fromJson(Map<String, dynamic> json) {
    final emp = json['employee'] is Map ? json['employee'] as Map<String, dynamic> : null;

    return AttendanceEventModel(
      id: json['id']?.toString() ?? '',
      employeeName: emp?['full_name']?.toString() ?? json['employee_name']?.toString(),
      employeeCode: emp?['employee_code']?.toString() ?? json['employee_code']?.toString(),
      eventType: json['event_type']?.toString() ?? '',
      eventTypeDisplay: json['event_type_display']?.toString() ?? json['event_type']?.toString() ?? '',
      serverTimestamp: json['server_timestamp']?.toString() ?? json['created_at']?.toString() ?? '',
      distanceM: json['distance_m'] != null ? double.tryParse(json['distance_m'].toString()) : null,
      latitude: json['latitude'] != null ? double.tryParse(json['latitude'].toString()) : null,
      longitude: json['longitude'] != null ? double.tryParse(json['longitude'].toString()) : null,
      verificationStatus: json['verification_status']?.toString() ?? 'ACCEPTED',
      verificationStatusDisplay: json['verification_status_display']?.toString() ?? '',
      failureReason: json['failure_reason']?.toString(),
      worksiteName: json['worksite_name']?.toString(),
      idempotencyKey: json['idempotency_key']?.toString(),
      workedMinutes: json['worked_minutes'] != null ? int.tryParse(json['worked_minutes'].toString()) : null,
      workedDurationDisplay: json['worked_duration_display']?.toString(),
      durationStatus: json['duration_status']?.toString(),
      durationStatusDisplay: json['duration_status_display']?.toString(),
      statusColor: json['status_color']?.toString(),
      shiftSummary: json['shift_summary']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employee_name': employeeName,
      'employee_code': employeeCode,
      'event_type': eventType,
      'event_type_display': eventTypeDisplay,
      'server_timestamp': serverTimestamp,
      'distance_m': distanceM,
      'latitude': latitude,
      'longitude': longitude,
      'verification_status': verificationStatus,
      'verification_status_display': verificationStatusDisplay,
      'failure_reason': failureReason,
      'worksite_name': worksiteName,
      'idempotency_key': idempotencyKey,
      'worked_minutes': workedMinutes,
      'worked_duration_display': workedDurationDisplay,
      'duration_status': durationStatus,
      'duration_status_display': durationStatusDisplay,
      'status_color': statusColor,
      'shift_summary': shiftSummary,
    };
  }
}

class DashboardStatsModel {
  final String date;
  final int totalEmployees;
  final int presentToday;
  final int absentToday;
  final int pendingRequests;
  final int pendingDevices;
  final int pendingEmployeeAccounts;
  final int outOfBoundsToday;

  DashboardStatsModel({
    required this.date,
    required this.totalEmployees,
    required this.presentToday,
    required this.absentToday,
    required this.pendingRequests,
    required this.pendingDevices,
    required this.pendingEmployeeAccounts,
    this.outOfBoundsToday = 0,
  });

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      date: json['date']?.toString() ?? '',
      totalEmployees: (json['total_employees'] as num?)?.toInt() ?? 0,
      presentToday: (json['present_today'] as num?)?.toInt() ?? 0,
      absentToday: (json['absent_today'] as num?)?.toInt() ?? 0,
      pendingRequests: (json['pending_requests'] as num?)?.toInt() ?? 0,
      pendingDevices: (json['pending_devices'] as num?)?.toInt() ?? 0,
      pendingEmployeeAccounts: (json['pending_employee_accounts'] as num?)?.toInt() ?? 0,
      outOfBoundsToday: (json['out_of_bounds_today'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'total_employees': totalEmployees,
      'present_today': presentToday,
      'absent_today': absentToday,
      'pending_requests': pendingRequests,
      'pending_devices': pendingDevices,
      'pending_employee_accounts': pendingEmployeeAccounts,
      'out_of_bounds_today': outOfBoundsToday,
    };
  }
}
