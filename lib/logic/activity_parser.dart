class PlaceInfo {
  final String name;
  final bool onArrive;
  final bool onLeave;
  const PlaceInfo(this.name, {required this.onArrive, required this.onLeave});
}

enum ActivitySource { watching, android }

class ActivityItem {
  final DateTime time;
  final bool arrived; // true = arrived, false = left
  final String placeName;
  final ActivitySource source;
  const ActivityItem(this.time, this.arrived, this.placeName, this.source);
}

/// Turns raw log lines into arrivals and departures, newest first.
/// [places] maps a place id to its name and alert settings. Ids that are not
/// in it (deleted places, the old test geofence) are skipped.
List<ActivityItem> parseActivity(
  List<String> lines,
  Map<String, PlaceInfo> places,
) {
  final out = <ActivityItem>[];
  for (final line in lines) {
    if (line.length < 28) continue;
    final time = DateTime.tryParse(line.substring(0, 26));
    if (time == null) continue;
    final parts = line.substring(27).trim().split(' ');

    bool arrived;
    ActivitySource source;
    String idText;
    if (parts.length >= 3 &&
        parts[0] == 'watch' &&
        (parts[1] == 'arrived' || parts[1] == 'left')) {
      arrived = parts[1] == 'arrived';
      source = ActivitySource.watching;
      idText = parts.sublist(2).join(' ');
    } else if (parts.length >= 2 &&
        (parts[0] == 'enter' || parts[0] == 'exit')) {
      arrived = parts[0] == 'enter';
      source = ActivitySource.android;
      idText = parts.sublist(1).join(' ');
    } else {
      continue;
    }

    for (final id in idText.split(',')) {
      final p = places[id.trim()];
      if (p == null) continue;
      if (arrived && !p.onArrive) continue;
      if (!arrived && !p.onLeave) continue;
      out.add(ActivityItem(time, arrived, p.name, source));
    }
  }
  out.sort((a, b) => b.time.compareTo(a.time));
  return out;
}
