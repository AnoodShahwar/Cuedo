import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:native_geofence/native_geofence.dart';

import '../data/database.dart';
import '../main.dart' show geofenceTriggered;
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
  final _nameController = TextEditingController();
  bool _saving = false;
  final _mapController = MapController();
  LatLng _center = const LatLng(24.8607, 67.0011); // Karachi, until we find you

  @override
  void initState() {
    super.initState();
    _goToMe(quiet: true);
  }

  Future<void> _goToMe({bool quiet = false}) async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      final here = LatLng(pos.latitude, pos.longitude);
      _mapController.move(here, 17);
      setState(() => _center = here);
    } catch (_) {
      if (!quiet && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not get your location')),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  static const _label = TextStyle(
    fontWeight: FontWeight.w700,
    color: cuedoMuted,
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
      final position = _center;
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
            SizedBox(
              height: 320,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _center,
                        initialZoom: 16,
                        onPositionChanged: (camera, hasGesture) {
                          setState(() => _center = camera.center);
                        },
                      ),
                      children: [
                        ColorFiltered(
                          colorFilter: const ColorFilter.matrix(<double>[
                            0.55,
                            0,
                            0,
                            0,
                            0,
                            0,
                            0.55,
                            0,
                            0,
                            0,
                            0,
                            0,
                            0.55,
                            0,
                            0,
                            0,
                            0,
                            0,
                            1,
                            0,
                          ]),
                          child: TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.cuedo',
                          ),
                        ),
                        CircleLayer(
                          circles: [
                            CircleMarker(
                              point: _center,
                              radius: _radius,
                              useRadiusInMeter: true,
                              color: cuedoTeal.withValues(alpha: 0.18),
                              borderColor: cuedoTeal,
                              borderStrokeWidth: 3,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 44),
                        child: Icon(Icons.place, size: 44, color: cuedoTeal),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text('Name', style: _label),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(hintText: 'Supermarket'),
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
                onPressed: _goToMe,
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
