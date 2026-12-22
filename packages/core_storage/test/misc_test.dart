import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('ReceiptStore', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('kenta_receipts_'));
    tearDown(() => root.deleteSync(recursive: true));

    test('saves under receipts/ and returns a relative path', () async {
      final store = ReceiptStore(root);
      final path = await store.save('abc-123', [1, 2, 3], extension: 'PNG');
      expect(path, 'receipts/abc-123.png');
      expect(await store.read(path), [1, 2, 3]);
      await store.delete(path);
      expect(await store.read(path), isNull);
      await store.delete(path); // deleting twice is fine
    });

    test('sanitises the id and the extension', () async {
      final store = ReceiptStore(root);
      expect(
        await store.save('a/../b', [1], extension: 'j/pg'),
        'receipts/ab.jpg',
      );
      expect(await store.save('x', [1], extension: ''), 'receipts/x.jpg');
      expect(
        await store.save('y', [1], extension: 'toolongext'),
        'receipts/y.jpg',
      );
      await expectLater(store.save('///', [1]), throwsArgumentError);
    });

    test('refuses paths that leave the documents directory', () {
      final store = ReceiptStore(root);
      expect(() => store.fileFor('../outside.txt'), throwsArgumentError);
      expect(
        () => store.fileFor('receipts/../../outside.txt'),
        throwsArgumentError,
      );
      expect(() => store.fileFor('/etc/passwd'), throwsArgumentError);
    });
  });

  group('EntitlementRepository', () {
    test(
      'unlock is remembered, keeps the first date, and can be revoked',
      () async {
        final env = TestEnv();
        final repo = env.storage.entitlements;
        expect(await repo.isUnlocked(EntitlementRepository.proUnlock), isFalse);
        await repo.unlock(EntitlementRepository.proUnlock);
        final first = (await repo.get(EntitlementRepository.proUnlock))!
            .unlockedAt;
        env.clock.advance(const Duration(days: 3));
        await repo.unlock(EntitlementRepository.proUnlock);
        expect(
          (await repo.get(EntitlementRepository.proUnlock))!.unlockedAt,
          first,
        );
        expect(await repo.isUnlocked(EntitlementRepository.proUnlock), isTrue);
        await repo.revoke(EntitlementRepository.proUnlock);
        expect(await repo.isUnlocked(EntitlementRepository.proUnlock), isFalse);
      },
    );

    test('watchUnlocked follows the state', () async {
      final env = TestEnv();
      final seen = <bool>[];
      final sub = env.storage.entitlements
          .watchUnlocked(EntitlementRepository.proUnlock)
          .listen(seen.add);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await env.storage.entitlements.unlock(EntitlementRepository.proUnlock);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(seen.first, isFalse);
      expect(seen.last, isTrue);
    });

    test('the purchase state is not part of a backup', () async {
      final a = TestEnv(seed: 1);
      await a.storage.entitlements.unlock(EntitlementRepository.proUnlock);
      final b = TestEnv(seed: 2);
      await b.storage.backup.restoreBytes(await a.storage.backup.exportBytes());
      expect(
        await b.storage.entitlements.isUnlocked(
          EntitlementRepository.proUnlock,
        ),
        isFalse,
      );
    });
  });

  group('SettingsRepository', () {
    test('set, overwrite, read, remove', () async {
      final env = TestEnv();
      final s = env.storage.settings;
      expect(await s.get(SettingsRepository.language), isNull);
      await s.set(SettingsRepository.language, 'es');
      await s.set(SettingsRepository.language, 'en');
      expect(await s.get(SettingsRepository.language), 'en');
      await s.remove(SettingsRepository.language);
      expect(await s.get(SettingsRepository.language), isNull);
    });

    test('watch emits changes', () async {
      final env = TestEnv();
      final seen = <String?>[];
      final sub = env.storage.settings
          .watch(SettingsRepository.themeMode)
          .listen(seen.add);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await env.storage.settings.set(SettingsRepository.themeMode, 'dark');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(seen.first, isNull);
      expect(seen.last, 'dark');
    });
  });

  test('ExpenseCategory.fromName falls back to other', () {
    expect(ExpenseCategory.fromName('food'), ExpenseCategory.food);
    expect(ExpenseCategory.fromName('nope'), ExpenseCategory.other);
    expect(ExpenseCategory.values.map((c) => c.name), [
      'food',
      'transport',
      'lodging',
      'shopping',
      'leisure',
      'other',
    ]);
  });
}
