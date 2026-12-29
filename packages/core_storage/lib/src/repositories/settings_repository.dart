import '../database/kenta_database.dart';
import '../watch.dart';

/// Preferences stored in the database (no extra dependency).
class SettingsRepository {
  SettingsRepository(this._db);

  static const String language = 'language'; // 'es' | 'en' | absent = system
  static const String themeMode = 'theme_mode'; // 'system' | 'light' | 'dark'
  static const String defaultCurrency = 'default_currency'; // ISO code
  static const String welcomeSeen = 'welcome_seen'; // 'true'
  static const String lastBackupAt = 'last_backup_at'; // ISO-8601 UTC

  /// When the free trial started (the oldest evidence of use), ISO-8601 UTC.
  static const String trialStartedAt = 'trial_started_at';

  /// The latest clock reading the app has seen: the trial never goes back if
  /// the phone's clock is set back. ISO-8601 UTC.
  static const String clockHighWater = 'clock_high_water';

  final KentaDatabase _db;

  Future<String?> get(String key) async {
    final row = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> set(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  Future<void> remove(String key) =>
      (_db.delete(_db.settings)..where((s) => s.key.equals(key))).go();

  Stream<String?> watch(String key) => watchQuery<_Value>(_db, {
    _db.settings,
  }, () async => _Value(await get(key))).map((v) => v.value);
}

class _Value {
  const _Value(this.value);

  final String? value;
}
