import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

class AudioAccess {
  static Future<bool> request() async {
    if (Platform.isAndroid) {
      await Permission.notification.request();
      final audio = await Permission.audio.request();
      if (audio.isGranted) return true;

      final storage = await Permission.storage.request();
      if (storage.isGranted) return true;

      if (audio.isPermanentlyDenied || storage.isPermanentlyDenied) {
        await openAppSettings();
      }
      return false;
    }

    if (Platform.isIOS) {
      final status = await Permission.mediaLibrary.request();
      if (status.isGranted || status.isLimited) return true;
      if (status.isPermanentlyDenied) {
        await openAppSettings();
      }
      return false;
    }

    return true;
  }
}
