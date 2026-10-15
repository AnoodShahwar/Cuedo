import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const settings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  );
  await notificationsPlugin.initialize(settings);
  runApp(const CuedoApp());
}

class CuedoApp extends StatelessWidget {
  const CuedoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: PermissionScreen());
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
      _locationText = 'Getting location...';
    });
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    if (!mounted) return;
    setState(() {
      _locationText =
          '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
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
      body: Center(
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
                notifGranted ? 'Notifications allowed' : 'Allow notifications',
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
              onPressed: foregroundGranted ? _getLocation : null,
              child: const Text('Get my location'),
            ),
          ],
        ),
      ),
    );
  }
}
