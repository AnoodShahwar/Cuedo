enum Presence { inside, outside }

class PlaceReading {
  final String id;
  final double distance; // meters from you to the place
  final double radius; // the place's radius in meters
  const PlaceReading(this.id, this.distance, this.radius);
}

class PresenceEvent {
  final String placeId;
  final bool arrived; // true = arrived, false = left
  const PresenceEvent(this.placeId, {required this.arrived});
}

class PresenceTracker {
  PresenceTracker({this.exitMargin = 30, this.confirmations = 2});

  /// How far past the radius you must be before you count as having left.
  final double exitMargin;

  /// How many checks in a row must agree before a change counts.
  final int confirmations;

  final Map<String, Presence> _state = {};
  final Map<String, int> _streak = {};

  /// Feed in one round of readings. Returns the arrivals and departures
  /// that just became certain.
  List<PresenceEvent> update(List<PlaceReading> readings) {
    final events = <PresenceEvent>[];
    for (final r in readings) {
      final within = r.distance <= r.radius;
      final beyond = r.distance > r.radius + exitMargin;
      final current = _state[r.id];

      // First time we see this place: remember where you are, say nothing.
      if (current == null) {
        _state[r.id] = within ? Presence.inside : Presence.outside;
        continue;
      }

      final wantsChange = current == Presence.inside ? beyond : within;
      if (!wantsChange) {
        _streak[r.id] = 0;
        continue;
      }

      final count = (_streak[r.id] ?? 0) + 1;
      if (count >= confirmations) {
        final arrived = current == Presence.outside;
        _state[r.id] = arrived ? Presence.inside : Presence.outside;
        _streak[r.id] = 0;
        events.add(PresenceEvent(r.id, arrived: arrived));
      } else {
        _streak[r.id] = count;
      }
    }
    return events;
  }

  /// Forget places that no longer exist, so a deleted place leaves no trace.
  void retain(Set<String> placeIds) {
    _state.removeWhere((id, _) => !placeIds.contains(id));
    _streak.removeWhere((id, _) => !placeIds.contains(id));
  }

  /// The current state of every place, as plain text ("inside" / "outside"),
  /// so it can be saved to a file.
  Map<String, String> snapshot() => {
    for (final e in _state.entries) e.key: e.value.name,
  };

  /// Load a saved snapshot. Places the tracker already knows are left alone,
  /// and unknown values are ignored.
  void restore(Map<String, String> saved) {
    saved.forEach((id, value) {
      if (_state.containsKey(id)) return;
      if (value == Presence.inside.name) {
        _state[id] = Presence.inside;
      } else if (value == Presence.outside.name) {
        _state[id] = Presence.outside;
      }
    });
  }
}
