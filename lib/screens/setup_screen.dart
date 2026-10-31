import 'package:flutter/material.dart';

import '../app_status.dart';
import '../theme.dart';

class SetupScreen extends StatelessWidget {
  /// Called by the Done button. If null, the screen just closes.
  final VoidCallback? onDone;
  const SetupScreen({super.key, this.onDone});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set up Cuedo')),
      body: StatusBuilder(
        builder: (context, s, refresh) {
          Future<void> fix(Future<void> Function() action) async {
            await action();
            await refresh();
          }

          final steps = [
            _Step(
              Icons.place_outlined,
              'Location',
              'So Cuedo knows when you reach a place.',
              'Allow location',
              s?.location,
              () => fix(AppActions.fixLocation),
            ),
            _Step(
              Icons.my_location,
              'Location all the time',
              'So alerts work when the app is closed and your phone is in '
                  'your pocket. Android will open a settings page: choose '
                  '"Allow all the time".',
              'Allow all the time',
              s?.locationAlways,
              () => fix(AppActions.fixAlways),
            ),
            _Step(
              Icons.notifications_none,
              'Notifications',
              'So Cuedo can show your alerts and reminders.',
              'Allow notifications',
              s?.notifications,
              () => fix(AppActions.fixNotifications),
            ),
            _Step(
              Icons.gps_fixed,
              'Phone location',
              'The phone\'s location switch must be on, or Cuedo cannot see '
                  'where you are.',
              'Open location settings',
              s?.gpsOn,
              () => fix(AppActions.fixGps),
            ),
            _Step(
              Icons.battery_charging_full,
              'Battery',
              'Set Cuedo to unrestricted. Otherwise your phone may delay or '
                  'block alerts. Recommended, not required.',
              'Allow',
              s?.battery,
              () => fix(AppActions.fixBattery),
            ),
          ];

          final ready = s?.alertsPossible ?? false;
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: [
              Text(
                '${steps.length} quick steps so your alerts arrive.',
                style: const TextStyle(color: cuedoMuted, fontSize: 16),
              ),
              const SizedBox(height: 20),
              for (final step in steps) ...[
                _StepCard(step),
                const SizedBox(height: 12),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cuedoRaised,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 20, color: cuedoMuted),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Cuedo checks your location in the background so '
                        'alerts arrive on time. You can turn this off in '
                        'Settings.',
                        style: TextStyle(color: cuedoMuted, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: ready
                    ? (onDone ?? () => Navigator.pop(context))
                    : null,
                child: const Text('Done'),
              ),
              if (s != null && !ready)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Finish the steps above, except Battery, to continue.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: cuedoMuted),
                  ),
                ),
              if (ready && s?.battery == false)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Battery is still restricted. Alerts may be late.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: cuedoMuted),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Step {
  final IconData icon;
  final String title;
  final String body;
  final String button;
  final bool? ok; // null = still checking
  final VoidCallback onFix;
  const _Step(
    this.icon,
    this.title,
    this.body,
    this.button,
    this.ok,
    this.onFix,
  );
}

class _StepCard extends StatelessWidget {
  final _Step step;
  const _StepCard(this.step);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cuedoSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cuedoBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: cuedoAccentTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(step.icon, color: cuedoAccent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  step.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: cuedoInk,
                  ),
                ),
              ),
              if (step.ok == true)
                const Icon(Icons.check_circle, color: cuedoOk),
            ],
          ),
          if (step.ok != true) ...[
            const SizedBox(height: 10),
            Text(step.body, style: const TextStyle(color: cuedoMuted)),
            if (step.ok == false) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: step.onFix, child: Text(step.button)),
            ],
          ],
        ],
      ),
    );
  }
}
