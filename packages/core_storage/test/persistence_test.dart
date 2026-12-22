import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test(
    'data written to a real file survives closing and reopening it',
    () async {
      final dir = Directory.systemTemp.createTempSync('kenta_file_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/nested/kenta.sqlite');

      var storage = KentaStorage(
        executor: openKentaDatabaseFile(file),
        documentsDirectory: dir,
      );
      final groupId = await storage.groups.createGroup(
        name: 'Persistente',
        icon: 'x',
        baseCurrency: usd,
        myName: 'Tú',
        otherNames: const ['Ana'],
      );
      final members = await storage.groups.members(groupId);
      final breakdown = mustCalculate(
        calculateExpense(
          amountMinor: 10001,
          currency: usd,
          baseCurrency: usd,
          payers: [PayerEntry(members[0].id, 10001)],
          splitType: SplitType.equal,
          entries: [for (final m in members) SplitEntry(m.id)],
        ),
      );
      await storage.expenses.save(
        ExpenseDraft(
          groupId: groupId,
          description: 'Cena',
          currency: usd,
          date: DateTime.utc(2026, 12, 22),
          breakdown: breakdown,
        ),
      );
      await storage.entitlements.unlock(EntitlementRepository.proUnlock);
      await storage.close();
      expect(file.existsSync(), isTrue);

      storage = KentaStorage(
        executor: openKentaDatabaseFile(file),
        documentsDirectory: dir,
      );
      addTearDown(storage.close);
      final ledger = (await storage.ledger.load(groupId))!;
      expect(ledger.group.name, 'Persistente');
      expect(ledger.expenseCount, 1);
      expect(ledger.totalSpentBase, 10001);
      expect(ledger.balances.values.fold<int>(0, (a, b) => a + b), 0);
      expect(ledger.myBalanceMinor, 5000); // 100.01 paid, own share 50.01
      expect(
        await storage.entitlements.isUnlocked(EntitlementRepository.proUnlock),
        isTrue,
      );
    },
  );
}
