/// بيانات ثابتة وخيارات القوائم المنسدلة في التطبيق
class StaticData {
  // خيارات أنواع طلبات الموظفين
  static const List<Map<String, String>> requestTypes = [
    {'value': 'EARLY_LEAVE', 'label': 'مغادرة مبكرة'},
    {'value': 'VACATION', 'label': 'طلب إجازة'},
    {'value': 'CORRECTION', 'label': 'تصحيح بصمة'},
    {'value': 'DEVICE_CHANGE', 'label': 'تغيير هاتف معتمد'},
  ];

  // أدوار النظام
  static const List<Map<String, String>> systemRoles = [
    {'value': 'EMPLOYEE', 'label': 'موظف'},
    {'value': 'DEPUTY_ADMIN', 'label': 'معاون مدير'},
    {'value': 'ADMIN', 'label': 'مدير منشأة'},
    {'value': 'SUPER_ADMIN', 'label': 'سوبر أدمن'},
  ];
}
