import 'package:flutter/material.dart';

import '../data/database.dart';
import '../theme.dart';
import 'add_place_screen.dart';
import 'place_detail_screen.dart';

class PlacesScreen extends StatelessWidget {
  const PlacesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Places')),
      body: StreamBuilder<List<PlaceRow>>(
        stream: db.watchPlaces(),
        builder: (context, snapshot) {
          final places = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 96),
            children: [
              _StatusCard(count: places.length),
              if (places.isEmpty)
                const _EmptyState()
              else ...[
                const SizedBox(height: 24),
                const Text(
                  'YOUR PLACES',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: cuedoMuted,
                  ),
                ),
                const SizedBox(height: 10),
                for (final p in places) ...[
                  _PlaceCard(place: p),
                  const SizedBox(height: 10),
                ],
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
        label: const Text(
          'Add place',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final int count;
  const _StatusCard({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cuedoSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cuedoBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: count == 0 ? cuedoMuted : cuedoOk,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 1 ? 'Watching 1 place' : 'Watching $count places',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cuedoInk,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Alerts when you arrive or leave',
                  style: TextStyle(fontSize: 13, color: cuedoMuted),
                ),
              ],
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
      padding: EdgeInsets.only(top: 72),
      child: Column(
        children: [
          Icon(Icons.place_outlined, size: 56, color: cuedoAccent),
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
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: cuedoBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                PlaceDetailScreen(placeId: place.id, name: place.name),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: cuedoAccentTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.place, color: cuedoAccent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: cuedoInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (place.onArrive) const _Tag('Arrive'),
                        if (place.onLeave) const _Tag('Leave'),
                      ],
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

class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: cuedoRaised,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFFC4CCDB),
        ),
      ),
    );
  }
}
