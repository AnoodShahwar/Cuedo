import 'package:flutter/material.dart';

import '../data/database.dart';
import '../theme.dart';
import 'add_place_screen.dart';
import 'place_detail_screen.dart';
import 'settings_screen.dart';

class PlacesScreen extends StatelessWidget {
  const PlacesScreen({super.key});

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
                _PlaceCard(place: p),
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
        color: cuedoTint,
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
              color: cuedoOnTint,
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
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: cuedoInk,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Tap Add place to save your first one',
            style: TextStyle(color: cuedoMuted),
          ),
        ],
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  final PlaceRow place;
  const _PlaceCard({required this.place});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cuedoSurface,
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
                  color: cuedoTint,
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
                      style: const TextStyle(color: cuedoMuted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: cuedoMuted),
            ],
          ),
        ),
      ),
    );
  }
}
