import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/services/trial_controller.dart';
import 'package:split_engine/split_engine.dart';

import 'harness.dart';

class _MemoryMarker implements TrialMarker {
  _MemoryMarker([this.value]);

  DateTime? value;

  @override
  Future<DateTime?> read() async => value;

  @override
  Future<void> write(DateTime at) async => value = at;
}

Future<void> _saveExpense(KentaStorage storage) async {
  final id = await storage.groups.createGroup(
    name: 'Casa',
    icon: 'initial',
    baseCurrency: usd,
    myName: 'Tú',
    otherNames: ['Ana'],
  );
  final members = await storage.groups.members(id);
  final breakdown = (calculateExpense(
    amountMinor: 1000,
    currency: usd,
    baseCurrency: usd,
    payers: [PayerEntry(members.first.id, 1000)],
    splitType: SplitType.equal,
    entries: [for (final m in members) SplitEntry(m.id)],
  ) as Valid<ExpenseBreakdown>).value;
  await storage.expenses.save(
    ExpenseDraft(
      groupId: id,
      description: 'Pizza',
      currency: usd,
      date: DateTime.now(),
      breakdown: breakdown,
    ),
  );
}

void main() {
  late KentaStorage storage;
  late FakeEntitlementService entitlement;
  late DateTime clock;

  setUp(() {
    storage = memoryStorage();
    entitlement = FakeEntitlementService();
    clock = DateTime.utc(2026, 3, 1, 12);
  });
  tearDown(() => storage.database.close());

  TrialController controller([TrialMarker? marker]) => TrialController(
    storage: storage,
    entitlement: entitlement,
    marker: marker,
    clock: () => clock,
  );

  test('no expense yet: the trial has not started', () async {
    await controller(_MemoryMarker()).refresh();
    expect(entitlement.access.trialStarted, isFalse);
    expect(entitlement.access.canEdit, isTrue);
  });

  test(
    'the first saved expense starts the trial and writes the marker',
    () async {
      final marker = _MemoryMarker();
      final c = controller(marker);
      await _saveExpense(storage);
      await c.refresh();

      expect(entitlement.access.trialStarted, isTrue);
      expect(entitlement.access.daysLeft, kTrialDays);
      expect(marker.value, isNotNull);
      expect(
        await storage.settings.get(SettingsRepository.trialStartedAt),
        isNotNull,
      );
    },
  );

  test(
    'a marker from a previous install ends the trial on a clean database',
    () async {
      final marker = _MemoryMarker(clock.subtract(const Duration(days: 45)));
      await controller(marker).refresh();

      expect(entitlement.access.level, AccessLevel.expired);
      expect(entitlement.access.canEdit, isFalse);
    },
  );

  test('the saved date wins when it is older than the marker', () async {
    await storage.settings.set(
      SettingsRepository.trialStartedAt,
      clock.subtract(const Duration(days: 10)).toIso8601String(),
    );
    final marker = _MemoryMarker(clock.subtract(const Duration(days: 2)));
    await controller(marker).refresh();

    expect(entitlement.access.daysLeft, 20);
    // The marker is moved back to the oldest evidence.
    expect(marker.value, clock.subtract(const Duration(days: 10)));
  });

  test('going back in time does not give more days', () async {
    await storage.settings.set(
      SettingsRepository.trialStartedAt,
      clock.subtract(const Duration(days: 20)).toIso8601String(),
    );
    final c = controller();
    await c.refresh();
    expect(entitlement.access.daysLeft, 10);

    // Move the phone clock back by two weeks: the last time seen holds.
    clock = clock.subtract(const Duration(days: 14));
    await c.refresh();
    expect(entitlement.access.daysLeft, 10);
  });

  test(
    'a wrong date in the future only locks while the date is wrong',
    () async {
      await storage.settings.set(
        SettingsRepository.trialStartedAt,
        clock.toIso8601String(),
      );
      final c = controller();
      await c.refresh();
      expect(entitlement.access.canEdit, isTrue);

      // While the phone says it is a year later the trial looks over, but the
      // memory of "the latest time seen" only moves 36 hours.
      clock = clock.add(const Duration(days: 365));
      await c.refresh();
      expect(entitlement.access.canEdit, isFalse);

      // Back to the real date: it is as if nothing happened.
      clock = DateTime.utc(2026, 3, 1, 13);
      await c.refresh();
      expect(entitlement.access.canEdit, isTrue);
      expect(entitlement.access.daysLeft, greaterThanOrEqualTo(28));
    },
  );

  test('the purchase wins over an ended trial', () async {
    await controller(_MemoryMarker(clock.subtract(const Duration(days: 90))))
        .refresh();
    expect(entitlement.access.canEdit, isFalse);

    entitlement.pro = true;
    expect(entitlement.access.level, AccessLevel.purchased);
    expect(entitlement.access.canEdit, isTrue);
  });
}
