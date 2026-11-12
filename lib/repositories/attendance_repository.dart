import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/api_endpoints.dart';
import '../core/errors/error_handler.dart';
import '../core/errors/failure.dart';
import '../core/network/api_client.dart';
import '../core/providers/core_providers.dart';
import '../core/services/biometric_service.dart';
import '../core/services/device_service.dart';
import '../core/services/location_service.dart';
import '../core/services/storage_service.dart';
import '../models/attendance_model.dart';

class AttendancePunchResult {
  final AttendanceEventModel event;
  final String? detail;
  final bool isOffline;

  AttendancePunchResult({
    required this.event,
    this.detail,
    this.isOffline = false,
  });
}

abstract class AttendanceRepository {
  Future<AttendancePunchResult> punch({required String eventType});
  Future<List<AttendanceEventModel>> getHistory();
  Future<int> syncOfflineQueue();
  int getPendingOfflineCount();
}

class AttendanceRepositoryImpl implements AttendanceRepository {
  final ApiClient _api;
  final LocationService _location;
  final BiometricService _biometric;
  final DeviceService _device;
  final StorageService _storage;

  AttendanceRepositoryImpl(
    this._api,
    this._location,
    this._biometric,
    this._device,
    this._storage,
  );

  @override
  int getPendingOfflineCount() => _storage.pendingOfflineRecordsCount;

