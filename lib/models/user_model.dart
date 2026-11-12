class UserModel {
  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final String role; // SUPER_ADMIN, ADMIN, DEPUTY_ADMIN, EMPLOYEE
  final String accountStatus; // PENDING, ACTIVE, SUSPENDED, REJECTED
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;
  final String? employeeCode;
  final String? jobTitle;
  final String? createdAt;

  UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone,
    required this.role,
    required this.accountStatus,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
    this.employeeCode,
    this.jobTitle,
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

  factory UserModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? orgMap;
    if (json['organization'] is Map) {
      orgMap = json['organization'] as Map<String, dynamic>;
    }

    return UserModel(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? json['fullName']?.toString() ?? '',
      phone: json['phone']?.toString(),
      role: json['role']?.toString() ?? 'EMPLOYEE',
      accountStatus: json['account_status']?.toString() ?? json['accountStatus']?.toString() ?? 'PENDING',
      organizationId: orgMap?['id']?.toString() ?? json['organization_id']?.toString(),
      organizationName: orgMap?['name']?.toString() ?? json['organization_name']?.toString(),
      organizationCode: orgMap?['code']?.toString() ?? json['organization_code']?.toString(),
      employeeCode: json['employee_code']?.toString() ?? json['employeeCode']?.toString(),
      jobTitle: json['job_title']?.toString() ?? json['jobTitle']?.toString(),
      createdAt: json['created_at']?.toString() ?? json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'phone': phone,
      'role': role,
      'account_status': accountStatus,
      'organization_id': organizationId,
      'organization_name': organizationName,
      'organization_code': organizationCode,
      'employee_code': employeeCode,
      'job_title': jobTitle,
    };
  }
}
