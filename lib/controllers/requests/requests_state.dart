import '../../models/employee_request_model.dart';

class RequestsState {
  final bool isLoading;
  final bool isSubmitting;
  final List<EmployeeRequestModel> requests;
  final String? errorMessage;
  final String? successMessage;

  const RequestsState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.requests = const [],
    this.errorMessage,
    this.successMessage,
  });

  RequestsState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    List<EmployeeRequestModel>? requests,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return RequestsState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      requests: requests ?? this.requests,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}
