import 'package:cuedo/logic/duplicate_rules.dart';
import 'package:flutter_test/flutter_test.dart';

// A saved place in Karachi to test against.
const home = KnownPlace('home', 'Home', 24.8607, 67.0011);

void main() {
  group('distanceMeters', () {
    test('0.001 degrees of latitude is about 111 m', () {
      expect(distanceMeters(24.0, 67.0, 24.001, 67.0), closeTo(111.2, 0.5));
    });

    test('the same point is 0 m away', () {
      expect(distanceMeters(24.8607, 67.0011, 24.8607, 67.0011), 0);
    });
  });

  group('duplicateMessage', () {
    test('no saved places means no clash', () {
      expect(
        duplicateMessage([], name: 'Home', latitude: 24.8, longitude: 67.0),
        isNull,
      );
    });

    test('a different name far away is fine', () {
      expect(
        duplicateMessage([home], name: 'Uni', latitude: 24.9, longitude: 67.1),
        isNull,
      );
    });

    test('the same name is refused, ignoring capitals and extra spaces', () {
      final msg = duplicateMessage(
        [home],
        name: '  hOmE ',
        latitude: 24.9,
        longitude: 67.1,
      );
      expect(msg, contains('already have a place called Home'));
    });

    test('a spot within 30 m is refused', () {
      final msg = duplicateMessage(
        [home],
        name: 'Uni',
        latitude: 24.86095, // about 28 m north
        longitude: 67.0011,
      );
      expect(msg, 'Home is already saved here.');
    });

    test('a spot about 45 m away is allowed', () {
      final msg = duplicateMessage(
        [home],
        name: 'Uni',
        latitude: 24.8611, // about 45 m north
        longitude: 67.0011,
      );
      expect(msg, isNull);
    });

    test('same spot and same name shows the spot message', () {
      final msg = duplicateMessage(
        [home],
        name: 'Home',
        latitude: 24.8607,
        longitude: 67.0011,
      );
      expect(msg, 'Home is already saved here.');
    });

    test('a place never clashes with itself when editing', () {
      final msg = duplicateMessage(
        [home],
        name: 'Home',
        latitude: 24.8607,
        longitude: 67.0011,
        ignoreId: 'home',
      );
      expect(msg, isNull);
    });

    test('ignoring one place still checks the others', () {
      const uni = KnownPlace('uni', 'Uni', 24.9, 67.1);
      final msg = duplicateMessage(
        [home, uni],
        name: 'Uni',
        latitude: 24.95,
        longitude: 67.05,
        ignoreId: 'home',
      );
      expect(msg, contains('already have a place called Uni'));
    });
  });
}
