import 'package:flutter/material.dart';

import '../theme.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _Step {
  final IconData icon;
  final String title;
  final String body;
  final String button;
  const _Step(this.icon, this.title, this.body, this.button);
}

class _SetupScreenState extends State<SetupScreen> {
  // Placeholder steps. Real permission checks come later.
  static const _steps = [
    _Step(
      Icons.place_outlined,
      'Location',
      'So Cuedo knows when you reach a place.',
      'Allow location',
    ),
    _Step(
      Icons.my_location,
      'Location all the time',
      'So alerts work when the app is closed and your phone is in your pocket.',
      'Allow all the time',
    ),
    _Step(
      Icons.notifications_none,
      'Notifications',
      'So Cuedo can show your reminders.',
      'Allow notifications',
    ),
    _Step(
      Icons.battery_charging_full,
      'Battery',
      'Set Cuedo to Unrestricted, or your phone may block alerts.',
      'Open battery settings',
    ),
  ];

  final Set<int> _done = {};

  @override
  Widget build(BuildContext context) {
    final allDone = _done.length == _steps.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Set up Cuedo')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          const Text(
            'Four quick steps so your alerts arrive on time.',
            style: TextStyle(color: Color(0xFF4B635F), fontSize: 16),
          ),
          const SizedBox(height: 24),
          for (var i = 0; i < _steps.length; i++) ...[
            _StepCard(
              step: _steps[i],
              done: _done.contains(i),
              onPressed: () => setState(() => _done.add(i)),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: allDone ? () => Navigator.pop(context) : null,
            child: const Text('Get started'),
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final _Step step;
  final bool done;
  final VoidCallback onPressed;
  const _StepCard({
    required this.step,
    required this.done,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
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
                  color: Color(0xFFD6EEE9),
                  shape: BoxShape.circle,
                ),
                child: Icon(step.icon, color: cuedoTeal),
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
              if (done) const Icon(Icons.check_circle, color: cuedoTeal),
            ],
          ),
          const SizedBox(height: 10),
          Text(step.body, style: const TextStyle(color: Color(0xFF4B635F))),
          if (!done) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onPressed, child: Text(step.button)),
          ],
        ],
      ),
    );
  }
}
