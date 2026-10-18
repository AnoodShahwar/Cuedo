import 'package:flutter/material.dart';
import '../theme.dart';
import 'package:drift/drift.dart' show Value;
import 'package:geolocator/geolocator.dart';
import 'package:native_geofence/native_geofence.dart';

import '../data/database.dart';
import '../main.dart' show geofenceTriggered;

class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  double _radius = 100;
  bool _onArrive = true;
  bool _onLeave = false;
  final _nameController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  static const _label = TextStyle(
    fontWeight: FontWeight.w700,
    color: Color(0xFF4B635F),
  );

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || (!_onArrive && !_onLeave)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a name and pick arrive or leave')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      await db.savePlace(
        PlacesCompanion.insert(
          id: id,
          name: name,
          latitude: position.latitude,
          longitude: position.longitude,
          radiusMeters: Value(_radius),
          onArrive: Value(_onArrive),
          onLeave: Value(_onLeave),
        ),
      );
      await NativeGeofenceManager.instance.createGeofence(
        Geofence(
          id: id,
          location: Location(
            latitude: position.latitude,
            longitude: position.longitude,
          ),
          radiusMeters: _radius,
          triggers: {
            if (_onArrive) GeofenceEvent.enter,
            if (_onLeave) GeofenceEvent.exit,
          },
          iosSettings: IosGeofenceSettings(initialTrigger: false),
          androidSettings: AndroidGeofenceSettings(
            initialTriggers: {if (_onArrive) GeofenceEvent.enter},
            expiration: const Duration(days: 7),
            notificationResponsiveness: const Duration(seconds: 30),
          ),
        ),
        geofenceTriggered,
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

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
              controller: _nameController,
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
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving...' : 'Save place'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
