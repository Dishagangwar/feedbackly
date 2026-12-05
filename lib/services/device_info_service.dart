import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

abstract interface class DeviceInfoService {
  Future<String> describe();
}

class PlatformDeviceInfoService implements DeviceInfoService {
  @override
  Future<String> describe() async {
    final plugin = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final info = await plugin.androidInfo;
      return '${info.manufacturer} ${info.model}, Android ${info.version.release}';
    }
    if (Platform.isIOS) {
      final info = await plugin.iosInfo;
      return '${info.modelName}, iOS ${info.systemVersion}';
    }
    return Platform.operatingSystem;
  }
}
