import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:core_storage/core_storage.dart';
import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

typedef Snapshot = Map<String, List<Map<String, Object?>>>;

/// Every row of every data table, in a stable order, to compare databases.
Future<Snapshot> snapshot(TestEnv env) async {
  List<Map<String, Object?>> rows(
    List<Object?> list,
    String Function(Map<String, Object?>) key,
  ) {
    final maps = [
      for (final r in list)
        Map<String, Object?>.from((r! as dynamic).toJson() as Map),
    ];
    maps.sort((a, b) => key(a).compareTo(key(b)));
    return maps;
  }

  return {
    'groups': rows(
      await env.db.select(env.db.groups).get(),
      (m) => '${m['id']}',
    ),
    'members': rows(
      await env.db.select(env.db.members).get(),
      (m) => '${m['id']}',
    ),
    'expenses': rows(
      await env.db.select(env.db.expenses).get(),
      (m) => '${m['id']}',
    ),
    'payers': rows(
      await env.db.select(env.db.expensePayers).get(),
      (m) => '${m['expenseId']}${m['memberId']}',
    ),
    'shares': rows(
      await env.db.select(env.db.expenseShares).get(),
      (m) => '${m['expenseId']}${m['memberId']}',
    ),
    'settlements': rows(
      await env.db.select(env.db.settlements).get(),
      (m) => '${m['id']}',
    ),
  };
}

class Populated {
  Populated(this.group, this.cena, this.hospedaje, this.settlementId);

  final TestGroup group;
  final String cena;
  final String hospedaje;
  final String settlementId;
}

/// Montañita-like data with a receipt photo, a deleted expense and a payment.
Future<Populated> populate(TestEnv env) async {
  final g = await env.group();
  final hospedaje = await env.equalExpense(
    g,
    payer: 'Ana',
    amountMinor: 12000,
    description: 'Hospedaje',
  );
  env.clock.advance();
  final cena = await env.equalExpense(
    g,
    payer: 'Tú',
    amountMinor: 6800,
    description: 'Cena en Olón',
  );
  env.clock.advance();
  final path = await env.storage.receipts.save(cena, [
    1,
    2,
    3,
    4,
    5,
  ], extension: 'jpg');
  final detail = (await env.storage.expenses.get(cena))!;
  await env.storage.expenses.save(
    ExpenseDraft(
      id: cena,
      groupId: g.id,
      description: detail.expense.description,
      currency: usd,
      date: detail.expense.date,
      receiptPath: path,
      breakdown: mustCalculate(
        calculateExpense(
          amountMinor: 6800,
          currency: usd,
          baseCurrency: usd,
          payers: [PayerEntry(g.ids['Tú']!, 6800)],
          splitType: SplitType.equal,
          entries: [for (final id in g.ids.values) SplitEntry(id)],
        ),
      ),
    ),
  );
  env.clock.advance();
  final gone = await env.equalExpense(
    g,
    payer: 'Luis',
    amountMinor: 999,
    description: 'Borrado',
  );
  env.clock.advance();
  await env.storage.expenses.delete(gone);
  env.clock.advance();
  final settlement = await env.storage.settlements.add(
    groupId: g.id,
    fromMemberId: g.ids['Carla']!,
    toMemberId: g.ids['Ana']!,
    amountMinor: 3900,
  );
  return Populated(g, cena, hospedaje, settlement);
}

/// Opens a `.kenta` file, lets [change] edit its JSON and zips it again.
List<int> mutate(
  List<int> bytes,
  void Function(Map<String, dynamic> json) change, {
  void Function(Archive)? archive,
}) {
  final zip = ZipDecoder().decodeBytes(bytes);
  final json = jsonDecode(
    utf8.decode(zip.findFile('datos.json')!.readBytes()!),
  ) as Map<String, dynamic>;
  change(json);
  final out = Archive();
  for (final f in zip.files) {
    if (f.name == 'datos.json') continue;
    out.add(ArchiveFile.bytes(f.name, f.readBytes()!));
  }
  out.add(ArchiveFile.string('datos.json', jsonEncode(json)));
  archive?.call(out);
  return ZipEncoder().encodeBytes(out);
}

