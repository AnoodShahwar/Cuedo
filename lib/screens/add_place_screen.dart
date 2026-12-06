import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:native_geofence/native_geofence.dart';

import '../data/database.dart';
import '../duplicate_check.dart';
import '../main.dart' show geofenceTriggered;
import '../place_style.dart';
import '../theme.dart';
import '../watch_control.dart';

// One search result from Nominatim.
class _Hit {
  final String title;
  final String subtitle;
  final double lat;
  final double lon;
  const _Hit(this.title, this.subtitle, this.lat, this.lon);
}

class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  double _radius = 100;
  bool _onArrive = true;
  bool _onLeave = true;
  int _icon = 0;
  int _color = 0;
  final _nameController = TextEditingController();
  final _searchController = TextEditingController();
  bool _saving = false;
  final _mapController = MapController();
  final _sheetController = DraggableScrollableController();
  LatLng _center = const LatLng(24.8607, 67.0011); // Karachi, until we find you

  // False until we have a real position: from GPS, search, or moving the map.
  bool _locationKnown = false;

  // Address search
  List<_Hit> _hits = [];
  bool _searching = false;
  String? _searchMessage;

  static const _minExtent = 0.12;
  static const _midExtent = 0.58;
  static const _maxExtent = 0.86;
  double _extent = _midExtent;

  // Nominatim asks every app to say who it is.
  static const _userAgent = 'Cuedo/1.0 (https://github.com/AnoodShahwar/cuedo)';

  // 1.0 = full brightness, lower = darker. Tune this one number.
  static const _mapBrightness = 0.8;

  // Only search inside this country. Use '' to search the whole world.
  static const _searchCountry = 'pk';

  // Language of the result names.
  static const _searchLanguage = 'en';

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
    _searchController.dispose();
    _mapController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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
      setState(() {
        _center = here;
        _locationKnown = true;
      });
      if (!quiet) _snack('Location applied. The pin is where you are.');
    } catch (_) {
      if (!quiet) {
        _snack('Could not get your location. Is the phone\'s location on?');
      }
    }
  }

  void _animateSheet(double size) {
    if (!_sheetController.isAttached) return;
    _sheetController.animateTo(
      size,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  // ---- address search ----

  Future<void> _search() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _hits = [];
      _searchMessage = null;
    });
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': q,
        'format': 'jsonv2',
        'limit': '5',
        'accept-language': _searchLanguage,
        if (_searchCountry.isNotEmpty) 'countrycodes': _searchCountry,
      });
      final res = await http
          .get(uri, headers: {'User-Agent': _userAgent})
          .timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (res.statusCode != 200) {
        setState(() => _searchMessage = 'Search is busy. Try again soon.');
        return;
      }
      final list = jsonDecode(res.body) as List<dynamic>;
      final hits = <_Hit>[];
      for (final item in list) {
        final m = item as Map<String, dynamic>;
        final lat = double.tryParse('${m['lat']}');
        final lon = double.tryParse('${m['lon']}');
        if (lat == null || lon == null) continue;
        final full = '${m['display_name'] ?? ''}';
        final parts = full.split(', ');
        final name = '${m['name'] ?? ''}'.trim();
        final title = name.isNotEmpty
            ? name
            : (parts.isNotEmpty && parts.first.isNotEmpty
                  ? parts.first
                  : 'Unnamed place');
        final subtitle = parts.length > 1 ? parts.sublist(1).join(', ') : '';
        hits.add(_Hit(title, subtitle, lat, lon));
      }
      setState(() {
        _hits = hits;
        if (hits.isEmpty) {
          _searchMessage = 'No results. Try another name, or drag the map.';
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _searchMessage = 'Search needs internet.');
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _pickHit(_Hit hit) {
    final spot = LatLng(hit.lat, hit.lon);
    _mapController.move(spot, 17);
    if (_nameController.text.trim().isEmpty) {
      _nameController.text = hit.title;
    }
    setState(() {
      _center = spot;
      _locationKnown = true;
      _hits = [];
      _searchMessage = null;
    });
    _animateSheet(_midExtent);
  }

  // ---- saving ----

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || (!_onArrive && !_onLeave)) {
      _snack('Add a name and pick arrive or leave');
      return;
    }
    if (!_locationKnown) {
      _snack(
        'No location yet. Search for the place, tap Use my location, or '
        'move the map to your place.',
      );
      return;
    }
    final clash = await findDuplicate(
      name: name,
      latitude: _center.latitude,
      longitude: _center.longitude,
    );
    if (clash != null) {
      _snack(clash);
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
          iconIndex: Value(_icon),
          colorIndex: Value(_color),
        ),
      );
      var geofenceOk = true;
      try {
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
      } catch (_) {
        geofenceOk = false;
      }
      WatchControl.ensureRunning();
      if (!mounted) return;
      if (!geofenceOk) {
        _snack(
          'Saved, but Android could not set up its location alert. '
          'Is the phone\'s location on?',
        );
      }
      Navigator.pop(context);
    } catch (e) {
      _snack('Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildMap() {
    const b = _mapBrightness;
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _center,
            initialZoom: 16,
            onPositionChanged: (camera, hasGesture) {
              setState(() {
                _center = camera.center;
                if (hasGesture) _locationKnown = true;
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

  Widget _searchSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          onTap: () => _animateSheet(_maxExtent),
          decoration: InputDecoration(
            hintText: 'Search an address or place',
            prefixIcon: const Icon(Icons.search, color: cuedoMuted),
            suffixIcon: _searching
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    tooltip: 'Search',
                    icon: const Icon(Icons.arrow_forward, color: cuedoAccent),
                    onPressed: _search,
                  ),
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        if (_searchMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _searchMessage!,
              style: const TextStyle(fontSize: 13, color: cuedoMuted),
            ),
          ),
        for (final h in _hits)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.place_outlined, color: cuedoAccent),
            title: Text(
              h.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: h.subtitle.isEmpty
                ? null
                : Text(
                    h.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
            onTap: () => _pickHit(h),
          ),
      ],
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

  Widget _buildSheet(ScrollController scroll) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: cuedoBar,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        controller: scroll,
        padding: EdgeInsets.fromLTRB(24, 0, 24, 20 + bottomInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () =>
                  _animateSheet(_extent < 0.3 ? _midExtent : _minExtent),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFF4A4258),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Center(
                      child: Text(
                        'Place details',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: cuedoInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            _searchSection(),
            const SizedBox(height: 18),
            const Text('NAME', style: _label),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              onTap: () => _animateSheet(_maxExtent),
              decoration: const InputDecoration(hintText: 'Supermarket'),
            ),
            const SizedBox(height: 18),
            const Text('ICON', style: _label),
            const SizedBox(height: 8),
            _iconPicker(),
            const SizedBox(height: 18),
            const Text('COLOUR', style: _label),
            const SizedBox(height: 8),
            _colorPicker(),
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
            // The map is exactly the visible area above the sheet, so the
            // pin always sits in the true centre of what you can see.
            final mapH = box.maxHeight * (1 - _extent) + 28;
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: mapH,
                  child: _buildMap(),
                ),
                Positioned.fill(
                  child: NotificationListener<DraggableScrollableNotification>(
                    onNotification: (n) {
                      setState(() => _extent = n.extent);
                      return false;
                    },
                    child: DraggableScrollableSheet(
                      controller: _sheetController,
                      initialChildSize: _midExtent,
                      minChildSize: _minExtent,
                      maxChildSize: _maxExtent,
                      snap: true,
                      snapSizes: const [_minExtent, _midExtent, _maxExtent],
                      builder: (context, scroll) => _buildSheet(scroll),
                    ),
                  ),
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
