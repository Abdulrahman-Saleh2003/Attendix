import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/api_endpoints.dart';
import '../core/errors/error_handler.dart';
import '../core/network/api_client.dart';
import '../core/providers/core_providers.dart';
import '../models/join_request_model.dart';
import '../models/organization_model.dart';

abstract class OrganizationRepository {
  Future<List<OrganizationModel>> getAvailableOrganizations();
  Future<Map<String, dynamic>> getJoinStatus();
  Future<JoinRequestModel> sendJoinRequest({required String organizationCode, String? notes});
}

class OrganizationRepositoryImpl implements OrganizationRepository {
  final ApiClient _api;

  OrganizationRepositoryImpl(this._api);

  @override
  Future<List<OrganizationModel>> getAvailableOrganizations() async {
    try {
      final response = await _api.get(ApiEndpoints.availableOrganizations);
      final list = (response.data as List)
          .map((item) => OrganizationModel.fromJson(item as Map<String, dynamic>))
          .toList();
      return list;
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getJoinStatus() async {
    try {
      final response = await _api.get(ApiEndpoints.joinRequests);
      return response.data as Map<String, dynamic>;
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  @override
  Future<JoinRequestModel> sendJoinRequest({required String organizationCode, String? notes}) async {
    try {
      final response = await _api.post(
        ApiEndpoints.joinRequests,
        data: {
          'organization_code': organizationCode.trim(),
          'notes': notes?.trim() ?? '',
        },
      );
      final data = response.data as Map<String, dynamic>;
      return JoinRequestModel.fromJson(data['request'] as Map<String, dynamic>);
    } catch (e) {
      throw ErrorHandler.handle(e);
    }
  }
}

final organizationRepositoryProvider = Provider<OrganizationRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return OrganizationRepositoryImpl(api);
});
