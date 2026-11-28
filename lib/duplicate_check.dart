import 'package:geolocator/geolocator.dart';

import 'data/database.dart';

// Two places closer than this count as the same spot.
const duplicateSpotMeters = 30.0;

String _clean(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Returns a message if the place clashes with a saved one, or null if fine.
/// Pass [ignoreId] when editing, so a place never clashes with itself.
Future<String?> findDuplicate({
  required String name,
  required double latitude,
  required double longitude,
  String? ignoreId,
}) async {
  final places = await db.allPlaces();

  // Same spot first: that is the one that causes double alerts.
  for (final p in places) {
    if (p.id == ignoreId) continue;
    final d = Geolocator.distanceBetween(
      latitude,
      longitude,
      p.latitude,
      p.longitude,
    );
    if (d <= duplicateSpotMeters) {
      return '${p.name} is already saved here.';
    }
  }

  final wanted = _clean(name);
  for (final p in places) {
    if (p.id == ignoreId) continue;
    if (_clean(p.name) == wanted) {
      return 'You already have a place called ${p.name}. '
          'Pick a different name.';
    }
  }
  return null;
}
