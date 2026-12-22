import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

import '../database/kenta_database.dart';
import '../ids.dart';
import '../receipts/receipt_store.dart';
import '../repositories/settings_repository.dart';
import 'backup_codec.dart';

/// How many rows of one kind a restore added, replaced or left alone.
@immutable
class RestoreCounts {
  const RestoreCounts({this.inserted = 0, this.updated = 0, this.skipped = 0});

  final int inserted;
  final int updated;
  final int skipped;

  RestoreCounts operator +(RestoreCounts other) => RestoreCounts(
    inserted: inserted + other.inserted,
    updated: updated + other.updated,
    skipped: skipped + other.skipped,
  );

  @override
  String toString() =>
      'inserted: $inserted, updated: $updated, skipped: $skipped';
}

@immutable
class RestoreReport {
  const RestoreReport({
    required this.groups,
    required this.members,
    required this.expenses,
    required this.settlements,
    required this.receiptsRestored,
  });

  final RestoreCounts groups;
  final RestoreCounts members;
  final RestoreCounts expenses;
  final RestoreCounts settlements;
  final int receiptsRestored;

  int get changes =>
      groups.inserted +
      groups.updated +
      members.inserted +
      members.updated +
      expenses.inserted +
      expenses.updated +
      settlements.inserted +
      settlements.updated;
}

/// Which side wins when the same UUID exists in the database and in a backup.
///
/// The record with the most recent `updatedAt` wins. Deleting a record also
/// bumps `updatedAt`, so a newer deletion beats an older edit and the other
/// way round. On an exact tie the deletion wins, so deleted data never comes
/// back by accident. Returns `true` when the backup's version should replace
/// the local one.
bool backupWins({
  required DateTime localUpdatedAt,
  required bool localDeleted,
  required DateTime remoteUpdatedAt,
  required bool remoteDeleted,
}) {
  final order = remoteUpdatedAt.compareTo(localUpdatedAt);
  if (order != 0) return order > 0;
  return remoteDeleted && !localDeleted;
}

/// Exports everything to a single `.kenta` file and merges one back.
///
/// A `.kenta` file is a zip with `datos.json` (see [BackupCodec]) and the
/// receipt photos under `recibos/`.
class BackupService {
  BackupService({
    required KentaDatabase database,
    required this._receipts,
    required this._clock,
    this._settings,
    this._codec = const BackupCodec(),
  }) : _db = database;

  static const String extension = 'kenta';
  static const String receiptsFolder = 'recibos';

  /// Safety limit for `datos.json` and for each photo (bytes).
  static const int maxEntryBytes = 64 * 1024 * 1024;

  final KentaDatabase _db;
  final ReceiptStore _receipts;
  final Clock _clock;
  final SettingsRepository? _settings;
  final BackupCodec _codec;

  /// `kenta-2026-12-22.kenta`
  String suggestedFileName() {
    final d = _clock().toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'kenta-${d.year}-${two(d.month)}-${two(d.day)}.$extension';
  }

  // ---- export -----------------------------------------------------------

  Future<List<int>> exportBytes() async {
    final now = _clock();
    final data = await _db.transaction(() async {
      final expenses = await _db.select(_db.expenses).get();
      final payers = await _db.select(_db.expensePayers).get();
      final shares = await _db.select(_db.expenseShares).get();
      return BackupData(
        schemaVersion: BackupCodec.currentVersion,
        exportedAt: now,
        groups: await _db.select(_db.groups).get(),
        members: await _db.select(_db.members).get(),
        expenses: [
          for (final e in expenses)
            BackupExpense(
              e,
              payers.where((p) => p.expenseId == e.id).toList(),
              shares.where((s) => s.expenseId == e.id).toList(),
            ),
        ],
        settlements: await _db.select(_db.settlements).get(),
      );
    });

    final archive = Archive()
      ..add(ArchiveFile.string(BackupCodec.fileName, _codec.encode(data)));
    for (final e in data.expenses) {
      final path = e.expense.receiptPath;
      if (path == null) continue;
      final bytes = await _receipts.read(path);
      if (bytes == null) continue; // photo missing on disk: keep the expense
      archive.add(
        ArchiveFile.bytes('$receiptsFolder/${p.posix.basename(path)}', bytes),
      );
    }
    final encoded = ZipEncoder().encodeBytes(archive);
    await _settings?.set(
      SettingsRepository.lastBackupAt,
      now.toIso8601String(),
    );
    return encoded;
  }

  Future<File> exportToFile(File file) async {
    final bytes = await exportBytes();
    await file.parent.create(recursive: true);
    return file.writeAsBytes(bytes, flush: true);
  }

  // ---- restore ----------------------------------------------------------

  /// Merges a `.kenta` file into the database. All or nothing: if the file is
  /// invalid, nothing changes and [BackupFormatException] is thrown.
  Future<RestoreReport> restoreBytes(List<int> bytes) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on Object {
      throw const BackupFormatException('Not a valid .kenta file');
    }
    if (archive.files.isEmpty) {
      // The zip decoder does not fail on random bytes: it returns nothing.
      throw const BackupFormatException('Not a valid .kenta file');
    }
    final dataFile = archive.findFile(BackupCodec.fileName);
    if (dataFile == null || dataFile.size > maxEntryBytes) {
      throw const BackupFormatException('The file has no readable datos.json');
    }
    final json = dataFile.readBytes();
    if (json == null) throw const BackupFormatException('datos.json is empty');
    final String text;
    try {
      text = utf8.decode(json);
    } on FormatException {
      throw const BackupFormatException('datos.json is not UTF-8 text');
    }
    final data = _codec.decode(text);

