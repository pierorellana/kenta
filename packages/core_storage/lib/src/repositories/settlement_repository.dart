import 'package:drift/drift.dart';

import '../database/kenta_database.dart';
import '../ids.dart';
import '../watch.dart';

/// Real payments between members ("marcar como pagado").
class SettlementRepository {
  SettlementRepository(this._db, this._clock, this._ids);

  final KentaDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  /// Registers that [fromMemberId] paid [amountMinor] (base currency) to
  /// [toMemberId]. Returns the settlement id.
  Future<String> add({
    required String groupId,
    required String fromMemberId,
    required String toMemberId,
    required int amountMinor,
    DateTime? date,
  }) async {
    if (amountMinor <= 0) {
      throw ArgumentError.value(amountMinor, 'amountMinor', 'must be > 0');
    }
    if (fromMemberId == toMemberId) {
      throw ArgumentError.value(
        toMemberId,
        'toMemberId',
        'must differ from the payer',
      );
    }
    final now = _clock();
    final id = _ids.newId();
    await _db.transaction(() async {
      final group =
          await (_db.select(_db.groups)
                ..where((g) => g.id.equals(groupId) & g.deletedAt.isNull()))
              .getSingleOrNull();
      if (group == null) {
        throw ArgumentError.value(groupId, 'groupId', 'does not exist');
      }
      final members =
          await (_db.select(_db.members)..where(
                (m) =>
                    m.groupId.equals(groupId) &
                    m.id.isIn([fromMemberId, toMemberId]),
              ))
              .get();
      if (members.length != 2) {
        throw ArgumentError('Both members must belong to the group');
      }
      await _db
          .into(_db.settlements)
          .insert(
            SettlementsCompanion.insert(
              id: id,
              groupId: groupId,
              fromMemberId: fromMemberId,
              toMemberId: toMemberId,
              amountMinor: amountMinor,
              date: date ?? now,
              createdAt: now,
              updatedAt: now,
            ),
          );
    });
    return id;
  }

  /// Un-marks a payment (soft delete).
  Future<void> remove(String id) async {
    final now = _clock();
    final updated =
        await (_db.update(
          _db.settlements,
        )..where((s) => s.id.equals(id) & s.deletedAt.isNull())).write(
          SettlementsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
    if (updated == 0) {
      throw ArgumentError.value(
        id,
        'id',
        'does not exist or is already removed',
      );
    }
  }

  Future<List<SettlementRow>> list(String groupId) =>
      (_db.select(_db.settlements)
            ..where((s) => s.groupId.equals(groupId) & s.deletedAt.isNull())
            ..orderBy([
              (s) => OrderingTerm.asc(s.date),
              (s) => OrderingTerm.asc(s.createdAt),
            ]))
          .get();

  Stream<List<SettlementRow>> watch(String groupId) =>
      watchQuery<List<SettlementRow>>(_db, {
        _db.settlements,
      }, () => list(groupId));
}
