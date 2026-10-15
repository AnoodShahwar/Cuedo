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

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Places])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'cuedo'));

  @override
  int get schemaVersion => 1;
}
