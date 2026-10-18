import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

@DataClassName('PlaceRow')
class Places extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  RealColumn get radiusMeters => real().withDefault(const Constant(150))();
  BoolColumn get onArrive => boolean().withDefault(const Constant(true))();
  BoolColumn get onLeave => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Places])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'cuedo'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(places, places.onArrive);
        await m.addColumn(places, places.onLeave);
      }
    },
  );

  Stream<List<PlaceRow>> watchPlaces() => select(places).watch();

  Future<void> savePlace(PlacesCompanion entry) =>
      into(places).insertOnConflictUpdate(entry);

  Future<void> deletePlace(String id) =>
      (delete(places)..where((t) => t.id.equals(id))).go();

  Future<String?> placeName(String id) async {
    final row = await (select(
      places,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row?.name;
  }
}

final db = AppDatabase();
