import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../data/database.dart';
import 'package:native_geofence/native_geofence.dart';
import '../main.dart' show geofenceTriggered;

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
        radiusMeters: 150,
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
      appBar: AppBar(title: const Text('My places')),
      body: StreamBuilder<List<PlaceRow>>(
        stream: db.watchPlaces(),
        builder: (context, snapshot) {
          final places = snapshot.data ?? [];
          if (places.isEmpty) {
            return const Center(child: Text('No places yet'));
          }
          return ListView(
            children: [
              for (final p in places)
                ListTile(
                  title: Text(p.name),
                  subtitle: Text(
                    '${p.latitude.toStringAsFixed(4)}, ${p.longitude.toStringAsFixed(4)}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _deletePlace(p.id),
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addPlace(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
