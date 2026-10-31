import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

/// A snapshot of everything Cuedo needs from the phone.
class AppStatus {
  final bool location;
  final bool locationAlways;
  final bool notifications;
  final bool battery;
  final bool gpsOn;
  final bool watching;

  const AppStatus({
    required this.location,
    required this.locationAlways,
    required this.notifications,
    required this.battery,
    required this.gpsOn,
    required this.watching,
  });

  /// Alerts can work at all.
  bool get alertsPossible =>
      location && locationAlways && notifications && gpsOn;

  /// Everything is set up the best way.
  bool get allGood => alertsPossible && battery;

  static Future<AppStatus> read() async {
    return AppStatus(
      location: await Permission.location.isGranted,
      locationAlways: await Permission.locationAlways.isGranted,
      notifications: await Permission.notification.isGranted,
      battery: await Permission.ignoreBatteryOptimizations.isGranted,
      gpsOn: await Geolocator.isLocationServiceEnabled(),
      watching: await FlutterForegroundTask.isRunningService,
    );
  }
}

/// What each "Fix" button does.
class AppActions {
  static Future<void> fixLocation() async {
    final st = await Permission.location.status;
    if (st.isPermanentlyDenied) {
      await openAppSettings();
      return;
    }
    await Permission.location.request();
  }

  static Future<void> fixAlways() async {
    // "All the time" can only be asked for after "while using the app".
    if (!await Permission.location.isGranted) {
      await fixLocation();
      return;
    }
    final st = await Permission.locationAlways.status;
    if (st.isPermanentlyDenied) {
      await openAppSettings();
      return;
    }
    await Permission.locationAlways.request();
  }

  static Future<void> fixNotifications() async {
    final st = await Permission.notification.status;
    if (st.isPermanentlyDenied) {
      await openAppSettings();
      return;
    }
    await Permission.notification.request();
  }

  static Future<void> fixBattery() async {
    await Permission.ignoreBatteryOptimizations.request();
  }

  static Future<void> fixGps() async {
    await Geolocator.openLocationSettings();
  }
}

/// Re-reads the status when the screen opens, whenever you come back to the
/// app, and whenever [refreshKey] changes. Hands it to [builder].
/// The status is null at first.
class StatusBuilder extends StatefulWidget {
  final Object? refreshKey;
  final Widget Function(
    BuildContext context,
    AppStatus? status,
    Future<void> Function() refresh,
  )
  builder;

  const StatusBuilder({super.key, this.refreshKey, required this.builder});

  @override
  State<StatusBuilder> createState() => _StatusBuilderState();
}

class _StatusBuilderState extends State<StatusBuilder>
    with WidgetsBindingObserver {
  AppStatus? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didUpdateWidget(covariant StatusBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = await AppStatus.read();
    if (mounted) setState(() => _status = s);
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _status, _refresh);
}
