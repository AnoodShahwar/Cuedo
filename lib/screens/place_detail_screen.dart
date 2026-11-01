import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:native_geofence/native_geofence.dart';

import '../data/database.dart';
import '../main.dart' show showAlert, buildAlertText;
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

  Widget _mapHeader(PlaceRow p) {
    final here = LatLng(p.latitude, p.longitude);
    const b = 0.8;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 130,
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
                  color: cuedoAccent.withValues(alpha: 0.16),
                  borderColor: cuedoAccent,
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
                  child: const Icon(Icons.place, color: cuedoAccent, size: 30),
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
        decoration: BoxDecoration(
          color: cuedoSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cuedoBorder),
        ),
        child: Row(
          children: [
            if (r.isNote)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(Icons.notes, color: cuedoMuted, size: 22),
              )
            else
              Checkbox(
                value: r.done,
                onChanged: (v) => db.setDone(r.id, v ?? false),
              ),
            Expanded(
              child: Text(
                r.body,
                style: TextStyle(
                  fontWeight: r.isNote ? FontWeight.w400 : FontWeight.w600,
                  color: r.done ? cuedoMuted : cuedoInk,
                  decoration: r.done ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            if (r.isNote)
              Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: cuedoRaised,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Note',
                  style: TextStyle(fontSize: 12, color: Color(0xFFC4CCDB)),
                ),
              ),
            IconButton(
              icon: const Icon(Icons.close, size: 18),
              color: cuedoMuted,
              onPressed: () => db.deleteReminder(r.id),
            ),
          ],
        ),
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

        return Scaffold(
          appBar: AppBar(
            title: Text(name),
            actions: [
              IconButton(
                tooltip: 'Edit place',
                icon: const Icon(Icons.edit_outlined),
                onPressed: place == null ? null : () => _edit(place),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: StreamBuilder<List<ReminderRow>>(
            stream: db.watchReminders(widget.placeId),
            builder: (context, snapshot) {
              final all = snapshot.data ?? [];
              final items = all.where((r) => !r.isNote).toList();
              final doneCount = items.where((r) => r.done).length;
              final when = place == null
                  ? ''
                  : place.onArrive && place.onLeave
                  ? 'Arrive and leave'
                  : place.onArrive
                  ? 'Arrive only'
                  : 'Leave only';

              return ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                children: [
                  if (place == null)
                    const SizedBox(height: 130)
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _mapHeader(place),
                        const SizedBox(height: 10),
                        Text(
                          '$when · ${place.radiusMeters.round()} m',
                          style: const TextStyle(color: cuedoMuted),
                        ),
                      ],
                    ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('REMINDERS', style: _label),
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
                        'Nothing yet. Add an item to buy or do, or a note to see on arrival.',
                        style: TextStyle(color: cuedoMuted),
                      ),
                    ),
                  for (final r in all) _reminderRow(r),
                  if (doneCount > 0)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => db.clearDone(widget.placeId),
                        child: const Text('Clear ticked items'),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('Item')),
                      ButtonSegment(value: true, label: Text('Note')),
                    ],
                    selected: {_isNote},
                    onSelectionChanged: (s) =>
                        setState(() => _isNote = s.first),
                    style: SegmentedButton.styleFrom(
                      backgroundColor: cuedoRaised,
                      foregroundColor: cuedoMuted,
                      selectedBackgroundColor: cuedoAccent,
                      selectedForegroundColor: cuedoOnAccent,
                      side: BorderSide.none,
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
                  const SizedBox(height: 28),
                  const Text('WHAT YOU WILL SEE', style: _label),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cuedoRaised,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Cuedo  ·  now',
                          style: TextStyle(fontSize: 12, color: cuedoMuted),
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
                          style: const TextStyle(color: Color(0xFFC4CCDB)),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          showAlert('Arrived at $name', buildAlertText(all)),
                      child: const Text('Send me this now'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () => _confirmDelete(name),
                      style: TextButton.styleFrom(foregroundColor: cuedoDanger),
                      child: const Text('Delete place'),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
