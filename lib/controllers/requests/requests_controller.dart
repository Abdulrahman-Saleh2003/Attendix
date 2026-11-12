import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/core_providers.dart';
import '../../core/services/storage_service.dart';
import '../../models/employee_request_model.dart';
import '../../repositories/requests_repository.dart';
import 'requests_state.dart';

class RequestsController extends Notifier<RequestsState> {
  late final RequestsRepository _repo;
  late final StorageService _storage;

  @override
  RequestsState build() {
    _repo = ref.watch(requestsRepositoryProvider);
    _storage = ref.watch(storageServiceProvider);

    final cached = _storage.getCachedEmployeeRequests();
    return RequestsState(
      requests: cached.map((e) => EmployeeRequestModel.fromJson(e)).toList(),
    );
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  // 1. جلب قائمة طلبات الموظف عبر الـ Repository
  Future<void> fetchRequests() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final list = await _repo.getRequests();
      state = state.copyWith(
        isLoading: false,
        requests: list,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // 2. إرسال طلب جديد (مغادرة مبكرة، إجازة، تصحيح، تغيير جهاز)
  Future<bool> submitRequest({
    required String requestType,
    required String reason,
    Map<String, dynamic>? extraData,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true);

    try {
      final newReq = await _repo.submitRequest(
        requestType: requestType,
        reason: reason,
        extraData: extraData,
      );

      state = state.copyWith(
        isSubmitting: false,
        requests: [newReq, ...state.requests],
        successMessage: 'تم إرسال الطلب بنجاح، وهو قيد مراجعة الإدارة.',
      );

      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }
}
