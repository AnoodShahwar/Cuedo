import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import '../app_status.dart';
import '../main.dart' show PermissionScreen, startCallback;
import '../theme.dart';
import 'setup_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: StatusBuilder(
        builder: (context, s, refresh) {
          Future<void> fix(Future<void> Function() action) async {
            await action();
            await refresh();
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: [
              const _Heading('STATUS'),
              _Group(
                children: [
                  _StatusRow(
                    icon: Icons.place_outlined,
                    title: 'Location',
                    ok: s?.location,
                    hint: 'Needed to know when you reach a place.',
                    onFix: () => fix(AppActions.fixLocation),
                  ),
                  _StatusRow(
                    icon: Icons.my_location,
                    title: 'Location all the time',
                    ok: s?.locationAlways,
                    hint: 'Needed so alerts work when the app is closed.',
                    onFix: () => fix(AppActions.fixAlways),
                  ),
                  _StatusRow(
                    icon: Icons.notifications_none,
                    title: 'Notifications',
                    ok: s?.notifications,
                    hint: 'Needed to show your alerts.',
                    onFix: () => fix(AppActions.fixNotifications),
                  ),
                  _StatusRow(
                    icon: Icons.battery_charging_full,
                    title: 'Battery',
                    ok: s?.battery,
                    hint: 'Restricted. Alerts may arrive late or not at all.',
                    onFix: () => fix(AppActions.fixBattery),
                  ),
                  _StatusRow(
                    icon: Icons.gps_fixed,
                    title: 'Phone location',
                    ok: s?.gpsOn,
                    hint: 'Switched off. Cuedo cannot see where you are.',
                    onFix: () => fix(AppActions.fixGps),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const _Heading('WATCHING'),
              _Group(
                children: [_WatchRow(canStart: s?.locationAlways ?? false)],
              ),
              const SizedBox(height: 24),
              const _Heading('FAMILY'),
              const _Group(
                children: [
                  _InfoRow(
                    Icons.people_outline,
                    'Notify family',
                    'Coming soon',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const _Heading('MORE'),
              _Group(
                children: [
                  _LinkRow(
                    Icons.refresh,
                    'Run setup again',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SetupScreen()),
                    ).then((_) => refresh()),
                  ),
                  _LinkRow(
                    Icons.bug_report_outlined,
                    'Debug tools',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PermissionScreen(),
                      ),
                    ).then((_) => refresh()),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w700, color: cuedoMuted),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cuedoSurface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: cuedoBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: cuedoBorder),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  final IconData icon;
  const _Circle(this.icon);

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 22,
      backgroundColor: cuedoAccentTint,
      child: Icon(icon, color: cuedoAccent),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool? ok; // null = still checking
  final String hint;
  final VoidCallback onFix;
  const _StatusRow({
    required this.icon,
    required this.title,
    required this.ok,
    required this.hint,
    required this.onFix,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: _Circle(icon),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, color: cuedoInk),
      ),
      subtitle: ok == false ? Text(hint) : null,
      trailing: ok == null
          ? const Text('...', style: TextStyle(color: cuedoMuted))
          : ok!
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: cuedoOkTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'On',
                style: TextStyle(fontWeight: FontWeight.w600, color: cuedoOk),
              ),
            )
          : TextButton(onPressed: onFix, child: const Text('Fix')),
    );
  }
}

class _WatchRow extends StatefulWidget {
  final bool canStart;
  const _WatchRow({required this.canStart});

  @override
  State<_WatchRow> createState() => _WatchRowState();
}

class _WatchRowState extends State<_WatchRow> with WidgetsBindingObserver {
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _read();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _read();
  }

  Future<void> _read() async {
    final r = await FlutterForegroundTask.isRunningService;
    if (mounted) setState(() => _running = r);
  }

  Future<void> _toggle(bool on) async {
    if (on && !widget.canStart) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Allow location all the time first')),
      );
      return;
    }
    if (on) {
      await FlutterForegroundTask.startService(
        serviceId: 256,
        serviceTypes: [ForegroundServiceTypes.location],
        notificationTitle: 'Cuedo is watching your places',
        notificationText: 'Tap to open Cuedo',
        callback: startCallback,
      );
    } else {
      await FlutterForegroundTask.stopService();
    }
    await Future.delayed(const Duration(milliseconds: 500));
    await _read();
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const _Circle(Icons.visibility_outlined),
      title: const Text(
        'Keep Cuedo running',
        style: TextStyle(fontWeight: FontWeight.w600, color: cuedoInk),
      ),
      subtitle: const Text(
        'Checks your location every minute so alerts are not missed. '
        'Shows a notification. Stops if the phone restarts.',
      ),
      trailing: Switch(value: _running, onChanged: _toggle),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _InfoRow(this.icon, this.title, this.value);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: _Circle(icon),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, color: cuedoInk),
      ),
      trailing: Text(value, style: const TextStyle(color: cuedoMuted)),
    );
  }
}

class _LinkRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _LinkRow(this.icon, this.title, this.onTap);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: _Circle(icon),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, color: cuedoInk),
      ),
      trailing: const Icon(Icons.chevron_right, color: cuedoMuted),
      onTap: onTap,
    );
  }
}
