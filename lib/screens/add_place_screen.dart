import 'package:flutter/material.dart';

import '../theme.dart';

class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  double _radius = 100;
  bool _onArrive = true;
  bool _onLeave = false;

  static const _label = TextStyle(
    fontWeight: FontWeight.w700,
    color: Color(0xFF4B635F),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add place')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Placeholder for the map
            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFE6EEEB),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cuedoTeal.withValues(alpha: 0.18),
                      border: Border.all(color: cuedoTeal, width: 3),
                    ),
                  ),
                  const Icon(Icons.place, size: 44, color: cuedoTeal),
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.search,
                            size: 20,
                            color: Color(0xFF4B635F),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Search an address',
                            style: TextStyle(color: Color(0xFF4B635F)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('Name', style: _label),
            const SizedBox(height: 8),
            TextField(
              decoration: InputDecoration(
                hintText: 'Supermarket',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: cuedoBorder),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text('Radius', style: _label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final r in [100.0, 200.0, 500.0])
                  ChoiceChip(
                    label: Text('${r.toInt()} m'),
                    selected: _radius == r,
                    onSelected: (_) => setState(() => _radius = r),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            const Text('Alert me when I', style: _label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('Arrive'),
                  selected: _onArrive,
                  onSelected: (v) => setState(() => _onArrive = v),
                ),
                FilterChip(
                  label: const Text('Leave'),
                  selected: _onLeave,
                  onSelected: (v) => setState(() => _onLeave = v),
                ),
              ],
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {},
                child: const Text('Use my current location'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Save place'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
