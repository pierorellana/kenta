import 'dart:async';

import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:flutter/services.dart';

/// A copy of "when the trial started" that survives deleting the app, so
/// reinstalling does not give a new month. On iOS it is a Keychain item
/// (`ios/Runner/AppDelegate.swift`); on Android the database itself is
/// restored by the system backup, so there is no separate marker.
abstract interface class TrialMarker {
  Future<DateTime?> read();

  Future<void> write(DateTime at);
}

/// The Keychain marker over a platform channel. Anywhere the channel does not
/// exist (Android, tests, desktop) it quietly does nothing.
class SystemTrialMarker implements TrialMarker {
  const SystemTrialMarker();

  static const MethodChannel _channel = MethodChannel('kenta/trial_marker');

  @override
  Future<DateTime?> read() async {
    try {
      final value = await _channel.invokeMethod<String>('read');
      return value == null ? null : DateTime.tryParse(value);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(DateTime at) async {
    try {
      await _channel.invokeMethod<void>('write', at.toUtc().toIso8601String());
    } on Object {
      // No marker on this platform: the database copy is all there is.
    }
  }
}

/// Works out when the trial started and tells the [EntitlementService].
///
/// The trial starts with the **oldest evidence of use**: the earliest of
/// - the date saved in the settings,
/// - the date in the [TrialMarker] (survives reinstalling on iOS),
/// - the creation date of the oldest expense in the database, deleted ones
///   included. A restored backup keeps its original dates, so restoring an old
///   `.kenta` file on a fresh install does not start a new month.
///
/// The clock cannot be used to stretch it: the app remembers the latest time
/// it has seen and never goes before it. That memory moves forward at most
/// [maxStep] per reading, so one reading with a wrong date far in the future
/// cannot lock anyone out for good.
class TrialController {
  TrialController({
    required this._storage,
    required this._entitlement,
    this._marker,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const Duration maxStep = Duration(hours: 36);

  final KentaStorage _storage;
  final EntitlementService _entitlement;
  final TrialMarker? _marker;
  final DateTime Function() _clock;

  /// Reads everything again and updates the access. Safe to call often (app
  /// start, coming back to the app, after saving an expense).
  Future<void> refresh() async {
    final settings = _storage.settings;
    final clock = _clock().toUtc();

    final seen = _parse(await settings.get(SettingsRepository.clockHighWater));
    final now = seen != null && seen.isAfter(clock) ? seen : clock;
    final capped = seen == null
        ? clock
        : (clock.isBefore(seen.add(maxStep)) ? clock : seen.add(maxStep));
    if (seen == null || capped.isAfter(seen)) {
      await settings.set(
        SettingsRepository.clockHighWater,
        capped.toIso8601String(),
      );
    }

    final saved = _parse(await settings.get(SettingsRepository.trialStartedAt));
    final marked = await _marker?.read();
    final oldestExpense = (await _storage.expenses.earliestCreatedAt())
        ?.toUtc();
    final start = _earliest([saved, marked, oldestExpense]);

    if (start != null) {
      if (saved == null || saved.isAfter(start)) {
        await settings.set(
          SettingsRepository.trialStartedAt,
          start.toIso8601String(),
        );
      }
      if (_marker != null && (marked == null || marked.isAfter(start))) {
        await _marker.write(start);
      }
    }
    _entitlement.setTrial(start: start, now: now);
  }

  static DateTime? _parse(String? value) =>
      value == null ? null : DateTime.tryParse(value)?.toUtc();

  static DateTime? _earliest(List<DateTime?> values) {
    DateTime? best;
    for (final v in values) {
      if (v != null && (best == null || v.isBefore(best))) best = v;
    }
    return best;
  }
}
