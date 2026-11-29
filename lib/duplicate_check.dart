import 'data/database.dart';
import 'logic/duplicate_rules.dart';

/// Returns a message if the place clashes with a saved one, or null if fine.
/// Pass [ignoreId] when editing, so a place never clashes with itself.
Future<String?> findDuplicate({
  required String name,
  required double latitude,
  required double longitude,
  String? ignoreId,
}) async {
  final rows = await db.allPlaces();
  return duplicateMessage(
    [for (final p in rows) KnownPlace(p.id, p.name, p.latitude, p.longitude)],
    name: name,
    latitude: latitude,
    longitude: longitude,
    ignoreId: ignoreId,
  );
}
