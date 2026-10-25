import 'package:flutter/material.dart';

import '../theme.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: const [
          Wrap(
            spacing: 8,
            children: [
              Chip(label: Text('Today')),
              Chip(label: Text('This week')),
            ],
          ),
          SizedBox(height: 20),
          _Heading('TODAY'),
          // Placeholder entries. Real ones come from the log later.
          _Entry(
            Icons.arrow_forward,
            'Arrived at Home',
            'Alert sent',
            '6:42 PM',
          ),
          _Entry(Icons.arrow_back, 'Left University', 'Alert sent', '4:15 PM'),
          _Entry(
            Icons.arrow_forward,
            'Arrived at University',
            'Alert sent',
            '9:03 AM',
          ),
          SizedBox(height: 12),
          _Heading('YESTERDAY'),
          _Entry(
            Icons.arrow_forward,
            'Arrived at Supermarket',
            'Eggs, milk',
            '5:20 PM',
          ),
          _Entry(Icons.arrow_back, 'Left Home', 'Alert sent', '8:41 AM'),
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
        style: const TextStyle(fontWeight: FontWeight.w700, color: cuedoMuted),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String time;
  const _Entry(this.icon, this.title, this.subtitle, this.time);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cuedoSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cuedoBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: cuedoAccentTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: cuedoAccent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: cuedoInk,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 13, color: cuedoMuted),
                  ),
                ],
              ),
            ),
            Text(time, style: const TextStyle(fontSize: 13, color: cuedoMuted)),
          ],
        ),
      ),
    );
  }
}
