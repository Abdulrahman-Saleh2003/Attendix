import 'device_model.dart';

class UserModel {
  final String id;
  final String? employeeId;
  final String email;
  final String fullName;
  final String? phone;
  final String role; // SUPER_ADMIN, ADMIN, DEPUTY_ADMIN, EMPLOYEE
  final String accountStatus; // PENDING, ACTIVE, SUSPENDED, REJECTED
  final bool isUserActive;
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;
  final String? employeeCode;
  final String? jobTitle;
  final String? departmentName;
  final String? worksiteName;
  final bool hasPendingJoinRequest;
  final String? pendingOrganizationName;
  final String? pendingOrganizationCode;
  final List<DeviceModel> devices;
  final Map<String, dynamic>? attendanceSummary;
  final String? createdAt;

  UserModel({
    required this.id,
    this.employeeId,
    required this.email,
    required this.fullName,
    this.phone,
    required this.role,
    required this.accountStatus,
    this.isUserActive = true,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
    this.employeeCode,
    this.jobTitle,
    this.departmentName,
    this.worksiteName,
    this.hasPendingJoinRequest = false,
    this.pendingOrganizationName,
    this.pendingOrganizationCode,
    this.devices = const [],
    this.attendanceSummary,
    this.createdAt,
  });

  bool get isSuperAdmin => role == 'SUPER_ADMIN';
  bool get isAdmin => role == 'ADMIN' || role == 'SUPER_ADMIN';
  bool get isDeputy => role == 'DEPUTY_ADMIN';
  bool get isEmployee => role == 'EMPLOYEE' || role == 'DEPUTY_ADMIN';
  bool get isActive => accountStatus == 'ACTIVE' || accountStatus == 'APPROVED';
  bool get isPending => accountStatus == 'PENDING';
  bool get isRejected => accountStatus == 'REJECTED';
  bool get isSuspended => accountStatus == 'SUSPENDED';

  UserModel copyWith({
    String? accountStatus,
    bool? isUserActive,
    String? employeeCode,
    String? organizationId,
    String? organizationName,
    String? organizationCode,
    bool? hasPendingJoinRequest,
  }) {
    return UserModel(
      id: id,
      employeeId: employeeId,
      email: email,
      fullName: fullName,
      phone: phone,
      role: role,
      accountStatus: accountStatus ?? this.accountStatus,
      isUserActive: isUserActive ?? this.isUserActive,
      organizationId: organizationId ?? this.organizationId,
      organizationName: organizationName ?? this.organizationName,
      organizationCode: organizationCode ?? this.organizationCode,
      employeeCode: employeeCode ?? this.employeeCode,
      jobTitle: jobTitle,
      departmentName: departmentName,
      worksiteName: worksiteName,
      hasPendingJoinRequest: hasPendingJoinRequest ?? this.hasPendingJoinRequest,
      pendingOrganizationName: pendingOrganizationName,
      pendingOrganizationCode: pendingOrganizationCode,
      devices: devices,
      attendanceSummary: attendanceSummary,
      createdAt: createdAt,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? orgMap;
    if (json['organization'] is Map) {
      orgMap = json['organization'] as Map<String, dynamic>;
    }

    Map<String, dynamic>? deptMap;
    if (json['department'] is Map) {
      deptMap = json['department'] as Map<String, dynamic>;
    }

    Map<String, dynamic>? siteMap;
    if (json['assigned_worksite'] is Map) {
      siteMap = json['assigned_worksite'] as Map<String, dynamic>;
    }

    final devicesList = (json['devices'] as List? ?? [])
        .whereType<Map>()
        .map((d) => DeviceModel.fromJson(Map<String, dynamic>.from(d)))
        .toList();

    Map<String, dynamic>? summaryMap;
    if (json['attendance_summary'] is Map) {
      summaryMap = Map<String, dynamic>.from(json['attendance_summary'] as Map);
    }

    return UserModel(
      id: json['id']?.toString() ?? '',
      employeeId: json['employee_id']?.toString(),
      email: json['email']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? json['fullName']?.toString() ?? '',
      phone: json['phone']?.toString(),
      role: json['role']?.toString() ?? 'EMPLOYEE',
      accountStatus: json['account_status']?.toString() ?? json['accountStatus']?.toString() ?? 'PENDING',
      isUserActive: (json['user_is_active'] ?? json['is_active'] ?? true) == true,
      organizationId: orgMap?['id']?.toString() ??
          json['organization_id']?.toString() ??
          (json['organization'] is String ? json['organization'] as String : null),
      organizationName: orgMap?['name']?.toString() ?? json['organization_name']?.toString(),
      organizationCode: orgMap?['code']?.toString() ?? json['organization_code']?.toString(),
      employeeCode: json['employee_code']?.toString() ?? json['employeeCode']?.toString(),
      jobTitle: json['job_title']?.toString() ?? json['jobTitle']?.toString(),
      departmentName: deptMap?['name']?.toString() ?? json['department_name']?.toString(),
      worksiteName: siteMap?['name']?.toString() ?? json['worksite_name']?.toString(),
      hasPendingJoinRequest: json['has_pending_join_request'] == true,
      pendingOrganizationName: json['pending_organization_name']?.toString(),
      pendingOrganizationCode: json['pending_organization_code']?.toString(),
      devices: devicesList,
      attendanceSummary: summaryMap,
      createdAt: json['created_at']?.toString() ?? json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employee_id': employeeId,
      'email': email,
      'full_name': fullName,
      'phone': phone,
      'role': role,
      'account_status': accountStatus,
      'is_active': isUserActive,
      'organization_id': organizationId,
      'organization_name': organizationName,
      'organization_code': organizationCode,
      'employee_code': employeeCode,
      'job_title': jobTitle,
      'department_name': departmentName,
      'worksite_name': worksiteName,
      'has_pending_join_request': hasPendingJoinRequest,
      'pending_organization_name': pendingOrganizationName,
      'pending_organization_code': pendingOrganizationCode,
      'devices': devices.map((d) => d.toJson()).toList(),
      'attendance_summary': attendanceSummary,
      'created_at': createdAt,
    };
  }
}
