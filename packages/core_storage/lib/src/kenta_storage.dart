import 'dart:io';

import 'package:drift/drift.dart';

import 'backup/backup_service.dart';
import 'database/kenta_database.dart';
import 'ids.dart';
import 'receipts/receipt_store.dart';
import 'repositories/entitlement_repository.dart';
import 'repositories/expense_repository.dart';
import 'repositories/group_repository.dart';
import 'repositories/ledger_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/settlement_repository.dart';

/// Everything the app needs from local storage, wired together.
///
/// The app creates one instance at start-up: it supplies the database
/// executor (a file on the phone, or memory in tests) and the documents
/// directory for receipt photos.
class KentaStorage {
  KentaStorage({
    required QueryExecutor executor,
    required Directory documentsDirectory,
    Clock clock = systemClock,
    IdGenerator? ids,
  }) : this._(
         KentaDatabase(executor),
         documentsDirectory,
         clock,
         ids ?? IdGenerator(),
       );

  KentaStorage._(
    this.database,
    Directory documents,
    Clock clock,
    IdGenerator ids,
  ) : receipts = ReceiptStore(documents),
      ledger = LedgerRepository(database),
      expenses = ExpenseRepository(database, clock, ids),
      settlements = SettlementRepository(database, clock, ids),
      entitlements = EntitlementRepository(database, clock),
      settings = SettingsRepository(database),
      groups = GroupRepository(
        database,
        LedgerRepository(database),
        clock,
        ids,
      ),
      backup = BackupService(
        database: database,
        receipts: ReceiptStore(documents),
        clock: clock,
        settings: SettingsRepository(database),
      );

  final KentaDatabase database;
  final ReceiptStore receipts;
  final LedgerRepository ledger;
  final GroupRepository groups;
  final ExpenseRepository expenses;
  final SettlementRepository settlements;
  final EntitlementRepository entitlements;
  final SettingsRepository settings;
  final BackupService backup;

  Future<void> close() => database.close();
}
