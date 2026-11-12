import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/storage_service.dart';
import '../services/device_service.dart';
import '../services/location_service.dart';
import '../services/biometric_service.dart';
import '../network/api_client.dart';

// سيتم تعيينه في main.dart عبر ProviderScope overrides
final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('StorageService must be initialized in main()');
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return ApiClient(storage);
});

final deviceServiceProvider = Provider<DeviceService>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return DeviceService(storage);
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService();
});
