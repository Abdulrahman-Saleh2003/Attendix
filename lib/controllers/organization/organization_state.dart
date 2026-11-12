import '../../models/organization_model.dart';
import '../../models/join_request_model.dart';

class OrganizationState {
  final bool isLoading;
  final List<OrganizationModel> organizations;
  final JoinRequestModel? pendingRequest;
  final List<JoinRequestModel> allRequests;
  final bool isJoined;
  final String? currentOrgName;
  final String? errorMessage;
  final String? successMessage;

  const OrganizationState({
    this.isLoading = false,
    this.organizations = const [],
    this.pendingRequest,
    this.allRequests = const [],
    this.isJoined = false,
    this.currentOrgName,
    this.errorMessage,
    this.successMessage,
  });

  OrganizationState copyWith({
    bool? isLoading,
    List<OrganizationModel>? organizations,
    JoinRequestModel? pendingRequest,
    List<JoinRequestModel>? allRequests,
    bool? isJoined,
    String? currentOrgName,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
    bool clearPendingRequest = false,
  }) {
    return OrganizationState(
      isLoading: isLoading ?? this.isLoading,
      organizations: organizations ?? this.organizations,
      pendingRequest: clearPendingRequest ? null : (pendingRequest ?? this.pendingRequest),
      allRequests: allRequests ?? this.allRequests,
      isJoined: isJoined ?? this.isJoined,
      currentOrgName: currentOrgName ?? this.currentOrgName,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}
