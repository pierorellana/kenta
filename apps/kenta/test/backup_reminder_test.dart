import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/screens/backup_reminder.dart';

import 'harness.dart';

void main() {
  final now = DateTime.utc(2027, 2, 1);
  final longAgo = now.subtract(const Duration(days: 40));

  group('backupReminderDue', () {
    test('nothing to lose without groups', () {
      expect(
        backupReminderDue(
          now: now,
          oldestGroupCreatedAt: null,
          lastBackup: null,
          snoozedUntil: null,
        ),
        isFalse,
      );
    });

    test('never backed up: due 30 days after the first group', () {
      bool due(int days) => backupReminderDue(
        now: now,
        oldestGroupCreatedAt: now.subtract(Duration(days: days)),
        lastBackup: null,
        snoozedUntil: null,
      );
      expect(due(29), isFalse);
      expect(due(30), isTrue);
    });

    test('a recent backup silences it, an old one does not', () {
      bool due(int days) => backupReminderDue(
        now: now,
        oldestGroupCreatedAt: longAgo,
        lastBackup: now.subtract(Duration(days: days)),
        snoozedUntil: null,
      );
      expect(due(3), isFalse);
      expect(due(31), isTrue);
    });

    test('"later" silences it until the snooze ends', () {
      bool due(Duration after) => backupReminderDue(
        now: now,
        oldestGroupCreatedAt: longAgo,
        lastBackup: null,
        snoozedUntil: now.add(after),
      );
      expect(due(const Duration(days: 1)), isFalse);
      expect(due(const Duration(seconds: -1)), isTrue);
    });
  });

  testWidgets('a new group does not ask for a backup', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    expect(find.text('Haz una copia de tus datos'), findsNothing);
  });

  testWidgets('an old backup shows the reminder; "Más tarde" snoozes it', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await tester.runAsync(
      () => storage.settings.set(
        'last_backup_at',
        DateTime.now()
            .toUtc()
            .subtract(const Duration(days: 40))
            .toIso8601String(),
      ),
    );
    await pumpKentaApp(tester, storage);
    expect(find.text('Haz una copia de tus datos'), findsOneWidget);

    await tapText(tester, 'Más tarde');
    expect(find.text('Haz una copia de tus datos'), findsNothing);
    final until = await tester.runAsync(
      () => storage.settings.get('backup_reminder_snoozed_until'),
    );
    expect(DateTime.parse(until!).isAfter(DateTime.now().toUtc()), isTrue);
  });

  testWidgets('"Hacer respaldo" opens Ajustes', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await tester.runAsync(
      () => storage.settings.set(
        'last_backup_at',
        DateTime.now()
            .toUtc()
            .subtract(const Duration(days: 40))
            .toIso8601String(),
      ),
    );
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Hacer respaldo');
    expect(find.text('IDIOMA'), findsOneWidget);
  });
}
