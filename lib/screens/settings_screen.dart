import 'package:flutter/material.dart';

import '../app_status.dart';
import '../main.dart' show PermissionScreen;
import '../theme.dart';
import 'setup_screen.dart';
import '../watch_control.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _taps = 0;
  bool _debugUnlocked = false;

  void _onVersionTap() {
    if (_debugUnlocked) return;
    setState(() => _taps++);
    if (_taps >= 7) {
      setState(() => _debugUnlocked = true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Debug tools unlocked')));
    }
  }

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
                children: [
                  _WatchRow(
                    running: s?.watching ?? false,
                    canStart: s?.locationAlways ?? false,
                    refresh: refresh,
                  ),
                ],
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
                  if (_debugUnlocked)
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
              const SizedBox(height: 24),
              Center(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _onVersionTap,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Cuedo · Version 1.0',
                      style: TextStyle(fontSize: 13, color: cuedoMuted),
                    ),
                  ),
                ),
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

class _WatchRow extends StatelessWidget {
  final bool running;
  final bool canStart;
  final Future<void> Function() refresh;
  const _WatchRow({
    required this.running,
    required this.canStart,
    required this.refresh,
  });

  Future<void> _toggle(BuildContext context, bool on) async {
    if (on && !canStart) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Allow location all the time first')),
      );
      return;
    }
    await WatchControl.setEnabled(on);
    if (on) {
      await WatchControl.start();
    } else {
      await WatchControl.stop();
    }
    await Future.delayed(const Duration(milliseconds: 500));
    await refresh();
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
        'Shows a notification.',
      ),
      trailing: Switch(value: running, onChanged: (v) => _toggle(context, v)),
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
