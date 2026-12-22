import 'package:core_storage/core_storage.dart';
import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('createGroup', () {
    test('adds "Tú" first and marks exactly one member as me', () async {
      final env = TestEnv();
      final g = await env.group();
      final members = await env.storage.groups.members(g.id);
      expect(members.map((m) => m.name), ['Tú', 'Ana', 'Luis', 'Carla']);
      expect(members.map((m) => m.position), [0, 1, 2, 3]);
      expect(members.where((m) => m.isMe).map((m) => m.name), ['Tú']);
      expect(members.every((m) => isUuidV4(m.id)), isTrue);
      expect(isUuidV4(g.id), isTrue);
    });

    test('stores the base currency and trims names', () async {
      final env = TestEnv();
      final id = await env.storage.groups.createGroup(
        name: '  Cena  ',
        icon: 'food',
        baseCurrency: currencyByCode('EUR')!,
        myName: ' Yo ',
        otherNames: const [' Pau '],
      );
      final group = (await env.storage.groups.get(id))!;
      expect(group.name, 'Cena');
      expect(group.baseCurrency, 'EUR');
      expect((await env.storage.groups.members(id)).map((m) => m.name), [
        'Yo',
        'Pau',
      ]);
    });

    test('rejects empty and repeated names (ignoring case)', () async {
      final env = TestEnv();
      Future<String> create(String name, List<String> others) =>
          env.storage.groups.createGroup(
            name: name,
            icon: 'x',
            baseCurrency: usd,
            myName: 'Tú',
            otherNames: others,
          );
      await expectLater(create('   ', const []), throwsArgumentError);
      await expectLater(create('G', const ['ana', 'Ana']), throwsArgumentError);
      await expectLater(create('G', const ['tú']), throwsArgumentError);
      await expectLater(create('G', const ['']), throwsArgumentError);
      // A failed creation leaves nothing behind.
      expect(await env.db.select(env.db.groups).get(), isEmpty);
      expect(await env.db.select(env.db.members).get(), isEmpty);
    });
  });

  group('free limit count', () {
    test('counts active groups only: not archived, not deleted', () async {
      final env = TestEnv();
      final a = await env.group(name: 'A');
      final b = await env.group(name: 'B');
      final c = await env.group(name: 'C');
      expect(await env.storage.groups.countTowardFreeLimit(), 3);
      await env.storage.groups.archive(a.id);
      expect(await env.storage.groups.countTowardFreeLimit(), 2);
      await env.storage.groups.deleteGroup(b.id);
      expect(await env.storage.groups.countTowardFreeLimit(), 1);
      await env.storage.groups.unarchive(a.id);
      expect(await env.storage.groups.countTowardFreeLimit(), 2);
      expect(c.id, isNotEmpty);
    });
  });

  group('group lifecycle', () {
    test('a deleted group disappears from reads but keeps its row', () async {
      final env = TestEnv();
      final g = await env.group();
      env.clock.advance();
      await env.storage.groups.deleteGroup(g.id);
      expect(await env.storage.groups.get(g.id), isNull);
      expect(await env.storage.ledger.load(g.id), isNull);
      expect(await env.storage.groups.listSummaries(), isEmpty);
      final raw = await env.db.select(env.db.groups).get();
      expect(raw.single.deletedAt, env.clock.now);
      await expectLater(
        env.storage.groups.deleteGroup(g.id),
        throwsArgumentError,
      );
    });

    test('rename and icon update bump updatedAt', () async {
      final env = TestEnv();
      final g = await env.group();
      env.clock.advance();
      await env.storage.groups.updateGroup(g.id, name: 'Nuevo', icon: 'plane');
      final group = (await env.storage.groups.get(g.id))!;
      expect(group.name, 'Nuevo');
      expect(group.icon, 'plane');
      expect(group.updatedAt, env.clock.now);
    });

    test('summaries: active before archived, newest activity first', () async {
      final env = TestEnv();
      final old = await env.group(name: 'Viejo');
      env.clock.advance(const Duration(days: 1));
      final recent = await env.group(name: 'Reciente');
      env.clock.advance(const Duration(days: 1));
      final archived = await env.group(name: 'Archivado');
      env.clock.advance();
      await env.storage.groups.archive(archived.id);
      final summaries = await env.storage.groups.listSummaries();
      expect(summaries.map((s) => s.group.name), [
        'Reciente',
        'Viejo',
        'Archivado',
      ]);
      expect(summaries.map((s) => s.isArchived), [false, false, true]);
      expect(summaries.first.memberCount, 4);
      expect(old.id, isNot(recent.id));
    });

    test('summary shows my balance and the last activity', () async {
      final env = TestEnv();
      final g = await env.group();
      env.clock.advance(const Duration(hours: 5));
      await env.equalExpense(g, payer: 'Tú', amountMinor: 6800);
      final s = (await env.storage.groups.listSummaries()).single;
      expect(s.myBalanceMinor, 5100); // paid 68.00, own share 17.00
      expect(s.lastActivity, env.clock.now);
    });

    test('watchSummaries emits again when data changes', () async {
      final env = TestEnv();
      final g = await env.group();
      final emissions = <int>[];
      final sub = env.storage.groups.watchSummaries().listen(
        (list) => emissions.add(list.single.myBalanceMinor),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await env.equalExpense(g, payer: 'Tú', amountMinor: 4000);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(emissions.first, 0);
      expect(emissions.last, 3000);
    });
  });

  group('members', () {
    test('add, rename and payment info', () async {
      final env = TestEnv();
      final g = await env.group(others: const ['Ana']);
      final id = await env.storage.groups.addMember(g.id, 'Pedro');
      await env.storage.groups.renameMember(id, 'Pedrito');
      await env.storage.groups.setPaymentInfo(id, '  Banco Pichincha 1234  ');
      final members = await env.storage.groups.members(g.id);
      expect(members.map((m) => m.name), ['Tú', 'Ana', 'Pedrito']);
      expect(members.last.paymentInfo, 'Banco Pichincha 1234');
      expect(members.last.position, 2);
      await expectLater(
        env.storage.groups.addMember(g.id, 'ana'),
        throwsArgumentError,
      );
      await expectLater(
        env.storage.groups.renameMember(id, 'ANA'),
        throwsArgumentError,
      );
    });

    test(
      'members come back in group order even with equal positions',
      () async {
        final env = TestEnv();
        final g = await env.group(others: const ['Ana']);
        await env.db.customStatement('UPDATE members SET position = 0');
        final members = await env.storage.groups.members(g.id);
        final ids = members.map((m) => m.id).toList();
        expect(ids, [...ids]..sort());
      },
    );

    test(
      'a member used by history cannot be removed; an unused one can',
      () async {
        final env = TestEnv();
        final g = await env.group(others: const ['Ana', 'Luis']);
        await env.equalExpense(
          g,
          payer: 'Tú',
          amountMinor: 3000,
          among: const ['Tú', 'Ana'],
        );
        await expectLater(
          env.storage.groups.removeMember(g.ids['Ana']!),
          throwsA(isA<MemberInUseException>()),
        );
        await env.storage.groups.removeMember(g.ids['Luis']!);
        expect((await env.storage.groups.members(g.id)).map((m) => m.name), [
          'Tú',
          'Ana',
        ]);
        await expectLater(
          env.storage.groups.removeMember(g.ids['Tú']!),
          throwsArgumentError,
        );
      },
    );
  });
}
