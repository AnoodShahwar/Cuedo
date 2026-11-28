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
  IntColumn get iconIndex => integer().withDefault(const Constant(0))();
  IntColumn get colorIndex => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ReminderRow')
class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get placeId => text()();
  TextColumn get body => text()();
  BoolColumn get isNote => boolean().withDefault(const Constant(false))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
}

@DriftDatabase(tables: [Places, Reminders])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'cuedo'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(places, places.onArrive);
        await m.addColumn(places, places.onLeave);
      }
      if (from < 3) {
        await m.createTable(reminders);
      }
      if (from < 4) {
        await m.addColumn(places, places.iconIndex);
        await m.addColumn(places, places.colorIndex);
      }
    },
  );

  // Places
  Stream<List<PlaceRow>> watchPlaces() => select(places).watch();

  Future<List<PlaceRow>> allPlaces() => select(places).get();

  Future<PlaceRow?> placeById(String id) =>
      (select(places)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<PlaceRow?> watchPlace(String id) =>
      (select(places)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<String?> placeName(String id) async {
    final row = await placeById(id);
    return row?.name;
  }

  Future<void> savePlace(PlacesCompanion entry) =>
      into(places).insertOnConflictUpdate(entry);

  Future<void> updatePlace(
    String id, {
    required String name,
    required double radiusMeters,
    required bool onArrive,
    required bool onLeave,
    int? iconIndex,
    int? colorIndex,
    double? latitude,
    double? longitude,
  }) => (update(places)..where((t) => t.id.equals(id))).write(
    PlacesCompanion(
      name: Value(name),
      radiusMeters: Value(radiusMeters),
      onArrive: Value(onArrive),
      onLeave: Value(onLeave),
      iconIndex: iconIndex == null ? const Value.absent() : Value(iconIndex),
      colorIndex: colorIndex == null ? const Value.absent() : Value(colorIndex),
      latitude: latitude == null ? const Value.absent() : Value(latitude),
      longitude: longitude == null ? const Value.absent() : Value(longitude),
    ),
  );

  Future<void> deletePlace(String id) async {
    await (delete(reminders)..where((t) => t.placeId.equals(id))).go();
    await (delete(places)..where((t) => t.id.equals(id))).go();
  }

  // Reminders
  Stream<List<ReminderRow>> watchAllReminders() => select(reminders).watch();

  Stream<List<ReminderRow>> watchReminders(String placeId) =>
      (select(reminders)
            ..where((t) => t.placeId.equals(placeId))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .watch();

  Future<List<ReminderRow>> remindersFor(String placeId) =>
      (select(reminders)
            ..where((t) => t.placeId.equals(placeId))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .get();

  Future<void> addReminder(
    String placeId,
    String body, {
    bool isNote = false,
  }) => into(reminders).insert(
    RemindersCompanion.insert(
      placeId: placeId,
      body: body,
      isNote: Value(isNote),
    ),
  );

  Future<void> setDone(int id, bool done) =>
      (update(reminders)..where((t) => t.id.equals(id))).write(
        RemindersCompanion(done: Value(done)),
      );

  Future<void> deleteReminder(int id) =>
      (delete(reminders)..where((t) => t.id.equals(id))).go();

  Future<void> clearDone(String placeId) => (delete(
    reminders,
  )..where((t) => t.placeId.equals(placeId) & t.done.equals(true))).go();
}

final db = AppDatabase();
