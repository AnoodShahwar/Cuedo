import 'dart:ui' show Color;

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/database.dart';
import 'main.dart' show startCallback;

/// Starts and stops the watching service, and remembers whether the user
/// wants it on.
class WatchControl {
  static const _key = 'watching_enabled';

  /// On by default. Only false if the user turned it off on purpose.
  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? true;
  }

  static Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }

  static Future<void> start() async {
    await FlutterForegroundTask.startService(
      serviceId: 256,
      serviceTypes: [ForegroundServiceTypes.location],
      notificationTitle: 'Cuedo is watching your places',
      notificationText: 'Tap to open Cuedo',
      notificationIcon: const NotificationIcon(
        metaDataName: 'com.example.cuedo.NOTIFICATION_ICON',
        backgroundColor: Color(0xFFFFB547),
      ),
      callback: startCallback,
    );
  }

  static Future<void> stop() async {
    await FlutterForegroundTask.stopService();
  }

  /// Starts the service if it should be running and isn't.
  static Future<void> ensureRunning() async {
    try {
      if (!await isEnabled()) return;
      if (await FlutterForegroundTask.isRunningService) return;
      if (!await Permission.locationAlways.isGranted) return;
      if (!await Permission.notification.isGranted) return;
      if ((await db.allPlaces()).isEmpty) return;
      await start();
    } catch (_) {
      // Never let a failed auto-start break the app.
    }
  }
}