    final photos = <String, List<int>>{};
    for (final entry in archive.files) {
      if (!entry.isFile || entry.size > maxEntryBytes) continue;
      if (!entry.name.startsWith('$receiptsFolder/')) continue;
      final content = entry.readBytes();
      if (content != null) {
        photos['${ReceiptStore.folder}/${p.posix.basename(entry.name)}'] =
            content;
      }
    }

    final restoredReceipts = <String>[];
    final report = await _db.transaction(
      () => _merge(data, photos, restoredReceipts),
    );

    // Files are written only after the database committed, and only for the
    // expenses that won the merge.
    var written = 0;
    for (final path in restoredReceipts) {
      final photo = photos[path];
      if (photo == null) continue;
      final file = _receipts.fileFor(path);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(photo, flush: true);
      written++;
    }
    return RestoreReport(
      groups: report.groups,
      members: report.members,
      expenses: report.expenses,
      settlements: report.settlements,
      receiptsRestored: written,
    );
  }

  Future<RestoreReport> restoreFromFile(File file) async =>
      restoreBytes(await file.readAsBytes());

  Future<RestoreReport> _merge(
    BackupData data,
    Map<String, List<int>> photos,
    List<String> receiptsToWrite,
  ) async {
    var groups = const RestoreCounts();
    var members = const RestoreCounts();
    var expenses = const RestoreCounts();
    var settlements = const RestoreCounts();

    for (final remote in data.groups) {
      final local = await (_db.select(
        _db.groups,
      )..where((g) => g.id.equals(remote.id))).getSingleOrNull();
      if (local == null) {
        await _db.into(_db.groups).insert(remote);
        groups += const RestoreCounts(inserted: 1);
      } else if (local.baseCurrency != remote.baseCurrency) {
        throw BackupFormatException(
          'Group ${remote.id} has a different currency in the backup',
        );
      } else if (backupWins(
        localUpdatedAt: local.updatedAt,
        localDeleted: local.deletedAt != null,
        remoteUpdatedAt: remote.updatedAt,
        remoteDeleted: remote.deletedAt != null,
      )) {
        await _db.update(_db.groups).replace(remote);
        groups += const RestoreCounts(updated: 1);
      } else {
        groups += const RestoreCounts(skipped: 1);
      }
    }

    for (final remote in data.members) {
      final local = await (_db.select(
        _db.members,
      )..where((m) => m.id.equals(remote.id))).getSingleOrNull();
      if (local == null) {
        // Only one "Tú" per group: a new member is "Tú" only if there is none.
        final hasMe =
            await (_db.select(_db.members)..where(
                  (m) => m.groupId.equals(remote.groupId) & m.isMe.equals(true),
                ))
                .get();
        await _db
            .into(_db.members)
            .insert(remote.copyWith(isMe: remote.isMe && hasMe.isEmpty));
        members += const RestoreCounts(inserted: 1);
      } else if (backupWins(
        localUpdatedAt: local.updatedAt,
        localDeleted: false,
        remoteUpdatedAt: remote.updatedAt,
        remoteDeleted: false,
      )) {
        await _db
            .update(_db.members)
            .replace(remote.copyWith(isMe: local.isMe));
        members += const RestoreCounts(updated: 1);
      } else {
        members += const RestoreCounts(skipped: 1);
      }
    }

    for (final remote in data.expenses) {
      final row = remote.expense;
      final local = await (_db.select(
        _db.expenses,
      )..where((e) => e.id.equals(row.id))).getSingleOrNull();
      var wins = local == null;
      if (local != null) {
        if (local.groupId != row.groupId) {
          throw BackupFormatException(
            'Expense ${row.id} belongs to another group in the backup',
          );
        }
        wins = backupWins(
          localUpdatedAt: local.updatedAt,
          localDeleted: local.deletedAt != null,
          remoteUpdatedAt: row.updatedAt,
          remoteDeleted: row.deletedAt != null,
        );
      }
      if (!wins) {
        expenses += const RestoreCounts(skipped: 1);
        continue;
      }
      if (local == null) {
        await _db.into(_db.expenses).insert(row);
      } else {
        await _db.update(_db.expenses).replace(row);
        await (_db.delete(
          _db.expensePayers,
        )..where((x) => x.expenseId.equals(row.id))).go();
        await (_db.delete(
          _db.expenseShares,
        )..where((x) => x.expenseId.equals(row.id))).go();
      }
      for (final payer in remote.payers) {
        await _db.into(_db.expensePayers).insert(payer);
      }
      for (final share in remote.shares) {
        await _db.into(_db.expenseShares).insert(share);
      }
      expenses += local == null
          ? const RestoreCounts(inserted: 1)
          : const RestoreCounts(updated: 1);
      final receipt = row.receiptPath;
      if (receipt != null && photos.containsKey(receipt)) {
        receiptsToWrite.add(receipt);
      }
    }

    for (final remote in data.settlements) {
      final local = await (_db.select(
        _db.settlements,
      )..where((s) => s.id.equals(remote.id))).getSingleOrNull();
      if (local == null) {
        await _db.into(_db.settlements).insert(remote);
        settlements += const RestoreCounts(inserted: 1);
      } else if (backupWins(
        localUpdatedAt: local.updatedAt,
        localDeleted: local.deletedAt != null,
        remoteUpdatedAt: remote.updatedAt,
        remoteDeleted: remote.deletedAt != null,
      )) {
        await _db.update(_db.settlements).replace(remote);
        settlements += const RestoreCounts(updated: 1);
      } else {
        settlements += const RestoreCounts(skipped: 1);
      }
    }

    return RestoreReport(
      groups: groups,
      members: members,
      expenses: expenses,
      settlements: settlements,
      receiptsRestored: 0,
    );
  }
}
