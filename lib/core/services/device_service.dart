import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'storage_service.dart';

class DeviceInfoData {
  final String installationId;
  final String manufacturer;
  final String model;
  final String osVersion;

  DeviceInfoData({
    required this.installationId,
    required this.manufacturer,
    required this.model,
    required this.osVersion,
  });
}

class DeviceService {
  final StorageService _storage;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  DeviceService(this._storage);

  Future<DeviceInfoData> getDeviceInfo() async {
    // 1. استرجاع أو توليد معرّف التثبيت الفريد (Installation ID)
    String? installationId = _storage.installationId;
    if (installationId == null || installationId.isEmpty) {
      installationId = const Uuid().v4();
      await _storage.saveInstallationId(installationId);
    }

    String manufacturer = 'Unknown';
    String model = 'Unknown';
    String osVersion = 'Unknown';

    try {
      if (kIsWeb) {
        final webInfo = await _deviceInfo.webBrowserInfo;
        manufacturer = webInfo.browserName.name;
        model = webInfo.platform ?? 'Web';
        osVersion = webInfo.userAgent ?? 'Web Browser';
      } else if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        manufacturer = androidInfo.manufacturer;
        model = androidInfo.model;
        osVersion = 'Android ${androidInfo.version.release} (SDK ${androidInfo.version.sdkInt})';
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        manufacturer = 'Apple';
        model = iosInfo.utsname.machine;
        osVersion = 'iOS ${iosInfo.systemVersion}';
      } else if (Platform.isWindows) {
        final winInfo = await _deviceInfo.windowsInfo;
        manufacturer = 'Microsoft';
        model = winInfo.computerName;
        osVersion = winInfo.displayVersion;
      }
    } catch (_) {
      // استخدام القيم الافتراضية عند التعذر
    }

    return DeviceInfoData(
      installationId: installationId,
      manufacturer: manufacturer,
      model: model,
      osVersion: osVersion,
    );
  }
}
