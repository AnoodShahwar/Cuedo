import 'package:flutter/material.dart';

import '../app_status.dart';
import '../data/database.dart';
import '../theme.dart';
import 'add_place_screen.dart';
import 'place_detail_screen.dart';
import 'setup_screen.dart';

// Temporary: colour comes from the place id until places get a real colour
// (step 9).
Color _tileColor(String id) {
  var sum = 0;
  for (final c in id.codeUnits) {
    sum += c;
  }
  return cuedoTileColors[sum % cuedoTileColors.length];
}

class PlacesScreen extends StatelessWidget {
  /// Changes when the tab is opened, so the status warning reloads.
  final int tick;
  const PlacesScreen({super.key, this.tick = 0});

  void _addPlace(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddPlaceScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StatusBuilder(
          refreshKey: tick,
          builder: (context, status, refresh) {
            return StreamBuilder<List<PlaceRow>>(
              stream: db.watchPlaces(),
              builder: (context, snapshot) {
                final places = snapshot.data ?? [];
                final active = places.isNotEmpty && (status?.watching ?? false);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  children: [
                    Row(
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
                        _WatchingPill(active: active),
                      ],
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
                    ],
                    const SizedBox(height: 20),
                    GridView.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: 0.85,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (final p in places) _PlaceTile(place: p),
                        _AddTile(onTap: () => _addPlace(context)),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _WatchingPill extends StatelessWidget {
  final bool active;
  const _WatchingPill({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: cuedoSurface,
        borderRadius: BorderRadius.circular(20),
      ),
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
    );
  }
}

class _PlaceTile extends StatelessWidget {
  final PlaceRow place;
  const _PlaceTile({required this.place});

  String get _line {
    if (place.onArrive && place.onLeave) return 'Arrive · Leave';
    if (place.onArrive) return 'Arrive';
    if (place.onLeave) return 'Leave';
    return 'No alerts';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _tileColor(place.id),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                PlaceDetailScreen(placeId: place.id, name: place.name),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cuedoTileInk.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.place, color: cuedoTileInk),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: cuedoHeadline(size: 18, color: cuedoTileInk),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _line,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: cuedoTileInk.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ],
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
