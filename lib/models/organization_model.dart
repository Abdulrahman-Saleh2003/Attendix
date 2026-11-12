class OrganizationModel {
  final String id;
  final String name;
  final String code;
  final String? adminName;

  OrganizationModel({
    required this.id,
    required this.name,
    required this.code,
    this.adminName,
  });

  factory OrganizationModel.fromJson(Map<String, dynamic> json) {
    return OrganizationModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      adminName: json['admin_name']?.toString(),
    );
  }
}
