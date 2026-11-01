import 'package:native_geofence/native_geofence.dart';

import 'main.dart' show geofenceTriggered;

/// Replaces a place's geofence with one that matches its current settings.
/// Does not send an instant "arrived" alert.
Future<void> registerPlaceGeofence({
  required String id,
  required double latitude,
  required double longitude,
  required double radius,
  required bool onArrive,
  required bool onLeave,
}) async {
  try {
    await NativeGeofenceManager.instance.removeGeofenceById(id);
  } catch (_) {
    // It may not exist any more. That's fine.
  }
  await NativeGeofenceManager.instance.createGeofence(
    Geofence(
      id: id,
      location: Location(latitude: latitude, longitude: longitude),
      radiusMeters: radius,
      triggers: {
        if (onArrive) GeofenceEvent.enter,
        if (onLeave) GeofenceEvent.exit,
      },
      iosSettings: IosGeofenceSettings(initialTrigger: false),
      androidSettings: AndroidGeofenceSettings(
        initialTriggers: const {},
        notificationResponsiveness: const Duration(seconds: 30),
      ),
    ),
    geofenceTriggered,
  );
}
