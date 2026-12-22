import 'package:drift/drift.dart';
import 'package:split_engine/split_engine.dart';

import 'tables.dart';

part 'kenta_database.g.dart';

/// The local database. Everything the app knows lives here, on the phone.
@DriftDatabase(
  tables: [
    Groups,
    Members,
    Expenses,
    ExpensePayers,
    ExpenseShares,
    Settlements,
    Entitlements,
    Settings,
  ],
)
class KentaDatabase extends _$KentaDatabase {
  KentaDatabase(super.executor);

  /// Current schema version. Bump it together with a migration step and a new
  /// `drift_schemas/drift_schema_vN.json` (see `docs/decisiones.md`).
  static const int kSchemaVersion = 1;

  @override
  int get schemaVersion => kSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from > to) {
        throw StateError('Database is newer ($from) than this app ($to).');
      }
      // v1 is the first schema, so there is nothing to upgrade from yet.
      // Add the steps of every new version here and keep all of them.
    },
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless asked.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
