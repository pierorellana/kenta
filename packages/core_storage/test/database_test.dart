import 'dart:math';

import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('IdGenerator', () {
    test('creates UUID v4 values that never repeat', () {
      final ids = IdGenerator(Random(7));
      final seen = <String>{};
      for (var i = 0; i < 10000; i++) {
        final id = ids.newId();
        expect(isUuidV4(id), isTrue, reason: id);
        expect(seen.add(id), isTrue);
      }
    });

    test('the secure generator also produces valid ids', () {
      expect(isUuidV4(IdGenerator().newId()), isTrue);
    });

    test('isUuidV4 rejects other strings', () {
      expect(isUuidV4('not-a-uuid'), isFalse);
      expect(isUuidV4('00000000-0000-1000-8000-000000000000'), isFalse); // v1
      expect(isUuidV4('../../etc/passwd'), isFalse);
    });
  });

  group('database rules', () {
    test('foreign keys are enforced', () async {
      final env = TestEnv();
      await expectLater(
        env.db
            .into(env.db.members)
            .insert(
              MembersCompanion.insert(
                id: 'x',
                groupId: 'missing-group',
                name: 'Ghost',
                position: 0,
                updatedAt: env.clock.now,
              ),
            ),
        throwsA(anything),
      );
    });

    test('an expense must have a positive amount', () async {
      final env = TestEnv();
      final g = await env.group();
      await expectLater(
        env.db
            .into(env.db.expenses)
            .insert(
              ExpensesCompanion.insert(
                id: 'e',
                groupId: g.id,
                description: 'zero',
                amountMinor: 0,
                currency: 'USD',
                rateToBase: 1000000,
                amountBaseMinor: 0,
                date: env.clock.now,
                createdAt: env.clock.now,
                updatedAt: env.clock.now,
              ),
            ),
        throwsA(anything),
      );
    });

    test('a payment cannot be from a member to themselves', () async {
      final env = TestEnv();
      final g = await env.group();
      await expectLater(
        env.db
            .into(env.db.settlements)
            .insert(
              SettlementsCompanion.insert(
                id: 's',
                groupId: g.id,
                fromMemberId: g.ids['Ana']!,
                toMemberId: g.ids['Ana']!,
                amountMinor: 100,
                date: env.clock.now,
                createdAt: env.clock.now,
                updatedAt: env.clock.now,
              ),
            ),
        throwsA(anything),
      );
    });

    test('negative shares are rejected by the database itself', () async {
      final env = TestEnv();
      final g = await env.group();
      final id = await env.equalExpense(g, payer: 'Tú', amountMinor: 1000);
      await expectLater(
        env.db.customStatement(
          'UPDATE expense_shares SET share_minor = -1 WHERE expense_id = ?',
          [id],
        ),
        throwsA(anything),
      );
    });
  });
}
