import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/join_request_model.dart';
import '../../repositories/organization_repository.dart';
import 'organization_state.dart';

class OrganizationController extends Notifier<OrganizationState> {
  late final OrganizationRepository _repo;

  @override
  OrganizationState build() {
    _repo = ref.watch(organizationRepositoryProvider);
    return const OrganizationState();
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  // 1. جلب قائمة المنشآت النشطة وأكوادها عبر الـ Repository
  Future<void> fetchAvailableOrganizations() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final list = await _repo.getAvailableOrganizations();
      state = state.copyWith(
        isLoading: false,
        organizations: list,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // 2. التحقق من حالة الانضمام للموظف
  Future<void> checkJoinStatus() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final data = await _repo.getJoinStatus();

      final isJoined = data['is_joined'] as bool? ?? false;
      String? currentOrgName;
      if (data['current_organization'] is Map) {
        currentOrgName = data['current_organization']['name']?.toString();
      }

      JoinRequestModel? pending;
      if (data['pending_request'] is Map) {
        pending = JoinRequestModel.fromJson(data['pending_request'] as Map<String, dynamic>);
      }

      final allList = (data['all_requests'] as List? ?? [])
          .map((item) => JoinRequestModel.fromJson(item as Map<String, dynamic>))
          .toList();

      state = state.copyWith(
        isLoading: false,
        isJoined: isJoined,
        currentOrgName: currentOrgName,
        pendingRequest: pending,
        clearPendingRequest: pending == null,
        allRequests: allList,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // 3. إرسال طلب انضمام لمنشأة
  Future<bool> sendJoinRequest({required String organizationCode, String? notes}) async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);

    try {
      final newReq = await _repo.sendJoinRequest(
        organizationCode: organizationCode,
        notes: notes,
      );

      state = state.copyWith(
        isLoading: false,
        pendingRequest: newReq,
        allRequests: [newReq, ...state.allRequests],
        successMessage: 'تم إرسال طلب الانضمام بنجاح وبانتظار موافقة المدير.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }
}
