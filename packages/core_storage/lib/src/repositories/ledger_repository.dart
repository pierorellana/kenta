import 'package:drift/drift.dart';
import 'package:split_engine/split_engine.dart';

import '../database/kenta_database.dart';
import '../watch.dart';
import 'models.dart';

/// Computes balances and settlement suggestions from what is stored.
class LedgerRepository {
  LedgerRepository(this._db);

  final KentaDatabase _db;

  /// Members of a group in group order: by position, then id (stable).
  Future<List<MemberRow>> membersInOrder(String groupId) {
    return (_db.select(_db.members)
          ..where((m) => m.groupId.equals(groupId))
          ..orderBy([
            (m) => OrderingTerm.asc(m.position),
            (m) => OrderingTerm.asc(m.id),
          ]))
        .get();
  }

  /// Loads the ledger of [groupId], or `null` if the group does not exist or
  /// was deleted. Throws [InvariantViolation] if stored data is corrupt.
  Future<GroupLedger?> load(String groupId) async {
    final group =
        await (_db.select(_db.groups)
              ..where((g) => g.id.equals(groupId) & g.deletedAt.isNull()))
            .getSingleOrNull();
    if (group == null) return null;
    return _build(group, await membersInOrder(groupId));
  }

  Stream<GroupLedger?> watch(String groupId) => watchQuery<_Box>(_db, {
    _db.groups,
    _db.members,
    _db.expenses,
    _db.expensePayers,
    _db.expenseShares,
    _db.settlements,
  }, () async => _Box(await load(groupId))).map((box) => box.ledger);

  Future<GroupLedger> _build(GroupRow group, List<MemberRow> members) async {
    final expenses = await (_db.select(
      _db.expenses,
    )..where((e) => e.groupId.equals(group.id) & e.deletedAt.isNull())).get();
    final ids = expenses.map((e) => e.id).toList();
    final payers = ids.isEmpty
        ? <ExpensePayerRow>[]
        : await (_db.select(
            _db.expensePayers,
          )..where((p) => p.expenseId.isIn(ids))).get();
    final shares = ids.isEmpty
        ? <ExpenseShareRow>[]
        : await (_db.select(
            _db.expenseShares,
          )..where((s) => s.expenseId.isIn(ids))).get();
    final settlements =
        await (_db.select(_db.settlements)
              ..where((s) => s.groupId.equals(group.id) & s.deletedAt.isNull())
              ..orderBy([
                (s) => OrderingTerm.asc(s.date),
                (s) => OrderingTerm.asc(s.createdAt),
              ]))
            .get();

    final paidBy = <String, Map<String, int>>{};
    for (final p in payers) {
      (paidBy[p.expenseId] ??= {})[p.memberId] = p.paidBaseMinor;
    }
    final sharesBy = <String, Map<String, int>>{};
    for (final s in shares) {
      (sharesBy[s.expenseId] ??= {})[s.memberId] = s.shareMinor;
    }

    final memberIds = members.map((m) => m.id).toList();
    final balances = computeBalances(
      memberIds: memberIds,
      expenses: [
        for (final e in expenses)
          LedgerExpense(
            paidBase: paidBy[e.id] ?? const {},
            shares: sharesBy[e.id] ?? const {},
          ),
      ],
      settlements: [
        for (final s in settlements)
          LedgerSettlement(
            fromMemberId: s.fromMemberId,
            toMemberId: s.toMemberId,
            amountMinor: s.amountMinor,
          ),
      ],
    );

    return GroupLedger(
      group: group,
      members: members,
      balances: balances,
      transfers: settle(balances, memberOrder: memberIds),
      totalSpentBase: expenses.fold<int>(
        0,
        (sum, e) => sum + e.amountBaseMinor,
      ),
      expenseCount: expenses.length,
      settlements: settlements,
    );
  }
}

class _Box {
  const _Box(this.ledger);

  final GroupLedger? ledger;
}
