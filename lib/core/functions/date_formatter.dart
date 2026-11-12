import 'package:intl/intl.dart';

/// دوال مساعدة لتنسيق التواريخ والأوقات باللغة العربية
class DateFormatter {
  static String formatFullDate(DateTime dateTime) {
    return DateFormat('EEEE، d MMMM yyyy', 'ar').format(dateTime);
  }

  static String formatDate(DateTime dateTime) {
    return DateFormat('d MMMM yyyy', 'ar').format(dateTime);
  }

  static String formatTime(DateTime dateTime) {
    return DateFormat('hh:mm a', 'ar').format(dateTime);
  }

  static String formatIsoToTime(String isoString) {
    final dt = DateTime.tryParse(isoString);
    if (dt == null) return isoString;
    return formatTime(dt);
  }

  static String formatIsoToDate(String isoString) {
    final dt = DateTime.tryParse(isoString);
    if (dt == null) return isoString;
    return formatDate(dt);
  }
}
