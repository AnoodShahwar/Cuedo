import 'package:flutter/material.dart';

import '../app_status.dart';
import '../data/database.dart';
import '../theme.dart';
import 'add_place_screen.dart';
import 'place_detail_screen.dart';
import 'setup_screen.dart';

class PlacesScreen extends StatelessWidget {
  /// Changes when the tab is opened, so the status warning reloads.
  final int tick;
  const PlacesScreen({super.key, this.tick = 0});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Places')),
      body: StatusBuilder(
        refreshKey: tick,
        builder: (context, status, refresh) {
          return StreamBuilder<List<PlaceRow>>(
            stream: db.watchPlaces(),
            builder: (context, snapshot) {
              final places = snapshot.data ?? [];
              return ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 96),
                children: [
                  if (status != null && !status.allGood) ...[
                    _Warning(
                      status: status,
                      onFix: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SetupScreen()),
                      ).then((_) => refresh()),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _StatusCard(
                    count: places.length,
                    watching: status?.watching ?? false,
                  ),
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
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: serious ? const Color(0xFF2B1618) : cuedoAccentTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cuedoInk,
                  ),
                ),
                Text(
                  body,
                  style: const TextStyle(fontSize: 13, color: cuedoMuted),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onFix, child: const Text('Fix')),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final int count;
  final bool watching;
  const _StatusCard({required this.count, required this.watching});

  @override
  Widget build(BuildContext context) {
    final active = count > 0 && watching;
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
              color: active ? cuedoOk : cuedoMuted,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 1 ? '1 place saved' : '$count places saved',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cuedoInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  active
                      ? 'Watching: alerts when you arrive or leave'
                      : count == 0
                      ? 'Add a place to start'
                      : 'Backup watching is off. Turn on Keep Cuedo '
                            'running in Settings.',
                  style: const TextStyle(fontSize: 13, color: cuedoMuted),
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
