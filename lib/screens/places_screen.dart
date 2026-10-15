import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../data/database.dart';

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
    await db.savePlace(
      PlacesCompanion.insert(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        latitude: position.latitude,
        longitude: position.longitude,
      ),
    );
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
                    onPressed: () => db.deletePlace(p.id),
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
