import 'dart:convert';

/// أداة آمنة لفك تشفير والتحقق من صلاحية توكنات الـ JWT دون الحاجة لمكتبات إضافية
class JwtDecoder {
  /// فك تشفير حمولة التوكن (JWT Payload)
  static Map<String, dynamic>? decode(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final normalized = base64.normalize(parts[1]);
      final payloadString = utf8.decode(base64Url.decode(normalized));
      return jsonDecode(payloadString) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// التحقق مما إذا كان التوكن منتهي الصلاحية أم ما زال صالحاً وشغالاً
  static bool isExpired(String token) {
    final trimmed = token.trim();
    if (trimmed.isEmpty) return true;

    final payload = decode(trimmed);
    if (payload == null) {
      // إذا لم يكن بصيغة JWT قياسية (مثل توكنات بسيطة)، لا نعتبره منتهياً تلقائياً إلا إذا كان فارغاً
      return false;
    }

    final exp = payload['exp'];
    if (exp == null) return false;

    final expSeconds = exp is int ? exp : int.tryParse(exp.toString());
    if (expSeconds == null) return false;

    final expirationDate = DateTime.fromMillisecondsSinceEpoch(expSeconds * 1000);
    // نعتبر التوكن منتهياً قبل 30 ثانية من موعده الفعلي لحماية الاتصالات الجارية
    return DateTime.now().isAfter(expirationDate.subtract(const Duration(seconds: 30)));
  }

  /// استخراج تاريخ ووقت انتهاء الصلاحية الدقيق
  static DateTime? getExpirationDate(String token) {
    final payload = decode(token);
    if (payload == null) return null;
    final exp = payload['exp'];
    if (exp == null) return null;
    final expSeconds = exp is int ? exp : int.tryParse(exp.toString());
    if (expSeconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(expSeconds * 1000);
  }
}
