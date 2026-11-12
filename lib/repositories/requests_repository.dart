import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/api_endpoints.dart';
import '../core/errors/error_handler.dart';
import '../core/network/api_client.dart';
import '../core/providers/core_providers.dart';
import '../core/services/storage_service.dart';
import '../models/employee_request_model.dart';

abstract class RequestsRepository {
  Future<List<EmployeeRequestModel>> getRequests();
  Future<EmployeeRequestModel> submitRequest({
    required String requestType,
    required String reason,
    Map<String, dynamic>? extraData,
  });
}

class RequestsRepositoryImpl implements RequestsRepository {
  final ApiClient _api;
  final StorageService _storage;

  RequestsRepositoryImpl(this._api, this._storage);

  @override
  Future<List<EmployeeRequestModel>> getRequests() async {
    try {
      final response = await _api.get(ApiEndpoints.employeeRequests);
      final raw = response.data;
      final list = (raw is Map && raw.containsKey('results') ? raw['results'] : raw) as List;
      final models = list
          .map((item) => EmployeeRequestModel.fromJson(item as Map<String, dynamic>))
          .toList();
      await _storage.saveCachedEmployeeRequests(models.map((m) => m.toJson()).toList());
      return models;
    } catch (e) {
      final cached = _storage.getCachedEmployeeRequests();
      if (cached.isNotEmpty) {
        return cached.map((item) => EmployeeRequestModel.fromJson(item)).toList();
      }
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<EmployeeRequestModel> submitRequest({
    required String requestType,
    required String reason,
    Map<String, dynamic>? extraData,
  }) async {
    try {
      final response = await _api.post(
        ApiEndpoints.employeeRequests,
        data: {
          'request_type': requestType,
          'reason': reason.trim(),
          'request_data': extraData ?? {},
        },
      );
      final model = EmployeeRequestModel.fromJson(response.data as Map<String, dynamic>);
      
      // تحديث الكاش المحلي فورياً بالطلب الجديد
      final cached = _storage.getCachedEmployeeRequests();
      cached.insert(0, model.toJson());
      await _storage.saveCachedEmployeeRequests(cached);
      
      return model;
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }
}

final requestsRepositoryProvider = Provider<RequestsRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  final storage = ref.watch(storageServiceProvider);
  return RequestsRepositoryImpl(api, storage);
});
