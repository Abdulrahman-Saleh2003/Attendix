import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../services/storage_service.dart';

class ApiClient {
  final StorageService _storage;
  late final Dio dio;

  ApiClient(this._storage) {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // إضافة Interceptor لإرفاق التوكن التلقائي
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _storage.accessToken;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          // تجديد التوكن تلقائياً في الخلفية عند انتهاء صلاحيته (401)
          if (e.response?.statusCode == 401 &&
              _storage.refreshToken != null &&
              !_storage.isRefreshTokenExpired) {
            try {
              final refreshDio = Dio(
                BaseOptions(
                  baseUrl: ApiEndpoints.baseUrl,
                  connectTimeout: const Duration(seconds: 10),
                  receiveTimeout: const Duration(seconds: 10),
                ),
              );
              final res = await refreshDio.post(
                ApiEndpoints.tokenRefresh,
                data: {'refresh': _storage.refreshToken},
              );
              if (res.statusCode == 200 && res.data != null) {
                final newAccess = res.data['access']?.toString();
                final newRefresh = res.data['refresh']?.toString() ?? _storage.refreshToken;
                if (newAccess != null && newRefresh != null) {
                  await _storage.saveTokens(access: newAccess, refresh: newRefresh);
                  // إعادة إرسال الطلب الأصلي بالتوكن الجديد
                  e.requestOptions.headers['Authorization'] = 'Bearer $newAccess';
                  final retryResponse = await dio.fetch(e.requestOptions);
                  return handler.resolve(retryResponse);
                }
              }
            } catch (_) {
              // إذا تعذر التجديد نستمر في تمرير الخطأ
            }
          }
          return handler.next(e);
        },
      ),
    );
  }

  // GET
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.get(path, queryParameters: queryParameters, options: options);
  }

  // POST
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.post(path, data: data, queryParameters: queryParameters, options: options);
  }

  // PATCH
  Future<Response> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.patch(path, data: data, queryParameters: queryParameters, options: options);
  }

  // DELETE
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.delete(path, data: data, queryParameters: queryParameters, options: options);
  }

  // معالجة رسائل الخطأ واستخراج النص العربي الواضح
  static String extractErrorMessage(dynamic error) {
    if (error is DioException) {
      if (error.response?.data != null) {
        final data = error.response!.data;
        if (data is Map) {
          if (data.containsKey('detail')) return data['detail'].toString();
          if (data.containsKey('error')) return data['error'].toString();
          if (data.containsKey('non_field_errors')) {
            final list = data['non_field_errors'];
            if (list is List && list.isNotEmpty) return list.first.toString();
          }
          final firstKey = data.keys.first;
          final firstVal = data[firstKey];
          if (firstVal is List && firstVal.isNotEmpty) {
            return '$firstKey: ${firstVal.first}';
          }
          return data.toString();
        }
      }
      if (error.type == DioExceptionType.connectionTimeout || error.type == DioExceptionType.receiveTimeout) {
        return 'انتهت مهلة الاتصال بالخادم، يرجى التحقق من الشبكة.';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'تعذر الاتصال بالخادم، تأكد من تشغيل الباك إند أو الاتصال بالإنترنت.';
      }
    }
    return error.toString();
  }
}
