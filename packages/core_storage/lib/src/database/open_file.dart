import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

/// Opens (creating it if needed) the SQLite file at [file]. SQLite runs in a
/// background isolate so the UI never waits on the disk.
///
/// This is what the app passes to `KentaStorage`; tests pass an in-memory
/// executor instead.
QueryExecutor openKentaDatabaseFile(File file) {
  file.parent.createSync(recursive: true);
  return NativeDatabase.createInBackground(file);
}

/// An empty database that lives only in memory. For tests and previews: the
/// app itself always uses [openKentaDatabaseFile].
QueryExecutor openKentaMemoryDatabase() => NativeDatabase.memory();
