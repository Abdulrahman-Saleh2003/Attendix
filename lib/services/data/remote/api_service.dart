import '../../../core/network/api_client.dart';

/// طبقة وسيطة لمصادر البيانات البعيدة (Remote Data Source Service)
class ApiService {
  final ApiClient _client;

  ApiService(this._client);

  ApiClient get client => _client;
}