  @override
  Future<AttendancePunchResult> punch({required String eventType}) async {
    try {
      // 1. التحقق البيومتري (بصمة الإصبع أو الوجه) - يعمل محلياً 100% دون إنترنت
      final authOk = await _biometric.authenticate(
        reason: 'يرجى تأكيد بصمتك لإتمام تسجيل ${_getEventTypeDisplay(eventType)}',
      );
      if (!authOk) {
        throw const BiometricFailure('فشلت المصادقة البيومترية، يرجى المحاولة مجدداً.');
      }

      // 2. جلب الموقع الجغرافي GPS - يعمل محلياً عبر قمر الـ GPS دون حاجة لإنترنت
      final loc = await _location.getCurrentLocation();
      if (!loc.isSuccess) {
        throw LocationFailure(loc.error ?? 'تعذر التقاط الموقع بدقة كافية.');
      }

      // 3. جلب بيانات الجهاز ومفتاح منع التكرار وتوقيت الجهاز الفعلي
      final dev = await _device.getDeviceInfo();
      final idempotencyKey = const Uuid().v4();
      final clientTimestamp = DateTime.now().toUtc().toIso8601String();

      final payload = {
        'event_type': eventType,
        'installation_id': dev.installationId,
        'latitude': loc.latitude,
        'longitude': loc.longitude,
        'accuracy_m': loc.accuracy.round(),
        'biometric_method': 'LOCAL_BIOMETRIC',
        'idempotency_key': idempotencyKey,
        'client_timestamp': clientTimestamp,
      };

      try {
        // 4. محاولة إرسال الطلب للخادم (Online)
        final response = await _api.post(
          ApiEndpoints.recordAttendance,
          data: payload,
        );

        final data = response.data as Map<String, dynamic>;
        final eventData = data['event'] as Map<String, dynamic>;
        final eventModel = AttendanceEventModel.fromJson(eventData);

        // إذا كان هناك حركات مسجلة أوفلاين مسبقاً، تتم مزامنتها تلقائياً
        syncOfflineQueue();

        return AttendancePunchResult(
          event: eventModel,
          detail: data['detail']?.toString(),
          isOffline: false,
        );
      } on DioException catch (dioErr) {
        // إذا كان الخطأ انقطاع الاتصال بالإنترنت، نسجل الحركة محلياً أوفلاين
        if (_isNetworkOrOfflineError(dioErr)) {
          await _storage.saveOfflineAttendanceRecord(payload);

          final offlineEvent = AttendanceEventModel(
            id: idempotencyKey,
            eventType: eventType,
            eventTypeDisplay: _getEventTypeDisplay(eventType),
            serverTimestamp: DateTime.now().toIso8601String(),
            distanceM: 0.0,
            latitude: loc.latitude,
            longitude: loc.longitude,
            verificationStatus: 'PENDING_SYNC',
            verificationStatusDisplay: 'في انتظار المزامنة التلقائية',
            failureReason: 'تم تسجيل الحركة محلياً بنجاح (وضع أوفلاين)',
            worksiteName: 'المقر المعتمد',
            idempotencyKey: idempotencyKey,
          );

          return AttendancePunchResult(
            event: offlineEvent,
            detail: 'تم تسجيل بصمتك محلياً بنجاح دون إنترنت 📴 وسيتم مزامنتها تلقائياً مع السيرفر فور توفر الاتصال.',
            isOffline: true,
          );
        }
        rethrow;
      }
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<int> syncOfflineQueue() async {
    final queue = _storage.getOfflineAttendanceQueue();
    if (queue.isEmpty) return 0;

    int syncedCount = 0;
    queue.sort((a, b) {
      final tA = a['client_timestamp']?.toString() ?? '';
      final tB = b['client_timestamp']?.toString() ?? '';
      return tA.compareTo(tB);
    });

    final queueCopy = List<Map<String, dynamic>>.from(queue);

    for (final item in queueCopy) {
      final key = item['idempotency_key']?.toString();
      if (key == null) continue;

      try {
        final response = await _api.post(
          ApiEndpoints.recordAttendance,
          data: item,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          await _storage.removeOfflineAttendanceRecord(key);
          syncedCount++;
        }
      } on DioException catch (e) {
        if (e.response?.statusCode == 400) {
          final data = e.response?.data;
          final status = data is Map ? data['verification_status']?.toString() : null;
          if (status == 'ALREADY_CHECKED_IN' ||
              status == 'ALREADY_CHECKED_OUT' ||
              status == 'REJECTED') {
            await _storage.removeOfflineAttendanceRecord(key);
          }
        } else if (_isNetworkOrOfflineError(e)) {
          break; // لا زال غير متصل بالإنترنت
        }
      } catch (_) {
        // تجاهل للمتابعة
      }
    }

    return syncedCount;
  }

  @override
  Future<List<AttendanceEventModel>> getHistory() async {
    try {
      final response = await _api.get(ApiEndpoints.myAttendanceHistory);
      final raw = response.data;
      final list = (raw is Map && raw.containsKey('results') ? raw['results'] : raw) as List;
      final serverEvents = list
          .map((item) => AttendanceEventModel.fromJson(item as Map<String, dynamic>))
          .toList();

      await _storage.saveCachedAttendanceHistory(serverEvents.map((e) => e.toJson()).toList());

      return _mergeOfflineAndServerEvents(serverEvents);
    } on DioException catch (e) {
      if (_isNetworkOrOfflineError(e)) {
        final cached = _storage.getCachedAttendanceHistory();
        final cachedEvents = cached.map((item) => AttendanceEventModel.fromJson(item)).toList();
        return _mergeOfflineAndServerEvents(cachedEvents);
      }
      throw ErrorHandler.handle(e);
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  List<AttendanceEventModel> _mergeOfflineAndServerEvents(List<AttendanceEventModel> serverEvents) {
    final queue = _storage.getOfflineAttendanceQueue();
    if (queue.isEmpty) return serverEvents;

    final offlineEvents = queue.map((item) {
      final type = item['event_type']?.toString() ?? 'CHECK_IN';
      final key = item['idempotency_key']?.toString() ?? '';
      return AttendanceEventModel(
        id: key,
        eventType: type,
        eventTypeDisplay: _getEventTypeDisplay(type),
        serverTimestamp: item['client_timestamp']?.toString() ?? DateTime.now().toIso8601String(),
        distanceM: 0.0,
        latitude: double.tryParse(item['latitude']?.toString() ?? '0'),
        longitude: double.tryParse(item['longitude']?.toString() ?? '0'),
        verificationStatus: 'PENDING_SYNC',
        verificationStatusDisplay: 'في انتظار المزامنة التلقائية',
        failureReason: 'تم تسجيل الحركة محلياً (وضع أوفلاين)',
        worksiteName: 'المقر المعتمد',
        idempotencyKey: key,
      );
    }).toList();

    return [...offlineEvents, ...serverEvents];
  }

  bool _isNetworkOrOfflineError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return true;
    }
    if (e.error is SocketException || (e.error != null && e.error.toString().contains('SocketException'))) {
      return true;
    }
    return e.response == null;
  }

  String _getEventTypeDisplay(String type) {
    switch (type) {
      case 'CHECK_IN':
        return 'تسجيل حضور';
      case 'CHECK_OUT':
        return 'تسجيل انصراف';
      case 'BREAK_OUT':
        return 'خروج استراحة';
      case 'BREAK_IN':
        return 'عودة من استراحة';
      default:
        return type;
    }
  }
}

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  final location = ref.watch(locationServiceProvider);
  final biometric = ref.watch(biometricServiceProvider);
  final device = ref.watch(deviceServiceProvider);
  final storage = ref.watch(storageServiceProvider);

  return AttendanceRepositoryImpl(api, location, biometric, device, storage);
});
