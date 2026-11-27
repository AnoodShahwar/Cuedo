import 'package:flutter/material.dart';

import '../data/database.dart';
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
  bool _saving = false;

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
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || (!_onArrive && !_onLeave)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a name and pick arrive or leave')),
      );
      return;
    }
    setState(() => _saving = true);
    final p = widget.place;
    try {
      await db.updatePlace(
        p.id,
        name: name,
        radiusMeters: _radius,
        onArrive: _onArrive,
        onLeave: _onLeave,
        iconIndex: _icon,
        colorIndex: _color,
      );
      try {
        await registerPlaceGeofence(
          id: p.id,
          latitude: p.latitude,
          longitude: p.longitude,
          radius: _radius,
          onArrive: _onArrive,
          onLeave: _onLeave,
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Saved, but the geofence could not be updated'),
            ),
          );
        }
      }
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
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
          const SizedBox(height: 8),
          const Text(
            'To move a place, delete it and add it again.',
            style: TextStyle(fontSize: 13, color: cuedoMuted),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save changes'),
          ),
        ],
      ),
    );
  }
}
