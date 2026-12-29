import 'package:drift/drift.dart';
import 'package:split_engine/split_engine.dart';

import '../database/kenta_database.dart';
import '../ids.dart';
import '../watch.dart';
import 'models.dart';

/// Expenses with their payers and shares.
class ExpenseRepository {
  ExpenseRepository(this._db, this._clock, this._ids);

  final KentaDatabase _db;

  /// When the oldest expense in the database was created, **deleted ones
  /// included**; null when there is none. A backup that is restored keeps the
  /// original dates, so this is also when the data first started to be used
  /// (the free trial is anchored to it).
  Future<DateTime?> earliestCreatedAt() async {
    final oldest = _db.expenses.createdAt.min();
    final query = _db.selectOnly(_db.expenses)..addColumns([oldest]);
    return query.map((row) => row.read(oldest)).getSingleOrNull();
  }

  final Clock _clock;
  final IdGenerator _ids;

  /// Saves a new expense, or replaces an existing one when `draft.id` is set.
  /// Returns the expense id.
  ///
  /// Re-checks the money invariants before writing and throws
  /// [InvariantViolation] if they do not hold, so a bug in the UI can never
  /// store inconsistent numbers. Everything happens in one transaction.
  Future<String> save(ExpenseDraft draft) async {
    final description = draft.description.trim();
    if (description.isEmpty || description.length > 120) {
      throw ArgumentError.value(
        draft.description,
        'description',
        'must have 1..120 characters',
      );
    }
    final b = draft.breakdown;
    _checkInvariants(b);

    final now = _clock();
    final id = draft.id ?? _ids.newId();
    await _db.transaction(() async {
      final group =
          await (_db.select(_db.groups)..where(
                (g) => g.id.equals(draft.groupId) & g.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (group == null) {
        throw ArgumentError.value(draft.groupId, 'groupId', 'does not exist');
      }
      final sameCurrency = draft.currency.code == group.baseCurrency;
      if (sameCurrency &&
          (b.rateScaled != kRateScale || b.amountBaseMinor != b.amountMinor)) {
        throw InvariantViolation(
          'Same-currency expense must have rate 1 and equal amounts',
        );
      }

      final members = await (_db.select(
        _db.members,
      )..where((m) => m.groupId.equals(group.id))).get();
      final memberIds = members.map((m) => m.id).toSet();
      for (final memberId in [
        ...b.payers.map((p) => p.memberId),
        ...b.shares.map((s) => s.memberId),
      ]) {
        if (!memberIds.contains(memberId)) {
          throw ArgumentError.value(
            memberId,
            'memberId',
            'is not in the group',
          );
        }
      }

      final existing = draft.id == null
          ? null
          : await (_db.select(
              _db.expenses,
            )..where((e) => e.id.equals(id))).getSingleOrNull();
      if (draft.id != null &&
          (existing == null || existing.groupId != group.id)) {
        throw ArgumentError.value(
          draft.id,
          'id',
          'does not exist in this group',
        );
      }

      await _db
          .into(_db.expenses)
          .insertOnConflictUpdate(
            ExpensesCompanion.insert(
              id: id,
              groupId: group.id,
              description: description,
              amountMinor: b.amountMinor,
              currency: draft.currency.code,
              rateToBase: b.rateScaled,
              amountBaseMinor: b.amountBaseMinor,
              date: draft.date,
              category: Value(draft.category.name),
              note: Value(draft.note.trim()),
              receiptPath: Value(draft.receiptPath),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      await (_db.delete(
        _db.expensePayers,
      )..where((p) => p.expenseId.equals(id))).go();
      await (_db.delete(
        _db.expenseShares,
      )..where((s) => s.expenseId.equals(id))).go();
      for (final p in b.payers) {
        await _db
            .into(_db.expensePayers)
            .insert(
              ExpensePayersCompanion.insert(
                expenseId: id,
                memberId: p.memberId,
                paidMinor: p.paidMinor,
                paidBaseMinor: p.paidBaseMinor,
              ),
            );
      }
      for (final s in b.shares) {
        await _db
            .into(_db.expenseShares)
            .insert(
              ExpenseSharesCompanion.insert(
                expenseId: id,
                memberId: s.memberId,
                shareMinor: s.shareMinor,
                splitType: b.splitType,
                weight: s.weight,
              ),
            );
      }
    });
    return id;
  }

  /// Sets (or clears, with `null`) the receipt photo of an expense without
  /// touching anything else. The path is the relative one `ReceiptStore`
  /// returned.
  Future<void> setReceiptPath(String id, String? path) async {
    final updated =
        await (_db.update(
          _db.expenses,
        )..where((e) => e.id.equals(id) & e.deletedAt.isNull())).write(
          ExpensesCompanion(
            receiptPath: Value(path),
            updatedAt: Value(_clock()),
          ),
        );
    if (updated == 0) {
      throw ArgumentError.value(id, 'id', 'does not exist or is deleted');
    }
  }

  /// Soft delete. Undo it with [restore].
  Future<void> delete(String id) async {
    final now = _clock();
    final updated =
        await (_db.update(
          _db.expenses,
        )..where((e) => e.id.equals(id) & e.deletedAt.isNull())).write(
          ExpensesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
    if (updated == 0) {
      throw ArgumentError.value(
        id,
        'id',
        'does not exist or is already deleted',
      );
    }
  }

  /// Undoes [delete] ("Deshacer").
  Future<void> restore(String id) async {
    final updated =
        await (_db.update(
          _db.expenses,
        )..where((e) => e.id.equals(id) & e.deletedAt.isNotNull())).write(
          ExpensesCompanion(
            deletedAt: const Value(null),
            updatedAt: Value(_clock()),
          ),
        );
    if (updated == 0) {
      throw ArgumentError.value(id, 'id', 'does not exist or is not deleted');
    }
  }

  Future<ExpenseDetail?> get(String id) async {
    final expense = await (_db.select(
      _db.expenses,
    )..where((e) => e.id.equals(id) & e.deletedAt.isNull())).getSingleOrNull();
    if (expense == null) return null;
    return (await _details([expense])).single;
  }

  /// Non-deleted expenses of a group, newest first.
  Future<List<ExpenseDetail>> list(String groupId) async {
    final expenses =
        await (_db.select(_db.expenses)
              ..where((e) => e.groupId.equals(groupId) & e.deletedAt.isNull())
              ..orderBy([
                (e) => OrderingTerm.desc(e.date),
                (e) => OrderingTerm.desc(e.createdAt),
                (e) => OrderingTerm.asc(e.id),
              ]))
            .get();
    return _details(expenses);
  }

  Stream<List<ExpenseDetail>> watch(String groupId) =>
      watchQuery<List<ExpenseDetail>>(_db, {
        _db.expenses,
        _db.expensePayers,
        _db.expenseShares,
      }, () => list(groupId));

  Future<List<ExpenseDetail>> _details(List<ExpenseRow> expenses) async {
    if (expenses.isEmpty) return const [];
    final ids = expenses.map((e) => e.id).toList();
    final payers = await (_db.select(
      _db.expensePayers,
    )..where((p) => p.expenseId.isIn(ids))).get();
    final shares = await (_db.select(
      _db.expenseShares,
    )..where((s) => s.expenseId.isIn(ids))).get();
    return [
      for (final e in expenses)
        ExpenseDetail(
          expense: e,
          payers: payers.where((p) => p.expenseId == e.id).toList(),
          shares: shares.where((s) => s.expenseId == e.id).toList(),
        ),
    ];
  }

  /// Invariants 1, 2 and 4 on a calculated expense.
  static void _checkInvariants(ExpenseBreakdown b) {
    if (b.amountMinor <= 0 || b.amountBaseMinor <= 0 || b.rateScaled <= 0) {
      throw InvariantViolation('Amount, base amount and rate must be positive');
    }
    if (b.payers.isEmpty || b.shares.isEmpty) {
      throw InvariantViolation('An expense needs payers and participants');
    }
    final paid = b.payers.fold<int>(0, (sum, p) => sum + p.paidMinor);
    final paidBase = b.payers.fold<int>(0, (sum, p) => sum + p.paidBaseMinor);
    final shares = b.shares.fold<int>(0, (sum, s) => sum + s.shareMinor);
    if (paid != b.amountMinor) {
      throw InvariantViolation(
        'Payers paid $paid but the expense is ${b.amountMinor}',
      );
    }
    if (paidBase != b.amountBaseMinor) {
      throw InvariantViolation(
        'Payers (base) add up to $paidBase, expected ${b.amountBaseMinor}',
      );
    }
    if (shares != b.amountBaseMinor) {
      throw InvariantViolation(
        'Shares add up to $shares, expected ${b.amountBaseMinor}',
      );
    }
    if (b.payers.any((p) => p.paidMinor < 0 || p.paidBaseMinor < 0) ||
        b.shares.any((s) => s.shareMinor < 0)) {
      throw InvariantViolation('Negative amounts are not allowed');
    }
  }
}
