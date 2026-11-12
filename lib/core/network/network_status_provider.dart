import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final networkStatusProvider = NotifierProvider<NetworkStatusNotifier, bool>(() {
  return NetworkStatusNotifier();
});

class NetworkStatusNotifier extends Notifier<bool> {
  Timer? _timer;

  @override
  bool build() {
    // true = Online, false = Offline
    _startPeriodicCheck();
    ref.onDispose(() => _timer?.cancel());
    return true;
  }

  void _startPeriodicCheck() {
    // فحص فوري عند البدء
    checkConnection();
    // فحص دوري خفيف كل 8 ثوانٍ
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => checkConnection());
  }

  Future<bool> checkConnection() async {
    try {
      final result = await InternetAddress.lookup('example.com')
          .timeout(const Duration(seconds: 3));
      final online = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      if (state != online) {
        state = online;
      }
      return online;
    } catch (_) {
      if (state != false) {
        state = false;
      }
      return false;
    }
  }

  void markOffline() {
    if (state != false) {
      state = false;
    }
  }

  void markOnline() {
    if (state != true) {
      state = true;
    }
  }
}
