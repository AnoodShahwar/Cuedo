import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:native_geofence/native_geofence.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'screens/log_view.dart';
import 'data/database.dart';
import 'screens/home_shell.dart';
import 'theme.dart';
import 'logic/presence_tracker.dart';
import 'watch_control.dart';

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

// If the same place and event was alerted within this time, skip the alert.
const _dedupeWindow = Duration(minutes: 10);

// Returns true if this alert should be shown (and notes it down).
// Returns false if the same alert was shown recently.
// The geofence and the watching service run in different isolates,
// so the note is kept in a file that both can read.
Future<bool> _claimAlert(String placeId, bool arrived) async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/last_alerts.txt');
    final key = '$placeId|${arrived ? "arrived" : "left"}';
    final now = DateTime.now().millisecondsSinceEpoch;
    final window = _dedupeWindow.inMilliseconds;

    final recent = <String, int>{};
    if (await file.exists()) {
      for (final line in await file.readAsLines()) {
        final parts = line.split('|');
        if (parts.length != 3) continue;
        final t = int.tryParse(parts[2]);
        if (t == null || now - t >= window) continue;
        recent['${parts[0]}|${parts[1]}'] = t;
      }
    }

    if (recent.containsKey(key)) return false;

    recent[key] = now;
    await file.writeAsString(
      recent.entries.map((e) => '${e.key}|${e.value}').join('\n'),
    );
    return true;
  } catch (_) {
    // If the check fails, show the alert. A duplicate is better than a miss.
    return true;
  }
}

// A saved "inside / outside" note older than this is ignored.
const _stateMaxAge = Duration(hours: 1);

Future<File> _stateFile() async {
  final dir = await getApplicationDocumentsDirectory();
  return File('${dir.path}/tracker_state.txt');
}

// First line: time saved. Other lines: "placeId|inside" or "placeId|outside".
Future<void> _saveTrackerState(Map<String, String> state) async {
  try {
    final file = await _stateFile();
    final lines = <String>[
      '${DateTime.now().millisecondsSinceEpoch}',
      for (final e in state.entries) '${e.key}|${e.value}',
    ];
    await file.writeAsString(lines.join('\n'));
  } catch (_) {}
}

// Returns the saved state, or an empty map if there is none or it is too old.
Future<Map<String, String>> _loadTrackerState() async {
  try {
    final file = await _stateFile();
    if (!await file.exists()) return {};
    final lines = await file.readAsLines();
    if (lines.isEmpty) return {};
    final savedAt = int.tryParse(lines.first);
    if (savedAt == null) return {};
    final age = DateTime.now().millisecondsSinceEpoch - savedAt;
    if (age > _stateMaxAge.inMilliseconds) return {};
    final out = <String, String>{};
    for (final l in lines.skip(1)) {
      final parts = l.split('|');
      if (parts.length != 2) continue;
      out[parts[0]] = parts[1];
    }
    return out;
  } catch (_) {
    return {};
  }
}

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(WatchHandler());
}

class WatchHandler extends TaskHandler {
  AppDatabase? _db;
  final _tracker = PresenceTracker();

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _db = AppDatabase();
    await _log('service started');
    final saved = await _loadTrackerState();
    _tracker.restore(saved);
    await _log('restored ${saved.length} place states');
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
      await _log('pos acc ${pos.accuracy.round()}m');

      final places = await _db!.allPlaces();
      final readings = <PlaceReading>[];
      for (final p in places) {
        final d = Geolocator.distanceBetween(
          pos.latitude,
          pos.longitude,
          p.latitude,
          p.longitude,
        );
        readings.add(PlaceReading(p.id, d, p.radiusMeters));
        final inside = d <= p.radiusMeters;
        await _log(
          'dist ${p.name} ${d.round()}m ${inside ? "inside" : "outside"}',
        );
      }

