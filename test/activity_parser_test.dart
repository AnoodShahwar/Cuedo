import 'package:cuedo/logic/activity_parser.dart';
import 'package:flutter_test/flutter_test.dart';

String line(String time, String msg) => '2026-10-29 $time.000000 $msg';

void main() {
  const home = PlaceInfo('Home', onArrive: true, onLeave: true);
  const work = PlaceInfo('Work', onArrive: true, onLeave: true);
  final places = {'h': home, 'w': work};

  group('parseActivity', () {
    test('reads watching arrivals and departures, newest first', () {
      final items = parseActivity([
        line('17:39:05', 'watch left h'),
        line('19:10:30', 'watch arrived h'),
      ], places);
      expect(items.length, 2);
      expect(items.first.arrived, isTrue);
      expect(items.first.placeName, 'Home');
      expect(items.first.source, ActivitySource.watching);
      expect(items.last.arrived, isFalse);
    });

    test('marks Android geofence events as android', () {
      final items = parseActivity([line('08:53:44', 'enter h')], places);
      expect(items.single.source, ActivitySource.android);
      expect(items.single.arrived, isTrue);
    });

    test('skips places that no longer exist and the old test geofence', () {
      final items = parseActivity([
        line('08:52:34', 'enter gone'),
        line('08:53:00', 'enter test-place'),
      ], places);
      expect(items, isEmpty);
    });

    test('skips an event the place does not alert for', () {
      const arriveOnly = PlaceInfo('Shop', onArrive: true, onLeave: false);
      final items = parseActivity(
        [line('10:00:00', 'watch left s'), line('10:05:00', 'watch arrived s')],
        {'s': arriveOnly},
      );
      expect(items.length, 1);
      expect(items.single.arrived, isTrue);
    });

    test('ignores everything that is not an arrival or departure', () {
      final items = parseActivity([
        line('10:00:00', 'pos acc 10m'),
        line('10:00:00', 'dist Home 4m inside'),
        line('10:00:00', 'service started'),
        'not a log line',
      ], places);
      expect(items, isEmpty);
    });

    test('handles several places in one geofence event', () {
      final items = parseActivity([line('12:00:00', 'enter h,w')], places);
      expect(items.length, 2);
    });
  });
}
