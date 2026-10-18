import 'package:flutter/material.dart';

import '../main.dart' show PermissionScreen;
import '../theme.dart';
import 'setup_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          const _Heading('PERMISSIONS'),
          const _Group(
            children: [
              _StatusRow(Icons.place_outlined, 'Location', ok: true),
              _StatusRow(Icons.my_location, 'Location all the time', ok: true),
              _StatusRow(Icons.notifications_none, 'Notifications', ok: true),
              _StatusRow(
                Icons.battery_charging_full,
                'Battery',
                ok: false,
                hint: 'Restricted. Alerts may arrive late.',
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _Heading('FAMILY'),
          const _Group(
            children: [
              _InfoRow(Icons.people_outline, 'Notify family', 'Coming soon'),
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
                ),
              ),
              _LinkRow(
                Icons.bug_report_outlined,
                'Debug tools',
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PermissionScreen()),
                ),
              ),
            ],
          ),
        ],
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
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: Color(0xFF4B635F),
        ),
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
      color: Colors.white,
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
      backgroundColor: const Color(0xFFD6EEE9),
      child: Icon(icon, color: cuedoTeal),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool ok;
  final String? hint;
  const _StatusRow(this.icon, this.title, {required this.ok, this.hint});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: _Circle(icon),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, color: cuedoInk),
      ),
      subtitle: hint == null ? null : Text(hint!),
      trailing: ok
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F1EE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'On',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F5C52),
                ),
              ),
            )
          : TextButton(onPressed: () {}, child: const Text('Fix')),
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
      trailing: Text(value, style: const TextStyle(color: Color(0xFF4B635F))),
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
      trailing: const Icon(Icons.chevron_right, color: Color(0xFF4B635F)),
      onTap: onTap,
    );
  }
}
