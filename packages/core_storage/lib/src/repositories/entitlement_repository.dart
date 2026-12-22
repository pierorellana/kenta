import 'package:drift/drift.dart';

import '../database/kenta_database.dart';
import '../ids.dart';
import '../watch.dart';

/// Local copy of the purchase state, so the app works without internet. The
/// store remains the source of truth and `core_paywall` confirms it.
class EntitlementRepository {
  EntitlementRepository(this._db, this._clock);

  /// Store product id of the one-time unlock (same in both stores).
  static const String proUnlock = 'pro_unlock';

  final KentaDatabase _db;
  final Clock _clock;

  Future<EntitlementRow?> get(String productId) => (_db.select(
    _db.entitlements,
  )..where((e) => e.productId.equals(productId))).getSingleOrNull();

  Future<bool> isUnlocked(String productId) async =>
      await get(productId) != null;

  /// Records the unlock. Keeps the original date if it was already unlocked.
  Future<void> unlock(String productId, {DateTime? at}) async {
    await _db
        .into(_db.entitlements)
        .insert(
          EntitlementsCompanion.insert(
            productId: productId,
            unlockedAt: at ?? _clock(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  /// Removes the local unlock (the store said the purchase is not valid).
  Future<void> revoke(String productId) => (_db.delete(
    _db.entitlements,
  )..where((e) => e.productId.equals(productId))).go();

  Stream<bool> watchUnlocked(String productId) => watchQuery<_Flag>(_db, {
    _db.entitlements,
  }, () async => _Flag(await isUnlocked(productId))).map((flag) => flag.value);
}

class _Flag {
  const _Flag(this.value);

  final bool value;
}
