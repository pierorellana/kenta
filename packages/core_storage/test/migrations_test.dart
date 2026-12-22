import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:test/test.dart';

import 'generated_migrations/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('a new database is created with exactly the dumped v1 schema', () async {
    // drift_schemas/drift_schema_v1.json is committed: if someone changes a
    // table without bumping the version and writing a migration, this fails.
    final db = KentaDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 1);
  });

  test(
    'a v1 database opens with the current code and passes validation',
    () async {
      final connection = await verifier.startAt(1);
      final db = KentaDatabase(connection);
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, KentaDatabase.kSchemaVersion);
    },
  );

  test('the version of the code matches the newest dumped schema', () {
    final versions =
        Directory('drift_schemas')
            .listSync()
            .map(
              (f) => RegExp(r'drift_schema_v(\d+)\.json$').firstMatch(f.path),
            )
            .whereType<RegExpMatch>()
            .map((m) => int.parse(m.group(1)!))
            .toList()
          ..sort();
    expect(versions, isNotEmpty);
    expect(KentaDatabase.kSchemaVersion, versions.last);
    // Every version from 1 up has its dump: no gaps.
    expect(versions, List<int>.generate(versions.length, (i) => i + 1));
  });
}
