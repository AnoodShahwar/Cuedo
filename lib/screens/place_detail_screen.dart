import 'package:flutter/material.dart';
import '../theme.dart';
import 'package:native_geofence/native_geofence.dart';
import '../data/database.dart';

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
  // Placeholder items. Real reminders come later.
  final Map<String, bool> _items = {'Eggs': true, 'Milk': true, 'Bread': true};

  static const _muted = Color(0xFF4B635F);
  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this place?'),
        content: Text(
          '${widget.name} and its reminders will be removed, and Cuedo will stop watching it.',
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
      // The geofence may already have expired. Deleting the place still goes ahead.
    }
    await db.deletePlace(widget.placeId);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          const Text(
            'Alerts when you arrive. 100 m around the spot.',
            style: TextStyle(color: _muted),
          ),
          const SizedBox(height: 24),
          const Text(
            'REMINDERS',
            style: TextStyle(fontWeight: FontWeight.w700, color: _muted),
          ),
          const SizedBox(height: 8),
          for (final entry in _items.entries) ...[
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cuedoBorder),
              ),
              child: CheckboxListTile(
                value: entry.value,
                onChanged: (v) =>
                    setState(() => _items[entry.key] = v ?? false),
                title: Text(
                  entry.key,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: cuedoInk,
                  ),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: cuedoTeal,
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Add an item',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: cuedoBorder),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                onPressed: () {},
                icon: const Icon(Icons.add),
                style: IconButton.styleFrom(
                  backgroundColor: cuedoTeal,
                  fixedSize: const Size(52, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Text(
            'WHAT YOU WILL SEE',
            style: TextStyle(fontWeight: FontWeight.w700, color: _muted),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cuedoInk,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cuedo  ·  now',
                  style: TextStyle(fontSize: 12, color: Color(0xFFA9C9C3)),
                ),
                const SizedBox(height: 4),
                Text(
                  'Arrived at ${widget.name}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Eggs, milk, bread',
                  style: TextStyle(color: Color(0xFFD6EEE9)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: _confirmDelete,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete place'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              side: BorderSide(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}