      _tracker.retain({for (final p in places) p.id});
      final byId = {for (final p in places) p.id: p};
      final events = _tracker.update(readings);
      await _saveTrackerState(_tracker.snapshot());
      try {
        for (final e in events) {
          final p = byId[e.placeId];
          if (p == null) continue;
          await _log('watch ${e.arrived ? "arrived" : "left"} ${p.id}');
          if (e.arrived && !p.onArrive) continue;
          if (!e.arrived && !p.onLeave) continue;
          if (!await _claimAlert(p.id, e.arrived)) {
            await _log(
              'skipped duplicate ${e.arrived ? "arrived" : "left"} ${p.id}',
            );
            continue;
          }
          final text = e.arrived
              ? buildAlertText(await _db!.remindersFor(p.id))
              : const AlertText('', <String>[]);
          await showAlert(
            e.arrived ? 'Arrived at ${p.name}' : 'Left ${p.name}',
            text,
            id: p.id.hashCode & 0x7fffffff,
          );
        }
      } catch (e) {
        await _log('alert failed: $e');
      }
    } catch (e) {
      await _log('pos failed: $e');
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    await _db?.close();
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
class AlertText {
  final String short;
  final List<String> lines;
  const AlertText(this.short, this.lines);
}

AlertText buildAlertText(List<ReminderRow> all) {
  final items = all
      .where((r) => !r.isNote && !r.done)
      .map((r) => r.body)
      .toList();
  final notes = all.where((r) => r.isNote).map((r) => r.body).toList();
  final lines = <String>[
    for (final i in items) '•  $i',
    for (final n in notes) 'Note: $n',
  ];
  final bits = <String>[];
  if (items.isNotEmpty) bits.add(items.join(', '));
  if (notes.isNotEmpty) {
    bits.add(notes.length == 1 ? '1 note' : '${notes.length} notes');
  }
  return AlertText(bits.join(' · '), lines);
}

Future<void> showAlert(String title, AlertText text, {int id = 1}) async {
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_cuedo'),
    ),
  );
  final details = NotificationDetails(
    android: AndroidNotificationDetails(
      'arrivals',
      'Arrivals',
      channelDescription: 'Arrival and reminder alerts',
      importance: Importance.max,
      priority: Priority.high,
      styleInformation: text.lines.isEmpty
          ? null
          : InboxStyleInformation(text.lines, contentTitle: title),
    ),
  );
  await plugin.show(id, title, text.short.isEmpty ? null : text.short, details);
}

@pragma('vm:entry-point')
Future<void> geofenceTriggered(GeofenceCallbackParams params) async {
  await _log(
    '${params.event.name} ${params.geofences.map((g) => g.id).join(",")}',
  );
  final arrived = params.event == GeofenceEvent.enter;
  var name = 'a place';
  var text = const AlertText('', <String>[]);
  var alertId = 1;
  if (params.geofences.isNotEmpty) {
    final id = params.geofences.first.id;
    if (!await _claimAlert(id, arrived)) {
      await _log('skipped duplicate ${arrived ? "arrived" : "left"} $id');
      return;
    }
    alertId = id.hashCode & 0x7fffffff;
    try {
      final database = AppDatabase();
      name = await database.placeName(id) ?? name;
      if (arrived) text = buildAlertText(await database.remindersFor(id));
      await database.close();
    } catch (_) {
      // If the lookup fails, we still show a generic notification.
    }
  }
  await showAlert(
    arrived ? 'Arrived at $name' : 'Left $name',
    text,
    id: alertId,
  );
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
    android: AndroidInitializationSettings('ic_stat_cuedo'),
  );
  await notificationsPlugin.initialize(settings);
  await NativeGeofenceManager.instance.initialize();
  try {
    await repairGeofences();
  } catch (_) {
    // A failed repair must never stop the app from opening.
  }
  runApp(const CuedoApp());
  WatchControl.ensureRunning();
}

class CuedoApp extends StatelessWidget {
  const CuedoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomeShell(),
    );
  }
}

// ---------------------------------------------------------------------------
// Debug tools screen (opened from Settings)
// ---------------------------------------------------------------------------

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _Summary {
  final int count;
  final int failed;
  final Duration span;
  final Duration longestGap;
  const _Summary({
    required this.count,
    required this.failed,
    required this.span,
    required this.longestGap,
  });
}

