import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:native_geofence/native_geofence.dart';
import 'screens/places_screen.dart';
import 'data/database.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'theme.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

Future<void> _log(String line) async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/geofence_log.txt');
    await file.writeAsString(
      '${DateTime.now()} $line\n',
      mode: FileMode.append,
    );
  } catch (_) {}
}

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(WatchHandler());
}

class WatchHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    await _log('service started');
  }

  @override
  void onRepeatEvent(DateTime timestamp) async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      await _log(
        'pos ${pos.latitude.toStringAsFixed(4)},${pos.longitude.toStringAsFixed(4)} acc ${pos.accuracy.round()}m',
      );
    } catch (e) {
      await _log('pos failed: $e');
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    await _log('service stopped');
  }
}

Future<void> repairGeofences() async {
  final places = await db.allPlaces();
  final active = await NativeGeofenceManager.instance
      .getRegisteredGeofenceIds();
  for (final p in places) {
    if (active.contains(p.id)) continue;
    await NativeGeofenceManager.instance.createGeofence(
      Geofence(
        id: p.id,
        location: Location(latitude: p.latitude, longitude: p.longitude),
        radiusMeters: p.radiusMeters,
        triggers: {
          if (p.onArrive) GeofenceEvent.enter,
          if (p.onLeave) GeofenceEvent.exit,
        },
        iosSettings: IosGeofenceSettings(initialTrigger: false),
        androidSettings: AndroidGeofenceSettings(initialTriggers: const {}),
      ),
      geofenceTriggered,
    );
  }
}

@pragma('vm:entry-point')
Future<void> geofenceTriggered(GeofenceCallbackParams params) async {
  await _log(
    '${params.event.name} ${params.geofences.map((g) => g.id).join(",")}',
  );
  var name = 'a place';
  if (params.geofences.isNotEmpty) {
    try {
      final database = AppDatabase();
      name = await database.placeName(params.geofences.first.id) ?? name;
      await database.close();
    } catch (_) {
      // If the lookup fails, we still show a generic notification.
    }
  }
  final verb = params.event == GeofenceEvent.enter ? 'Arrived at' : 'Left';

  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'arrivals',
      'Arrivals',
      channelDescription: 'Arrival and reminder alerts',
      importance: Importance.max,
      priority: Priority.high,
    ),
  );
  await plugin.show(1, 'Cuedo', '$verb $name', details);
}

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.initCommunicationPort();
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'cuedo_watch',
      channelName: 'Cuedo watching',
      channelDescription: 'Shows while Cuedo watches your places',
      channelImportance: NotificationChannelImportance.LOW,
      priority: NotificationPriority.LOW,
    ),
    iosNotificationOptions: const IOSNotificationOptions(),
    foregroundTaskOptions: ForegroundTaskOptions(
      eventAction: ForegroundTaskEventAction.repeat(60000),
      allowWakeLock: true,
      allowWifiLock: false,
    ),
  );
  const settings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  );
  await notificationsPlugin.initialize(settings);
  await NativeGeofenceManager.instance.initialize();
  await repairGeofences();
  runApp(const CuedoApp());
}

