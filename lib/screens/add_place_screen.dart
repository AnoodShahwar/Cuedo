import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  bool _onLeave = true;
  final _nameController = TextEditingController();
  bool _saving = false;
  final _mapController = MapController();
  LatLng _center = const LatLng(24.8607, 67.0011); // Karachi, until we find you

  static const _label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    color: cuedoMuted,
  );

  @override
  void initState() {
    super.initState();
    _goToMe(quiet: true);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mapController.dispose();
    super.dispose();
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

  Widget _buildMap() {
    return Stack(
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
                0.117, 0.393, 0.040, 0, 0, //
                0.117, 0.393, 0.040, 0, 0,
                0.117, 0.393, 0.040, 0, 0,
                0, 0, 0, 1, 0,
              ]),
              child: TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.cuedo',
              ),
            ),
            CircleLayer(
              circles: [
                CircleMarker(
                  point: _center,
                  radius: _radius,
                  useRadiusInMeter: true,
                  color: cuedoAccent.withValues(alpha: 0.16),
                  borderColor: cuedoAccent,
                  borderStrokeWidth: 3,
                ),
              ],
            ),
          ],
        ),
        const Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: 44),
            child: Icon(Icons.place, size: 44, color: cuedoAccent),
          ),
        ),
      ],
    );
  }

  Widget _buildSheet() {
    return Container(
      decoration: const BoxDecoration(
        color: cuedoBar,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('NAME', style: _label),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Supermarket'),
              ),
              const SizedBox(height: 18),
              const Text('RADIUS', style: _label),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<double>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 100, label: Text('100 m')),
                    ButtonSegment(value: 200, label: Text('200 m')),
                    ButtonSegment(value: 500, label: Text('500 m')),
                  ],
                  selected: {_radius},
                  onSelectionChanged: (s) => setState(() => _radius = s.first),
                  style: SegmentedButton.styleFrom(
                    backgroundColor: cuedoRaised,
                    foregroundColor: cuedoMuted,
                    selectedBackgroundColor: cuedoAccent,
                    selectedForegroundColor: cuedoOnAccent,
                    side: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text('ALERT ME WHEN I', style: _label),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Arrive',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: _onArrive,
                onChanged: (v) => setState(() => _onArrive = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Leave',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: _onLeave,
                onChanged: (v) => setState(() => _onLeave = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _goToMe,
                  child: const Text('Use my location'),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, box) {
            final mapH = box.maxHeight * 0.42;
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: mapH + 28,
                  child: _buildMap(),
                ),
                Positioned(
                  top: mapH,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _buildSheet(),
                ),
                Positioned(
                  top: topInset + 12,
                  left: 16,
                  child: Material(
                    color: cuedoSurface,
                    shape: const CircleBorder(
                      side: BorderSide(color: cuedoBorder),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back),
                      color: cuedoInk,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
