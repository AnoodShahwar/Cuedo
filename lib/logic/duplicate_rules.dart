import 'dart:math';

// Two places closer than this count as the same spot.
const duplicateSpotMeters = 30.0;

class KnownPlace {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  const KnownPlace(this.id, this.name, this.latitude, this.longitude);
}

/// Distance in metres between two points (haversine formula).
double distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371000.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a =
      pow(sin(dLat / 2), 2) +
      cos(rad(lat1)) * cos(rad(lat2)) * pow(sin(dLon / 2), 2);
  return 2 * earthRadius * asin(sqrt(a));
}

String _clean(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Returns a message if the place clashes with a known one, or null if fine.
/// Pass [ignoreId] when editing, so a place never clashes with itself.
String? duplicateMessage(
  List<KnownPlace> places, {
  required String name,
  required double latitude,
  required double longitude,
  String? ignoreId,
}) {
  // Same spot first: that is the one that causes double alerts.
  for (final p in places) {
    if (p.id == ignoreId) continue;
    final d = distanceMeters(latitude, longitude, p.latitude, p.longitude);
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
