import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../data/database.dart';
import '../duplicate_check.dart';
import '../geofence_helper.dart';
import '../place_style.dart';
import '../theme.dart';

class EditPlaceScreen extends StatefulWidget {
  final PlaceRow place;
  const EditPlaceScreen({super.key, required this.place});

  @override
  State<EditPlaceScreen> createState() => _EditPlaceScreenState();
}

class _EditPlaceScreenState extends State<EditPlaceScreen> {
  late final TextEditingController _name;
  late double _radius;
  late bool _onArrive;
  late bool _onLeave;
  late int _icon;
  late int _color;
  late LatLng _center;
  bool _moved = false;
  bool _saving = false;
  final _mapController = MapController();

  // 1.0 = full brightness, lower = darker.
  static const _mapBrightness = 0.8;

  static const _label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    color: cuedoMuted,
  );

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.place.name);
    _radius = widget.place.radiusMeters;
    _onArrive = widget.place.onArrive;
    _onLeave = widget.place.onLeave;
    _icon = widget.place.iconIndex;
    _color = widget.place.colorIndex;
    _center = LatLng(widget.place.latitude, widget.place.longitude);
  }

  @override
  void dispose() {
    _name.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _goToMe() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      final here = LatLng(pos.latitude, pos.longitude);
      _mapController.move(here, 17);
      setState(() {
        _center = here;
        _moved = true;
      });
      _snack('Location applied. The pin is where you are.');
    } catch (_) {
      _snack('Could not get your location. Is the phone\'s location on?');
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || (!_onArrive && !_onLeave)) {
      _snack('Add a name and pick arrive or leave');
      return;
    }
    final p = widget.place;
    final lat = _moved ? _center.latitude : p.latitude;
    final lng = _moved ? _center.longitude : p.longitude;
    final clash = await findDuplicate(
      name: name,
      latitude: lat,
      longitude: lng,
      ignoreId: p.id,
    );
    if (clash != null) {
      _snack(clash);
      return;
    }
    setState(() => _saving = true);
    try {
      await db.updatePlace(
        p.id,
        name: name,
        radiusMeters: _radius,
        onArrive: _onArrive,
        onLeave: _onLeave,
        iconIndex: _icon,
        colorIndex: _color,
        latitude: lat,
        longitude: lng,
      );
      try {
        await registerPlaceGeofence(
          id: p.id,
          latitude: lat,
          longitude: lng,
          radius: _radius,
          onArrive: _onArrive,
          onLeave: _onLeave,
        );
      } catch (_) {
        _snack('Saved, but the geofence could not be updated');
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _snack('Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildMap() {
    const b = _mapBrightness;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 260,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _center,
                initialZoom: 17,
                onPositionChanged: (camera, hasGesture) {
                  setState(() {
                    _center = camera.center;
                    if (hasGesture) _moved = true;
                  });
                },
              ),
              children: [
                ColorFiltered(
                  colorFilter: ColorFilter.matrix(<double>[
                    0.2126 * b, 0.7152 * b, 0.0722 * b, 0, 0, //
                    0.2126 * b, 0.7152 * b, 0.0722 * b, 0, 0,
                    0.2126 * b, 0.7152 * b, 0.0722 * b, 0, 0,
                    0, 0, 0, 1, 0,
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
        ),
      ),
    );
  }

  Widget _iconPicker() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < cuedoPlaceIcons.length; i++)
          GestureDetector(
            onTap: () => setState(() => _icon = i),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: i == _icon ? placeColor(_color) : cuedoRaised,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                cuedoPlaceIcons[i],
                color: i == _icon ? cuedoTileInk : cuedoMuted,
                size: 24,
              ),
            ),
          ),
      ],
    );
  }

  Widget _colorPicker() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < cuedoTileColors.length; i++)
          GestureDetector(
            onTap: () => setState(() => _color = i),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: cuedoTileColors[i],
                shape: BoxShape.circle,
                border: Border.all(
                  color: i == _color ? cuedoInk : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep the place's current radius available, even if it isn't one of
    // the usual three (older places were saved at 150 m).
    final sizes = <double>{100, 200, 500, widget.place.radiusMeters}.toList()
      ..sort();

    return Scaffold(
      appBar: AppBar(title: const Text('Edit place')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: _buildMap(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [
                const Text(
                  'Drag the map to move the pin.',
                  style: TextStyle(fontSize: 13, color: cuedoMuted),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _goToMe,
                    child: const Text('Use my location'),
                  ),
                ),
                const SizedBox(height: 22),
                const Text('NAME', style: _label),
                const SizedBox(height: 8),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 22),
                const Text('ICON', style: _label),
                const SizedBox(height: 8),
                _iconPicker(),
                const SizedBox(height: 22),
                const Text('COLOUR', style: _label),
                const SizedBox(height: 8),
                _colorPicker(),
                const SizedBox(height: 22),
                const Text('RADIUS', style: _label),
                const SizedBox(height: 8),
                SegmentedButton<double>(
                  showSelectedIcon: false,
                  segments: [
                    for (final r in sizes)
                      ButtonSegment(value: r, label: Text('${r.round()} m')),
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
                const SizedBox(height: 22),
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
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving...' : 'Save changes'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
