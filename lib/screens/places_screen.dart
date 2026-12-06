import 'package:flutter/material.dart';
import 'package:native_geofence/native_geofence.dart';

import '../app_status.dart';
import '../data/database.dart';
import '../place_style.dart';
import '../theme.dart';
import '../watch_control.dart';
import 'add_place_screen.dart';
import 'place_detail_screen.dart';
import 'setup_screen.dart';

class PlacesScreen extends StatefulWidget {
  /// Changes when the tab is opened, so the status warning reloads.
  final int tick;
  const PlacesScreen({super.key, this.tick = 0});

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  final Set<String> _selected = {};
  final _searchController = TextEditingController();
  String _query = '';

  bool get _selecting => _selected.isNotEmpty;
  bool get _searching => _query.trim().isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _addPlace() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddPlaceScreen()),
    );
  }

  void _toggle(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  void _open(PlaceRow p) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlaceDetailScreen(placeId: p.id, name: p.name),
      ),
    );
  }

  void _onSearchChanged(String value) {
    setState(() {
      _query = value;
      _selected.clear();
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  Future<void> _onPillTap(
    AppStatus? status,
    int placeCount,
    Future<void> Function() refresh,
  ) async {
    if (status == null) return;
    if (status.watching) {
      _snack(
        placeCount == 0
            ? 'Cuedo is running. Add a place to start watching it.'
            : 'Cuedo is watching your places. You can turn it off in '
                  'Settings.',
      );
      return;
    }
    if (placeCount == 0) {
      _snack('Add a place first.');
      return;
    }
    if (!status.locationAlways) {
      _snack('Allow location all the time first.');
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SetupScreen()),
      );
      await refresh();
      return;
    }
    await WatchControl.setEnabled(true);
    await WatchControl.start();
    await Future.delayed(const Duration(milliseconds: 500));
    await refresh();
    _snack('Cuedo is now watching your places.');
  }

  Future<void> _deleteSelected() async {
    final ids = _selected.toList();
    final n = ids.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(n == 1 ? 'Delete this place?' : 'Delete $n places?'),
        content: Text(
          n == 1
              ? 'This place and its reminders will be removed, and Cuedo will '
                    'stop watching it.'
              : 'These places and their reminders will be removed, and Cuedo '
                    'will stop watching them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    for (final id in ids) {
      try {
        await NativeGeofenceManager.instance.removeGeofenceById(id);
      } catch (_) {
        // The geofence may already be gone. Deleting the place still goes on.
      }
      await db.deletePlace(id);
    }
    if (mounted) setState(_selected.clear);
  }

  Widget _topBar(bool active, VoidCallback onPillTap) {
    if (_selecting) {
      return Row(
        children: [
          IconButton(
            tooltip: 'Cancel',
            icon: const Icon(Icons.close),
            onPressed: () => setState(_selected.clear),
          ),
          const SizedBox(width: 4),
          Text('${_selected.length} selected', style: cuedoHeadline(size: 20)),
          const Spacer(),
          FilledButton(
            onPressed: _deleteSelected,
            style: FilledButton.styleFrom(
              backgroundColor: cuedoDanger,
              foregroundColor: cuedoTileInk,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child: const Text('Delete'),
          ),
        ],
      );
    }
    return Row(
      children: [
        Text('cuedo', style: cuedoHeadline(size: 22)),
        const SizedBox(width: 3),
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 8),
          decoration: const BoxDecoration(
            color: cuedoAccent,
            shape: BoxShape.circle,
          ),
        ),
        const Spacer(),
        _WatchingPill(active: active, onTap: onPillTap),
      ],
    );
  }

  Widget _searchBox() {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search your places',
        prefixIcon: const Icon(Icons.search, color: cuedoMuted),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close, color: cuedoMuted),
                onPressed: _clearSearch,
              ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_selected.clear);
      },
      child: Scaffold(
        body: SafeArea(
          child: StatusBuilder(
            refreshKey: widget.tick,
            builder: (context, status, refresh) {
              return StreamBuilder<List<PlaceRow>>(
                stream: db.watchPlaces(),
                builder: (context, snapshot) {
                  final places = snapshot.data ?? [];
                  final active =
                      places.isNotEmpty && (status?.watching ?? false);
                  final q = _query.trim().toLowerCase();
                  final shown = q.isEmpty
                      ? places
                      : places
                            .where((p) => p.name.toLowerCase().contains(q))
                            .toList();
                  return StreamBuilder<List<ReminderRow>>(
                    stream: db.watchAllReminders(),
                    builder: (context, remSnap) {
                      // Unticked items per place.
                      final toBring = <String, int>{};
                      for (final r in remSnap.data ?? const <ReminderRow>[]) {
                        if (r.isNote || r.done) continue;
                        toBring[r.placeId] = (toBring[r.placeId] ?? 0) + 1;
                      }
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                        children: [
                          _topBar(
                            active,
                            () => _onPillTap(status, places.length, refresh),
                          ),
                          const SizedBox(height: 28),
                          if (status != null && !status.allGood) ...[
                            _Warning(
                              status: status,
                              onFix: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SetupScreen(),
                                ),
                              ).then((_) => refresh()),
                            ),
                            const SizedBox(height: 20),
                          ],
                          Text('Your places', style: cuedoHeadline(size: 38)),
                          if (places.isEmpty) ...[
                            const SizedBox(height: 6),
                            const Text(
                              'Save a place to get reminders when you arrive or leave.',
                              style: TextStyle(color: cuedoMuted),
                            ),
                          ] else ...[
                            const SizedBox(height: 16),
                            _searchBox(),
                          ],
                          const SizedBox(height: 20),
                          if (_searching && shown.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Text(
                                  'No places match',
                                  style: TextStyle(color: cuedoMuted),
                                ),
                              ),
                            )
                          else
                            GridView.count(
                              crossAxisCount: 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: 1.0,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              children: [
                                if (!_selecting && !_searching)
                                  _AddTile(onTap: _addPlace),
                                for (final p in shown)
                                  _PlaceTile(
                                    place: p,
                                    toBring: toBring[p.id] ?? 0,
                                    selected: _selected.contains(p.id),
                                    onTap: () =>
                                        _selecting ? _toggle(p.id) : _open(p),
                                    onLongPress: () => _toggle(p.id),
                                  ),
                              ],
                            ),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WatchingPill extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;
  const _WatchingPill({required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cuedoSurface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active ? cuedoOk : cuedoMuted,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                active ? 'Watching' : 'Not watching',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cuedoInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceTile extends StatelessWidget {
  final PlaceRow place;
  final int toBring;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _PlaceTile({
    required this.place,
    required this.toBring,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  String get _line {
    if (toBring > 0) return '$toBring to bring';
    if (place.onArrive && place.onLeave) return 'Arrive · Leave';
    if (place.onArrive) return 'Arrive';
    if (place.onLeave) return 'Leave';
    return 'No alerts';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: selected ? cuedoInk : Colors.transparent,
          width: 3,
        ),
      ),
      child: Material(
        color: placeColor(place.colorIndex),
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: cuedoTileInk.withValues(
                      alpha: selected ? 1.0 : 0.14,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    selected ? Icons.check : placeIcon(place.iconIndex),
                    color: selected
                        ? placeColor(place.colorIndex)
                        : cuedoTileInk,
                    size: 22,
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      place.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: cuedoHeadline(size: 18, color: cuedoTileInk),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: cuedoTileInk.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  final VoidCallback onTap;
  const _AddTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedPainter(),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, color: cuedoMuted, size: 30),
              SizedBox(height: 6),
              Text(
                'Add a place',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: cuedoMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = cuedoMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)),
      );
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 8), paint);
        d += 14;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Warning extends StatelessWidget {
  final AppStatus status;
  final VoidCallback onFix;
  const _Warning({required this.status, required this.onFix});

  @override
  Widget build(BuildContext context) {
    final serious = !status.alertsPossible;
    final String title;
    final String body;
    if (!status.location) {
      title = 'Alerts are off';
      body = 'Location is not allowed.';
    } else if (!status.locationAlways) {
      title = 'Alerts are off';
      body = 'Location is only allowed while the app is open.';
    } else if (!status.notifications) {
      title = 'Alerts are off';
      body = 'Notifications are switched off.';
    } else if (!status.gpsOn) {
      title = 'Alerts are off';
      body = 'The phone\'s location is switched off.';
    } else {
      title = 'Alerts may be late';
      body = 'Battery is restricted for Cuedo.';
    }
    final color = serious ? cuedoDanger : cuedoAccent;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: serious ? const Color(0xFF2B1618) : cuedoAccentTint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: color, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: cuedoInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: const TextStyle(fontSize: 13, color: cuedoInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: onFix,
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: cuedoTileInk,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child: const Text('Fix'),
          ),
        ],
      ),
    );
  }
}
