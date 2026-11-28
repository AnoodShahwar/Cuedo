import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:native_geofence/native_geofence.dart';

import '../data/database.dart';
import '../main.dart' show buildAlertText;
import '../place_style.dart';
import '../theme.dart';
import 'edit_place_screen.dart';

class PlaceDetailScreen extends StatefulWidget {
  final String placeId;
  final String name;
  const PlaceDetailScreen({
    super.key,
    required this.placeId,
    required this.name,
  });

  @override
  State<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen> {
  final _controller = TextEditingController();
  bool _isNote = false;
  late final Stream<PlaceRow?> _placeStream = db.watchPlace(widget.placeId);

  static const _label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    color: cuedoMuted,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    await db.addReminder(widget.placeId, text, isNote: _isNote);
    _controller.clear();
  }

  Future<void> _edit(PlaceRow place) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditPlaceScreen(place: place)),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Changes saved')));
    }
  }

  Future<void> _confirmDelete(String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this place?'),
        content: Text(
          '$name and its reminders will be removed, and Cuedo will stop watching it.',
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
    try {
      await NativeGeofenceManager.instance.removeGeofenceById(widget.placeId);
    } catch (_) {
      // The geofence may already be gone. Deleting the place still goes ahead.
    }
    await db.deletePlace(widget.placeId);
    if (mounted) Navigator.pop(context);
  }

  Widget _roundButton(IconData icon, String tooltip, VoidCallback? onTap) {
    return Material(
      color: cuedoTileInk.withValues(alpha: 0.14),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon),
        color: cuedoTileInk,
        onPressed: onTap,
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: cuedoTileInk.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: cuedoTileInk,
        ),
      ),
    );
  }

  Widget _header(PlaceRow? place, String name) {
    final top = MediaQuery.of(context).padding.top;
    final color = place == null ? cuedoSurface : placeColor(place.colorIndex);
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 12, 20, 24),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _roundButton(
                Icons.arrow_back,
                'Back',
                () => Navigator.pop(context),
              ),
              _roundButton(
                Icons.edit_outlined,
                'Edit place',
                place == null ? null : () => _edit(place),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: cuedoTileInk.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              place == null ? Icons.place : placeIcon(place.iconIndex),
              color: cuedoTileInk,
              size: 34,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: cuedoHeadline(size: 36, color: cuedoTileInk),
          ),
          if (place != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (place.onArrive) _chip('Arrive'),
                if (place.onLeave) _chip('Leave'),
                _chip('${place.radiusMeters.round()} m'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _mapCard(PlaceRow p) {
    final here = LatLng(p.latitude, p.longitude);
    const b = 0.8;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 150,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: here,
            initialZoom: 16,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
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
                  point: here,
                  radius: p.radiusMeters,
                  useRadiusInMeter: true,
                  color: placeColor(p.colorIndex).withValues(alpha: 0.2),
                  borderColor: placeColor(p.colorIndex),
                  borderStrokeWidth: 2,
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: here,
                  width: 30,
                  height: 30,
                  child: Icon(
                    Icons.place,
                    color: placeColor(p.colorIndex),
                    size: 30,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _previewBody(List<ReminderRow> all) {
    final t = buildAlertText(all);
    return t.lines.isEmpty ? 'No reminders' : t.lines.join('\n');
  }

  Widget _reminderRow(ReminderRow r) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          if (r.isNote)
            const Padding(
              padding: EdgeInsets.fromLTRB(11, 11, 11, 11),
              child: Icon(Icons.notes, color: cuedoMuted, size: 22),
            )
          else
            Checkbox(
              value: r.done,
              shape: const CircleBorder(),
              onChanged: (v) => db.setDone(r.id, v ?? false),
            ),
          Expanded(
            child: Text(
              r.body,
              style: TextStyle(
                fontSize: 16,
                fontWeight: r.isNote ? FontWeight.w400 : FontWeight.w600,
                fontStyle: r.isNote ? FontStyle.italic : FontStyle.normal,
                color: r.done || r.isNote ? cuedoMuted : cuedoInk,
                decoration: r.done ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            color: cuedoMuted,
            onPressed: () => db.deleteReminder(r.id),
          ),
        ],
      ),
    );
  }

  Widget _composer() {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + bottom),
      decoration: const BoxDecoration(
        color: cuedoBar,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Item')),
                ButtonSegment(value: true, label: Text('Note')),
              ],
              selected: {_isNote},
              onSelectionChanged: (s) => setState(() => _isNote = s.first),
              style: SegmentedButton.styleFrom(
                backgroundColor: cuedoRaised,
                foregroundColor: cuedoMuted,
                selectedBackgroundColor: cuedoAccent,
                selectedForegroundColor: cuedoOnAccent,
                side: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _add(),
                  decoration: InputDecoration(
                    hintText: _isNote ? 'Add a note' : 'Add an item',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                onPressed: _add,
                icon: const Icon(Icons.add),
                style: IconButton.styleFrom(
                  backgroundColor: cuedoAccent,
                  foregroundColor: cuedoOnAccent,
                  fixedSize: const Size(52, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlaceRow?>(
      stream: _placeStream,
      builder: (context, placeSnap) {
        final place = placeSnap.data;
        final name = place?.name ?? widget.name;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: place == null
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            body: StreamBuilder<List<ReminderRow>>(
              stream: db.watchReminders(widget.placeId),
              builder: (context, snapshot) {
                final all = snapshot.data ?? [];
                final items = all.where((r) => !r.isNote).toList();
                final doneCount = items.where((r) => r.done).length;

                return Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          _header(place, name),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('TO BRING', style: _label),
                                    if (items.isNotEmpty)
                                      Text(
                                        '$doneCount of ${items.length} done',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: cuedoMuted,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (all.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Text(
                                      'Nothing yet. Add an item to bring or do, or a note to see on arrival.',
                                      style: TextStyle(color: cuedoMuted),
                                    ),
                                  ),
                                for (var i = 0; i < all.length; i++) ...[
                                  if (i > 0)
                                    const Divider(
                                      height: 1,
                                      color: cuedoBorder,
                                    ),
                                  _reminderRow(all[i]),
                                ],
                                if (doneCount > 0)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton(
                                      onPressed: () =>
                                          db.clearDone(widget.placeId),
                                      child: const Text('Clear ticked items'),
                                    ),
                                  ),
                                if (place != null) ...[
                                  const SizedBox(height: 28),
                                  const Text('LOCATION', style: _label),
                                  const SizedBox(height: 8),
                                  _mapCard(place),
                                ],
                                const SizedBox(height: 28),
                                const Text('WHAT YOU WILL SEE', style: _label),
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: cuedoSurface,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Cuedo  ·  now',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: cuedoMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Arrived at $name',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: cuedoInk,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _previewBody(all),
                                        style: const TextStyle(
                                          color: cuedoMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Center(
                                  child: TextButton(
                                    onPressed: () => _confirmDelete(name),
                                    style: TextButton.styleFrom(
                                      foregroundColor: cuedoDanger,
                                    ),
                                    child: const Text('Delete place'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    _composer(),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