class CuedoApp extends StatelessWidget {
  const CuedoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(theme: buildTheme(), home: const PlacesScreen());
  }
}

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen>
    with WidgetsBindingObserver {
  PermissionStatus? _status;
  PermissionStatus? _bgStatus;
  PermissionStatus? _notifStatus;
  String _locationText = 'Not fetched yet';
  bool _gettingLocation = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatus();
    }
  }

  Future<void> _checkStatus() async {
    final status = await Permission.location.status;
    final bgStatus = await Permission.locationAlways.status;
    final notifStatus = await Permission.notification.status;
    if (!mounted) return;
    setState(() {
      _status = status;
      _bgStatus = bgStatus;
      _notifStatus = notifStatus;
    });
  }

  Future<void> _askLocation() async {
    if (_status == PermissionStatus.permanentlyDenied) {
      await openAppSettings();
      return;
    }
    final result = await Permission.location.request();
    if (!mounted) return;
    setState(() {
      _status = result;
    });
  }

  Future<void> _askBackground() async {
    final result = await Permission.locationAlways.request();
    if (!mounted) return;
    setState(() {
      _bgStatus = result;
    });
  }

  Future<void> _askNotifications() async {
    if (_notifStatus == PermissionStatus.permanentlyDenied) {
      await openAppSettings();
      return;
    }
    final result = await Permission.notification.request();
    if (!mounted) return;
    setState(() {
      _notifStatus = result;
    });
  }

  Future<void> _sendTestNotification() async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'arrivals',
        'Arrivals',
        channelDescription: 'Arrival and reminder alerts',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    await notificationsPlugin.show(0, 'Cuedo', 'You arrived at Uni', details);
  }

  Future<void> _getLocation() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      setState(() {
        _locationText = 'Turn on your phone\'s location (GPS) first';
      });
      return;
    }
    setState(() {
      _gettingLocation = true;
      _locationText = 'Getting location...';
    });
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      setState(() {
        _locationText =
            '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _gettingLocation = false;
        });
      }
    }
  }

  String _geofenceText = 'No geofence yet';

  Future<void> _saveSpot() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final zone = Geofence(
        id: 'test-place',
        location: Location(
          latitude: position.latitude,
          longitude: position.longitude,
        ),
        radiusMeters: 150,
        triggers: {GeofenceEvent.enter, GeofenceEvent.exit},
        iosSettings: IosGeofenceSettings(initialTrigger: false),
        androidSettings: AndroidGeofenceSettings(
          initialTriggers: {GeofenceEvent.enter},
          expiration: const Duration(days: 7),
          notificationResponsiveness: const Duration(seconds: 30),
        ),
      );
      await NativeGeofenceManager.instance.createGeofence(
        zone,
        geofenceTriggered,
      );
      if (!mounted) return;
      setState(() {
        _geofenceText = 'Geofence saved here (150 m)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _geofenceText = 'Failed: $e';
      });
    }
  }

  Future<void> _removeSpot() async {
    await NativeGeofenceManager.instance.removeGeofenceById('test-place');
    if (!mounted) return;
    setState(() {
      _geofenceText = 'Geofence removed';
    });
  }

  Future<void> _startWatching() async {
    await FlutterForegroundTask.startService(
      serviceId: 256,
      serviceTypes: [ForegroundServiceTypes.location],
      notificationTitle: 'Cuedo is watching your places',
      notificationText: 'Tap to open Cuedo',
      callback: startCallback,
    );
  }

  Future<void> _stopWatching() async {
    await FlutterForegroundTask.stopService();
  }

  Future<void> _showLog() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/geofence_log.txt');
    final text = await file.exists()
        ? await file.readAsString()
        : 'Log is empty';
    if (!mounted) return;
    setState(() {
      _geofenceText = text;
    });
  }

  Future<void> _showActive() async {
    final list = await NativeGeofenceManager.instance.getRegisteredGeofences();
    if (!mounted) return;
    setState(() {
      _geofenceText = 'Active geofences: ${list.length}';
    });
  }

  String get _buttonText {
    if (_status == PermissionStatus.granted) return 'Location allowed';
    if (_status == PermissionStatus.permanentlyDenied) return 'Open settings';
    return 'Allow location';
  }

  @override
  Widget build(BuildContext context) {
    final foregroundGranted = _status == PermissionStatus.granted;
    final backgroundGranted = _bgStatus == PermissionStatus.granted;
    final notifGranted = _notifStatus == PermissionStatus.granted;

    return Scaffold(
      appBar: AppBar(title: const Text('Cuedo')),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('While using the app: ${_status ?? 'checking...'}'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: foregroundGranted ? null : _askLocation,
                child: Text(_buttonText),
              ),
              const SizedBox(height: 32),
              Text('All the time: ${_bgStatus ?? 'checking...'}'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: (foregroundGranted && !backgroundGranted)
                    ? _askBackground
                    : null,
                child: Text(
                  backgroundGranted
                      ? 'All the time allowed'
                      : 'Allow all the time',
                ),
              ),
              const SizedBox(height: 32),
              Text('Notifications: ${_notifStatus ?? 'checking...'}'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: notifGranted ? null : _askNotifications,
                child: Text(
                  notifGranted
                      ? 'Notifications allowed'
                      : 'Allow notifications',
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: notifGranted ? _sendTestNotification : null,
                child: const Text('Send test notification'),
              ),
              const SizedBox(height: 32),
              Text(_locationText),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: (foregroundGranted && !_gettingLocation)
                    ? _getLocation
                    : null,
                child: const Text('Get my location'),
              ),
              const SizedBox(height: 32),
              Text(_geofenceText),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: (foregroundGranted && backgroundGranted)
                    ? _saveSpot
                    : null,
                child: const Text('Save this spot as a geofence'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _removeSpot,
                child: const Text('Remove geofence'),
              ),
              TextButton(
                onPressed: _showActive,
                child: const Text('Show active geofences'),
              ),
              TextButton(
                onPressed: _showLog,
                child: const Text('Show geofence log'),
              ),
              ElevatedButton(
                onPressed: _startWatching,
                child: const Text('Start watching'),
              ),
              TextButton(
                onPressed: _stopWatching,
                child: const Text('Stop watching'),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PlacesScreen()),
                ),
                child: const Text('My places'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
