import 'package:cuedo/logic/presence_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

PlaceReading r(String id, double distance, [double radius = 100]) =>
    PlaceReading(id, distance, radius);

void main() {
  group('PresenceTracker', () {
    test('the first reading never sends an alert', () {
      final t = PresenceTracker();
      expect(t.update([r('home', 10)]), isEmpty);
      expect(t.update([r('home', 10)]), isEmpty);
    });

    test('arrives only after two readings in a row inside the radius', () {
      final t = PresenceTracker();
      t.update([r('home', 500)]); // starts outside, silently
      expect(t.update([r('home', 50)]), isEmpty); // first reading inside
      final events = t.update([r('home', 50)]); // second one confirms it
      expect(events.length, 1);
      expect(events.first.placeId, 'home');
      expect(events.first.arrived, isTrue);
    });

    test('one bad reading does not trigger an arrival', () {
      final t = PresenceTracker();
      t.update([r('home', 500)]);
      expect(t.update([r('home', 50)]), isEmpty); // a lone jump inside
      expect(t.update([r('home', 500)]), isEmpty); // back out, streak resets
      expect(t.update([r('home', 50)]), isEmpty); // inside again, only one
    });

    test('does not leave while still within the 30 m margin', () {
      final t = PresenceTracker();
      t.update([r('home', 50)]); // inside
      expect(t.update([r('home', 120)]), isEmpty); // past 100 but under 130
      expect(t.update([r('home', 120)]), isEmpty);
    });

    test('leaves after two readings in a row past the margin', () {
      final t = PresenceTracker();
      t.update([r('home', 50)]);
      expect(t.update([r('home', 131)]), isEmpty);
      final events = t.update([r('home', 131)]);
      expect(events.length, 1);
      expect(events.first.arrived, isFalse);
    });

    test('jitter around the edge sends nothing', () {
      final t = PresenceTracker();
      t.update([r('home', 95)]); // inside
      for (final d in [105.0, 95.0, 105.0, 95.0, 105.0, 95.0]) {
        expect(t.update([r('home', d)]), isEmpty);
      }
    });

    test('does not repeat an alert while you stay put', () {
      final t = PresenceTracker();
      t.update([r('home', 500)]);
      t.update([r('home', 50)]);
      expect(t.update([r('home', 50)]).length, 1); // the arrival
      expect(t.update([r('home', 50)]), isEmpty);
      expect(t.update([r('home', 40)]), isEmpty);
    });

    test('places are tracked independently', () {
      final t = PresenceTracker();
      t.update([r('home', 50), r('uni', 5000)]);
      t.update([r('home', 50), r('uni', 40)]);
      final events = t.update([r('home', 50), r('uni', 40)]);
      expect(events.length, 1);
      expect(events.first.placeId, 'uni');
      expect(events.first.arrived, isTrue);
    });

    test('a deleted place is forgotten', () {
      final t = PresenceTracker();
      t.update([r('home', 50)]);
      t.retain({}); // the place was deleted
      // If it comes back, it counts as a first reading: silent.
      expect(t.update([r('home', 500)]), isEmpty);
    });

    test('respects each place\'s own radius', () {
      final t = PresenceTracker();
      t.update([r('shop', 400, 500)]); // inside a 500 m radius
      expect(t.update([r('shop', 520, 500)]), isEmpty); // inside the margin
      expect(t.update([r('shop', 520, 500)]), isEmpty);
    });

    test('a restored state still catches a Left after a restart', () {
      final before = PresenceTracker();
      before.update([r('home', 50)]); // inside
      final saved = before.snapshot();

      final after = PresenceTracker(); // the service restarted
      after.restore(saved);
      expect(after.update([r('home', 500)]), isEmpty); // first far reading
      final events = after.update([r('home', 500)]); // second confirms
      expect(events.length, 1);
      expect(events.first.arrived, isFalse);
    });

    test('restore does not overwrite what the tracker already knows', () {
      final t = PresenceTracker();
      t.update([r('home', 500)]); // outside
      t.restore({'home': 'inside'});
      expect(t.snapshot()['home'], 'outside');
    });

    test('restore ignores unknown values', () {
      final t = PresenceTracker();
      t.restore({'home': 'banana'});
      expect(t.snapshot(), isEmpty);
    });
  });
}