/// `json[key][index]` as a typed map.
Map<String, dynamic> sub(
  Map<String, dynamic> json,
  String key, [
  int index = 0,
]) => (json[key] as List<dynamic>)[index] as Map<String, dynamic>;

void main() {
  group('export and restore', () {
    test(
      'a full round trip into an empty database reproduces every row',
      () async {
        final a = TestEnv(seed: 1);
        await populate(a);
        final bytes = await a.storage.backup.exportBytes();

        final b = TestEnv(seed: 2);
        final report = await b.storage.backup.restoreBytes(bytes);
        expect(await snapshot(b), await snapshot(a));
        expect(report.groups.inserted, 1);
        expect(report.members.inserted, 4);
        expect(report.expenses.inserted, 3); // includes the deleted one
        expect(report.settlements.inserted, 1);
        expect(report.receiptsRestored, 1);
      },
    );

    test('balances are the same after restoring', () async {
      final a = TestEnv(seed: 1);
      final p = await populate(a);
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreBytes(await a.storage.backup.exportBytes());
      final la = (await a.storage.ledger.load(p.group.id))!;
      final lb = (await b.storage.ledger.load(p.group.id))!;
      expect(lb.balances, la.balances);
      expect(lb.transfers, la.transfers);
      expect(lb.balances.values.fold<int>(0, (x, y) => x + y), 0);
    });

    test('the receipt photo travels with the backup', () async {
      final a = TestEnv(seed: 1);
      final p = await populate(a);
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreBytes(await a.storage.backup.exportBytes());
      final restored = (await b.storage.expenses.get(p.cena))!;
      expect(restored.expense.receiptPath, startsWith('receipts/'));
      expect(await b.storage.receipts.read(restored.expense.receiptPath!), [
        1,
        2,
        3,
        4,
        5,
      ]);
    });

    test(
      'the file is a zip with datos.json, schemaVersion and the photos',
      () async {
        final a = TestEnv();
        await populate(a);
        final zip = ZipDecoder().decodeBytes(
          await a.storage.backup.exportBytes(),
        );
        final json = jsonDecode(
          utf8.decode(zip.findFile('datos.json')!.readBytes()!),
        ) as Map<String, dynamic>;
        expect(json['app'], 'kenta');
        expect(json['schemaVersion'], 1);
        expect((json['expenses'] as List<dynamic>), hasLength(3));
        expect(
          zip.files.where((f) => f.name.startsWith('recibos/')),
          hasLength(1),
        );
      },
    );

    test('money is written as integers, never as decimals', () async {
      final a = TestEnv();
      await populate(a);
      final zip = ZipDecoder().decodeBytes(
        await a.storage.backup.exportBytes(),
      );
      final text = utf8.decode(zip.findFile('datos.json')!.readBytes()!);
      expect(
        RegExp(
          r'"(amountMinor|paidMinor|paidBaseMinor|shareMinor|amountBaseMinor|rateToBase)": -?\d+\.',
        ).hasMatch(text),
        isFalse,
      );
    });

    test('restoring twice changes nothing the second time', () async {
      final a = TestEnv(seed: 1);
      await populate(a);
      final bytes = await a.storage.backup.exportBytes();
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreBytes(bytes);
      final before = await snapshot(b);
      final again = await b.storage.backup.restoreBytes(bytes);
      expect(again.changes, 0);
      expect(again.expenses.skipped, 3);
      expect(await snapshot(b), before);
    });

    test('works with files on disk and names the file by date', () async {
      final a = TestEnv(seed: 1);
      await populate(a);
      expect(
        a.storage.backup.suggestedFileName(),
        matches(RegExp(r'^kenta-2026-12-\d\d\.kenta$')),
      );
      final file = await a.storage.backup.exportToFile(
        File('${a.documents.path}/out/backup.kenta'),
      );
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreFromFile(file);
      expect(await snapshot(b), await snapshot(a));
    });

    test('exporting remembers when the last backup happened', () async {
      final a = TestEnv();
      await populate(a);
      await a.storage.backup.exportBytes();
      expect(
        await a.storage.settings.get(SettingsRepository.lastBackupAt),
        a.clock.now.toIso8601String(),
      );
    });

    test('an expense whose photo is missing on disk still exports', () async {
      final a = TestEnv();
      final p = await populate(a);
      final path = (await a.storage.expenses.get(p.cena))!.expense.receiptPath!;
      await a.storage.receipts.delete(path);
      final b = TestEnv(seed: 2);
      final report = await b.storage.backup.restoreBytes(
        await a.storage.backup.exportBytes(),
      );
      expect(report.expenses.inserted, 3);
      expect(report.receiptsRestored, 0);
    });

    test('an empty database exports and restores', () async {
      final a = TestEnv();
      final b = TestEnv(seed: 2);
      final report = await b.storage.backup.restoreBytes(
        await a.storage.backup.exportBytes(),
      );
      expect(report.changes, 0);
    });
  });

  group('merge rules', () {
    test(
      'the most recent updatedAt wins: newer backup replaces local data',
      () async {
        final a = TestEnv(seed: 1);
        final p = await populate(a);
        final b = TestEnv(seed: 2);
        await b.storage.backup.restoreBytes(
          await a.storage.backup.exportBytes(),
        );

        a.clock.advance(const Duration(hours: 1));
        await a.equalExpense(
          p.group,
          payer: 'Luis',
          amountMinor: 8000,
          among: const ['Luis', 'Ana'],
          id: p.hospedaje,
          description: 'Hospedaje v2',
        );
        final report = await b.storage.backup.restoreBytes(
          await a.storage.backup.exportBytes(),
        );

        expect(report.expenses.updated, 1);
        expect(await snapshot(b), await snapshot(a));
        final detail = (await b.storage.expenses.get(p.hospedaje))!;
        expect(detail.expense.description, 'Hospedaje v2');
        expect(detail.payers.single.memberId, p.group.ids['Luis']);
        expect(detail.shares, hasLength(2));
      },
    );

    test('an older backup never overwrites newer local data', () async {
      final a = TestEnv(seed: 1);
      final p = await populate(a);
      final old = await a.storage.backup.exportBytes();
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreBytes(old);

      b.clock.advance(const Duration(days: 1));
      await b.equalExpense(
        p.group,
        payer: 'Tú',
        amountMinor: 5000,
        id: p.hospedaje,
        description: 'Cambio local',
      );
      final before = await snapshot(b);
      final report = await b.storage.backup.restoreBytes(old);
      expect(report.expenses.updated, 0);
      expect(await snapshot(b), before);
      expect(
        (await b.storage.expenses.get(p.hospedaje))!.expense.description,
        'Cambio local',
      );
    });

    test('a deletion made later in the backup is respected', () async {
      final a = TestEnv(seed: 1);
      final p = await populate(a);
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreBytes(await a.storage.backup.exportBytes());

      a.clock.advance(const Duration(hours: 2));
      await a.storage.expenses.delete(p.hospedaje);
      await b.storage.backup.restoreBytes(await a.storage.backup.exportBytes());

      expect(await b.storage.expenses.get(p.hospedaje), isNull);
      expect(await snapshot(b), await snapshot(a));
    });

    test(
      'a local deletion made later is not undone by an older backup',
      () async {
        final a = TestEnv(seed: 1);
        final p = await populate(a);
        final old = await a.storage.backup.exportBytes();
        final b = TestEnv(seed: 2);
        await b.storage.backup.restoreBytes(old);

        b.clock.advance(const Duration(hours: 3));
        await b.storage.expenses.delete(p.hospedaje);
        await b.storage.backup.restoreBytes(old);
        expect(await b.storage.expenses.get(p.hospedaje), isNull);
      },
    );

    test('a deleted group stays deleted', () async {
      final a = TestEnv(seed: 1);
      final p = await populate(a);
      final old = await a.storage.backup.exportBytes();
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreBytes(old);
      b.clock.advance(const Duration(hours: 1));
      await b.storage.groups.deleteGroup(p.group.id);
      await b.storage.backup.restoreBytes(old);
      expect(await b.storage.groups.get(p.group.id), isNull);
      expect(await b.storage.groups.listSummaries(), isEmpty);
    });

    test(
      'an undone deletion (restore) in a newer backup brings the expense back',
      () async {
        final a = TestEnv(seed: 1);
        final p = await populate(a);
        a.clock.advance();
        await a.storage.expenses.delete(p.hospedaje);
        final b = TestEnv(seed: 2);
        await b.storage.backup.restoreBytes(
          await a.storage.backup.exportBytes(),
        );
        expect(await b.storage.expenses.get(p.hospedaje), isNull);
        a.clock.advance();
        await a.storage.expenses.restore(p.hospedaje);
        await b.storage.backup.restoreBytes(
          await a.storage.backup.exportBytes(),
        );
        expect(await b.storage.expenses.get(p.hospedaje), isNotNull);
      },
    );

    test(
      'data that exists on only one side is kept: two devices combine',
      () async {
        final a = TestEnv(seed: 1);
        await populate(a);
        final b = TestEnv(seed: 2);
        final other = await b.group(
          name: 'Departamento',
          others: const ['Zoe'],
        );
        await b.equalExpense(other, payer: 'Zoe', amountMinor: 1000);
        await b.storage.backup.restoreBytes(
          await a.storage.backup.exportBytes(),
        );
        expect(await b.storage.groups.listSummaries(), hasLength(2));
        expect((await b.storage.ledger.load(other.id))!.expenseCount, 1);
      },
    );

    test('the local "Tú" is kept even if the backup says otherwise', () async {
      final a = TestEnv(seed: 1);
      final p = await populate(a);
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreBytes(await a.storage.backup.exportBytes());
      // On this phone the user is Ana.
      await b.db.customStatement(
        'UPDATE members SET is_me = (id = ?) WHERE group_id = ?',
        [p.group.ids['Ana'], p.group.id],
      );
      a.clock.advance(const Duration(hours: 1));
      await a.storage.groups.renameMember(p.group.ids['Ana']!, 'Ana María');
      await a.storage.groups.renameMember(p.group.ids['Tú']!, 'Yo');
      await b.storage.backup.restoreBytes(await a.storage.backup.exportBytes());
      final members = await b.storage.groups.members(p.group.id);
      expect(members.firstWhere((m) => m.isMe).name, 'Ana María');
      expect(members.where((m) => m.isMe), hasLength(1));
      expect(members.map((m) => m.name), contains('Yo'));
    });

    test('photos are only written for expenses that won the merge', () async {
      final a = TestEnv(seed: 1);
      final p = await populate(a);
      final old = await a.storage.backup.exportBytes();
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreBytes(old);
      final path = (await b.storage.expenses.get(p.cena))!.expense.receiptPath!;
      b.clock.advance(const Duration(hours: 1));
      await b.storage.receipts.save(p.cena, [9, 9, 9]); // newer local photo
      await b.db.customStatement(
        'UPDATE expenses SET updated_at = ? WHERE id = ?',
        [b.clock.now.toIso8601String(), p.cena],
      );
      final report = await b.storage.backup.restoreBytes(old);
      expect(report.receiptsRestored, 0);
      expect(await b.storage.receipts.read(path), [9, 9, 9]);
    });

    test('backupWins: newest wins, deletion wins a tie, equal keeps local', () {
      final t = DateTime.utc(2026, 12, 22);
      final later = t.add(const Duration(seconds: 1));
      bool wins(
        DateTime local,
        bool localDel,
        DateTime remote,
        bool remoteDel,
      ) => backupWins(
        localUpdatedAt: local,
        localDeleted: localDel,
        remoteUpdatedAt: remote,
        remoteDeleted: remoteDel,
      );
      expect(wins(t, false, later, false), isTrue);
      expect(wins(later, false, t, false), isFalse);
      expect(wins(t, false, t, false), isFalse);
      expect(wins(t, false, t, true), isTrue); // tie: deleted wins
      expect(wins(t, true, t, false), isFalse);
      expect(wins(t, true, t, true), isFalse);
      expect(wins(later, false, t, true), isFalse); // edit after delete wins
    });
  });

  group('invalid files change nothing', () {
    late TestEnv source;
    late List<int> good;

    setUp(() async {
      source = TestEnv(seed: 1);
      await populate(source);
      good = await source.storage.backup.exportBytes();
    });

    /// The file is refused with a message containing [because], and a
    /// database that already had data stays exactly as it was.
    Future<void> rejects(List<int> bytes, {required String because}) async {
      final target = TestEnv(seed: 5);
      final existing = await target.group(name: 'Local');
      await target.equalExpense(existing, payer: 'Tú', amountMinor: 500);
      final before = await snapshot(target);
      await expectLater(
        target.storage.backup.restoreBytes(bytes),
        throwsA(
          isA<BackupFormatException>().having(
            (e) => e.message,
            'message',
            contains(because),
          ),
        ),
      );
      expect(
        await snapshot(target),
        before,
        reason: 'database must be untouched',
      );
    }

    Map<String, dynamic> firstExpense(Map<String, dynamic> j) =>
        (j['expenses'] as List<dynamic>)[0] as Map<String, dynamic>;

    test(
      'not a zip',
      () => rejects(utf8.encode('hello'), because: 'Not a valid'),
    );
    test('empty file', () => rejects(<int>[], because: 'Not a valid'));

    test('a zip without datos.json', () {
      final zip = Archive()..add(ArchiveFile.string('otro.txt', 'x'));
      return rejects(ZipEncoder().encodeBytes(zip), because: 'datos.json');
    });

    test('datos.json that is not JSON', () {
      final zip = Archive()..add(ArchiveFile.string('datos.json', '{nope'));
      return rejects(ZipEncoder().encodeBytes(zip), because: 'not valid JSON');
    });

    test(
      'a JSON of another app',
      () => rejects(
        mutate(good, (j) => j['app'] = 'other'),
        because: 'not created by Kenta',
      ),
    );
    test(
      'a backup from a newer version',
      () => rejects(
        mutate(good, (j) => j['schemaVersion'] = 99),
        because: 'newer version',
      ),
    );
    test(
      'schemaVersion 0',
      () => rejects(
        mutate(good, (j) => j['schemaVersion'] = 0),
        because: 'Unsupported',
      ),
    );
    test(
      'money with decimals',
      () => rejects(
        mutate(good, (j) => firstExpense(j)['amountMinor'] = 100.5),
        because: 'integer',
      ),
    );
    test(
      'money as text',
      () => rejects(
        mutate(good, (j) => firstExpense(j)['amountMinor'] = '100'),
        because: 'integer',
      ),
    );
    test(
      'negative amount',
      () => rejects(
        mutate(good, (j) => sub(j, 'settlements')['amountMinor'] = -5),
        because: '> 0',
      ),
    );

    test('payers that do not add up to the amount (invariant 1)', () {
      return rejects(
        mutate(
          good,
          (j) => sub(firstExpense(j), 'payers')['paidMinor'] =
              (sub(firstExpense(j), 'payers')['paidMinor'] as int) + 1,
        ),
        because: 'does not add up',
      );
    });

    test('shares that do not add up to the base amount (invariant 2)', () {
      return rejects(
        mutate(
          good,
          (j) => sub(firstExpense(j), 'shares')['shareMinor'] =
              (sub(firstExpense(j), 'shares')['shareMinor'] as int) + 1,
        ),
        because: 'does not add up',
      );
    });

    test('an expense using a member that is not in its group', () {
      return rejects(
        mutate(
          good,
          (j) => sub(firstExpense(j), 'payers')['memberId'] =
              'ffffffff-ffff-4fff-bfff-ffffffffffff',
        ),
        because: 'outside its group',
      );
    });

    test('an unknown split type', () {
      return rejects(
        mutate(
          good,
          (j) => sub(firstExpense(j), 'shares')['splitType'] = 'magic',
        ),
        because: 'split type',
      );
    });

    test('ids that are not UUID v4', () {
      return rejects(
        mutate(good, (j) => sub(j, 'groups')['id'] = '../../etc'),
        because: 'UUID v4',
      );
    });

    test('repeated ids', () {
      return rejects(
        mutate(good, (j) {
          sub(j, 'members', 1)['id'] = sub(j, 'members')['id'];
        }),
        because: 'Repeated',
      );
    });

    test('two "Tú" in the same group', () {
      return rejects(
        mutate(good, (j) {
          for (var i = 0; i < (j['members'] as List<dynamic>).length; i++) {
            sub(j, 'members', i)['isMe'] = true;
          }
        }),
        because: 'more than one',
      );
    });

    test('a payment from a member to themselves', () {
      return rejects(
        mutate(good, (j) {
          final s =
              (j['settlements'] as List<dynamic>)[0] as Map<String, dynamic>;
          s['toMemberId'] = s['fromMemberId'];
        }),
        because: 'same sender',
      );
    });

    for (final bad in [
      '../x.jpg',
      '/etc/passwd',
      'receipts/../../x',
      'receipts/a/b.jpg',
      r'receipts\x.jpg',
      'other/x.jpg',
    ]) {
      test('unsafe receipt path "$bad"', () {
        return rejects(
          mutate(good, (j) {
            final expense = (j['expenses'] as List<dynamic>).firstWhere(
              (e) => (e as Map<String, dynamic>)['receiptPath'] != null,
            ) as Map<String, dynamic>;
            expense['receiptPath'] = bad;
          }),
          because: 'unsafe receipt path',
        );
      });
    }

    test('a failure half way rolls back what was already merged', () async {
      // Two groups: the first is new, the second exists locally with another
      // currency, which aborts the merge after the first was inserted.
      final target = TestEnv(seed: 5);
      final clash = await target.group(name: 'Choque');
      final other = TestEnv(seed: 6);
      final fresh = await other.group(name: 'Nuevo');
      final bytes = mutate(await other.storage.backup.exportBytes(), (j) {
        (j['groups'] as List<dynamic>).add({
          'id': clash.id,
          'name': 'Choque',
          'icon': 'beach',
          'baseCurrency': 'EUR',
          'createdAt': DateTime.utc(2027).toIso8601String(),
          'updatedAt': DateTime.utc(2027).toIso8601String(),
          'archivedAt': null,
          'deletedAt': null,
        });
      });
      final before = await snapshot(target);
      await expectLater(
        target.storage.backup.restoreBytes(bytes),
        throwsA(
          isA<BackupFormatException>().having(
            (e) => e.message,
            'message',
            contains('different currency'),
          ),
        ),
      );
      expect(await snapshot(target), before);
      expect(await target.storage.groups.get(fresh.id), isNull);
    });
  });

  test('zip entries with hostile names are ignored and nothing leaves the documents folder', () async {
    final a = TestEnv(seed: 1);
    await populate(a);
    final bytes = mutate(
      await a.storage.backup.exportBytes(),
      (_) {},
      archive: (zip) {
        zip.add(ArchiveFile.string('recibos/../../evil.txt', 'x'));
        zip.add(ArchiveFile.string('../evil2.txt', 'x'));
        zip.add(ArchiveFile.string('/abs/evil3.txt', 'x'));
      },
    );
    final b = TestEnv(seed: 2);
    final parent = b.documents.parent;
    final before = parent.listSync().length;
    await b.storage.backup.restoreBytes(bytes);
    expect(parent.listSync().length, before);
    final written = Directory('${b.documents.path}/receipts')
        .listSync()
        .map((f) => f.uri.pathSegments.last)
        .toList();
    expect(written, hasLength(1));
    expect(written.single, isNot(contains('evil')));
  });

  test('a backup with many expenses restores exactly', () async {
    final a = TestEnv(seed: 1);
    final g = await a.group();
    for (var i = 0; i < 300; i++) {
      a.clock.advance(const Duration(seconds: 1));
      await a.equalExpense(
        g,
        payer: ['Tú', 'Ana', 'Luis', 'Carla'][i % 4],
        amountMinor: 100 + i * 37,
        description: 'Gasto $i',
      );
    }
    final b = TestEnv(seed: 2);
    await b.storage.backup.restoreBytes(await a.storage.backup.exportBytes());
    expect(await snapshot(b), await snapshot(a));
    expect(
      (await b.storage.ledger.load(g.id))!.balances,
      (await a.storage.ledger.load(g.id))!.balances,
    );
  });
}
