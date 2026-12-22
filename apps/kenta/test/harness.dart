import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/app.dart';
import 'package:split_engine/split_engine.dart';

/// Storage that lives in memory: real SQLite, nothing on disk.
KentaStorage memoryStorage() => KentaStorage(
  executor: openKentaMemoryDatabase(),
  documentsDirectory: Directory.systemTemp.createTempSync('kenta_test_'),
);

/// Wraps the app so a test can take a picture of it (see tool/render_screens).
final shotKey = GlobalKey();

/// Lets database work (real async) and animations finish.
Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// A group "Viaje a Cuenca" with Tú, Ana, Luis and Carla (USD), and one
/// expense of $68.00 paid by "Tú", split equally. Returns the group id.
Future<String> seedGroup(WidgetTester tester, KentaStorage storage) async {
  return (await tester.runAsync(() async {
    final id = await storage.groups.createGroup(
      name: 'Viaje a Cuenca',
      icon: 'initial',
      baseCurrency: usd,
      myName: 'Tú',
      otherNames: ['Ana', 'Luis', 'Carla'],
    );
    final members = await storage.groups.members(id);
    final breakdown = (calculateExpense(
      amountMinor: 6800,
      currency: usd,
      baseCurrency: usd,
      payers: [PayerEntry(members.first.id, 6800)],
      splitType: SplitType.equal,
      entries: [for (final m in members) SplitEntry(m.id)],
    ) as Valid<ExpenseBreakdown>).value;
    await storage.expenses.save(
      ExpenseDraft(
        groupId: id,
        description: 'Cena en Olón',
        currency: usd,
        date: DateTime.now(),
        breakdown: breakdown,
      ),
    );
    return id;
  }))!;
}

/// Starts the real app on [storage], in Spanish unless told otherwise.
Future<void> pumpKentaApp(
  WidgetTester tester,
  KentaStorage storage, {
  Locale locale = const Locale('es'),
  double textScale = 1,
  bool reduceMotion = false,
  Size size = const Size(390, 844),
  String themeMode = 'light',
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.runAsync(() async {
    await storage.settings.set('language', locale.languageCode);
    await storage.settings.set('theme_mode', themeMode);
  });
  // A fresh app every time, even if a previous one is still mounted.
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    RepaintBoundary(
      key: shotKey,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          devicePixelRatio: 2,
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: KentaApp(storage: storage, showGallery: false),
      ),
    ),
  );
  await settle(tester);
}
