import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../data/database.dart';
import 'package:native_geofence/native_geofence.dart';
import '../main.dart' show geofenceTriggered, PermissionScreen;
import '../theme.dart';
import 'add_place_screen.dart';
import 'place_detail_screen.dart';
import 'setup_screen.dart';
import 'settings_screen.dart';

class PlacesScreen extends StatelessWidget {
  const PlacesScreen({super.key});

  Future<void> _addPlace(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Name this place'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    await db.savePlace(
      PlacesCompanion.insert(
        id: id,
        name: name,
        latitude: position.latitude,
        longitude: position.longitude,
      ),
    );
    await NativeGeofenceManager.instance.createGeofence(
      Geofence(
        id: id,
        location: Location(
          latitude: position.latitude,
          longitude: position.longitude,
        ),
        radiusMeters: 100,
        triggers: {GeofenceEvent.enter, GeofenceEvent.exit},
        iosSettings: IosGeofenceSettings(initialTrigger: false),
        androidSettings: AndroidGeofenceSettings(
          initialTriggers: {GeofenceEvent.enter},
          expiration: const Duration(days: 7),
          notificationResponsiveness: const Duration(seconds: 30),
        ),
      ),
      geofenceTriggered,
    );
  }

  Future<void> _deletePlace(String id) async {
    await NativeGeofenceManager.instance.removeGeofenceById(id);
    await db.deletePlace(id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My places'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<PlaceRow>>(
        stream: db.watchPlaces(),
        builder: (context, snapshot) {
          final places = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 96),
            children: [
              _StatusBanner(count: places.length),
              const SizedBox(height: 16),
              if (places.isEmpty) const _EmptyState(),
              for (final p in places) ...[
                _PlaceCard(place: p, onDelete: () => _deletePlace(p.id)),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddPlaceScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add place'),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final int count;
  const _StatusBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F1EE),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: cuedoTeal,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            count == 1 ? 'Watching 1 place' : 'Watching $count places',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F5C52),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 80),
      child: Column(
        children: [
          Icon(Icons.place_outlined, size: 64, color: cuedoTeal),
          SizedBox(height: 12),
          Text(
            'No places yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 4),
          Text(
            'Tap Add place to save your first one',
            style: TextStyle(color: Color(0xFF4B635F)),
          ),
        ],
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  final PlaceRow place;
  final VoidCallback onDelete;
  const _PlaceCard({required this.place, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: cuedoBorder),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                PlaceDetailScreen(placeId: place.id, name: place.name),
          ),
        ),
        borderRadius: BorderRadius.circular(20),

        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0xFFD6EEE9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.place, color: cuedoTeal),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: cuedoInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      place.onArrive && place.onLeave
                          ? 'Arrive and leave'
                          : place.onArrive
                          ? 'Arrive only'
                          : 'Leave only',
                      style: const TextStyle(color: Color(0xFF4B635F)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFF4B635F)),
            ],
          ),
        ),
      ),
    );
  }
}