class _PermissionScreenState extends State<PermissionScreen>
    with WidgetsBindingObserver {
  PermissionStatus? _status;
  PermissionStatus? _bgStatus;
  PermissionStatus? _notifStatus;

  String _locationText = 'Not fetched yet';
  bool _gettingLocation = false;

  bool _serviceRunning = false;
  int? _activeCount;

  List<String> _logLines = [];
  String _filter = 'events';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refreshAll() async {
    await _checkStatus();
    await _refreshService();
    await _refreshActive();
    await _loadLog();
  }

  // ---- permissions ----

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
    setState(() => _status = result);
  }

  Future<void> _askBackground() async {
    final result = await Permission.locationAlways.request();
    if (!mounted) return;
    setState(() => _bgStatus = result);
  }

  Future<void> _askNotifications() async {
    if (_notifStatus == PermissionStatus.permanentlyDenied) {
      await openAppSettings();
      return;
    }
    final result = await Permission.notification.request();
    if (!mounted) return;
    setState(() => _notifStatus = result);
  }

  // ---- location ----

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
            '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}  (±${position.accuracy.round()} m)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _locationText = 'Failed: $e');
    } finally {
      if (mounted) setState(() => _gettingLocation = false);
    }
  }

  // ---- notifications ----

  Future<void> _sendTestNotification() async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'arrivals',
        'Arrivals',
        channelDescription: 'Arrival and reminder alerts',
        color: cuedoAccent,
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    await notificationsPlugin.show(0, 'Cuedo', 'Test notification', details);
  }

  // ---- geofences ----

  Future<void> _refreshActive() async {
    try {
      final list = await NativeGeofenceManager.instance
          .getRegisteredGeofences();
      if (!mounted) return;
      setState(() => _activeCount = list.length);
    } catch (_) {}
  }

  Future<void> _repairNow() async {
    try {
      await repairGeofences();
      _snack('Checked. Missing geofences were re-registered.');
    } catch (e) {
      _snack('Repair failed: $e');
    }
    await _refreshActive();
  }

  // ---- watching service ----

  Future<void> _refreshService() async {
    final running = await FlutterForegroundTask.isRunningService;
    if (!mounted) return;
    setState(() => _serviceRunning = running);
  }

  // ---- log ----

  Future<File> _logFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/geofence_log.txt');
  }

  Map<String, String> _names = {};

  Future<void> _loadLog() async {
    final file = await _logFile();
    final lines = await file.exists() ? await file.readAsLines() : <String>[];
    final places = await db.allPlaces();
    if (!mounted) return;
    setState(() {
      _logLines = lines;
      _names = {for (final p in places) p.id: p.name};
    });
  }

  Future<void> _clearLog() async {
    final file = await _logFile();
    if (await file.exists()) await file.delete();
    await _loadLog();
  }

  List<String> get _visibleLines {
    bool keep(String l) {
      switch (_filter) {
        case 'events':
          return l.contains(' enter ') || l.contains(' exit ');
        case 'service':
          return l.contains('service') ||
              l.contains(' pos ') ||
              l.contains(' dist ');
        default:
          return true;
      }
    }

    final out = _logLines.where(keep).toList().reversed.toList();
    return out.length > 2000 ? out.sublist(0, 2000) : out;
  }

  // Summary of the most recent watching session only.
  _Summary? get _summary {
    try {
      final start = _logLines.lastIndexWhere(
        (l) => l.contains('service started'),
      );
      final recent = _logLines.sublist(start < 0 ? 0 : start);
      final ticks = recent.where((l) => l.contains(' pos ')).toList();
      if (ticks.isEmpty) return null;
      DateTime when(String l) => DateTime.parse(l.substring(0, 26));
      var longest = Duration.zero;
      for (var i = 1; i < ticks.length; i++) {
        final gap = when(ticks[i]).difference(when(ticks[i - 1]));
        if (gap > longest) longest = gap;
      }
      return _Summary(
        count: ticks.length,
        failed: ticks.where((l) => l.contains('pos failed')).length,
        span: when(ticks.last).difference(when(ticks.first)),
        longestGap: longest,
      );
    } catch (_) {
      return null;
    }
  }

  String _fmt(Duration d) {
    if (d.inMinutes >= 60) return '${d.inHours} h ${d.inMinutes % 60} m';
    return '${d.inMinutes} min';
  }

  // ---- screen ----

  @override
  Widget build(BuildContext context) {
    final fg = _status == PermissionStatus.granted;
    final bg = _bgStatus == PermissionStatus.granted;
    final notif = _notifStatus == PermissionStatus.granted;
    final lines = _visibleLines;
    final summary = _summary;

    return Scaffold(
      appBar: AppBar(title: const Text('Debug tools')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        children: [
          _Section(
            title: 'PERMISSIONS',
            children: [
              _PermRow(
                label: 'Location while using the app',
                granted: fg,
                onAllow: _askLocation,
              ),
              _PermRow(
                label: 'Location all the time',
                granted: bg,
                onAllow: fg ? _askBackground : null,
              ),
              _PermRow(
                label: 'Notifications',
                granted: notif,
                onAllow: _askNotifications,
              ),
            ],
          ),
          _Section(
            title: 'WATCHING SERVICE',
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _serviceRunning ? cuedoTeal : cuedoMuted,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _serviceRunning ? 'Running' : 'Stopped',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: cuedoInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Turn this on or off in Settings.',
                style: TextStyle(fontSize: 13, color: cuedoMuted),
              ),
            ],
          ),
          _Section(
            title: 'GEOFENCES',
            children: [
              Text(
                _activeCount == null
                    ? 'Checking...'
                    : '$_activeCount registered with Android',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: cuedoInk,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _refreshActive,
                    child: const Text('Refresh count'),
                  ),
                  OutlinedButton(
                    onPressed: _repairNow,
                    child: const Text('Re-register missing'),
                  ),
                  OutlinedButton(
                    onPressed: notif ? _sendTestNotification : null,
                    child: const Text('Test notification'),
                  ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'LOCATION',
            children: [
              Text(_locationText, style: const TextStyle(color: cuedoInk)),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: (fg && !_gettingLocation) ? _getLocation : null,
                child: const Text('Get my location'),
              ),
            ],
          ),
          _Section(
            title: 'LOG',
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final f in const [
                    ['events', 'Events'],
                    ['service', 'Service'],
                    ['all', 'All'],
                  ])
                    ChoiceChip(
                      label: Text(f[1]),
                      selected: _filter == f[0],
                      onSelected: (_) => setState(() => _filter = f[0]),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cuedoTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: summary == null
                    ? const Text(
                        'No watching session in the log yet',
                        style: TextStyle(color: cuedoMuted),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Last watching session',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: cuedoMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _Stat('${summary.count}', 'Checks'),
                              _Stat('${summary.failed}', 'Failed'),
                              _Stat(_fmt(summary.span), 'Ran for'),
                              _Stat(_fmt(summary.longestGap), 'Longest gap'),
                            ],
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Newest first',
                style: TextStyle(fontSize: 12, color: cuedoMuted),
              ),
              const SizedBox(height: 6),
              LogView(lines: _logLines, filter: _filter, names: _names),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(onPressed: _loadLog, child: const Text('Refresh')),
                  TextButton(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: lines.join('\n')),
                      );
                      _snack('Copied ${lines.length} lines');
                    },
                    child: const Text('Copy'),
                  ),
                  TextButton(
                    onPressed: _clearLog,
                    child: const Text('Clear log'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: cuedoMuted,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cuedoSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cuedoBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _PermRow extends StatelessWidget {
  final String label;
  final bool granted;
  final VoidCallback? onAllow;
  const _PermRow({
    required this.label,
    required this.granted,
    required this.onAllow,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: cuedoInk,
              ),
            ),
          ),
          if (granted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: cuedoTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'On',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: cuedoOnTint,
                ),
              ),
            )
          else
            TextButton(onPressed: onAllow, child: const Text('Allow')),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: cuedoInk,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: cuedoMuted),
          ),
        ],
      ),
    );
  }
}
