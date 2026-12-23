import 'dart:io';

import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/app.dart';
import 'package:kenta/src/services/kenta_services.dart';
import 'package:kenta/src/services/platform_services.dart';
import 'package:split_engine/split_engine.dart';

/// Storage that lives in memory: real SQLite, nothing on disk.
KentaStorage memoryStorage() => KentaStorage(
  executor: openKentaMemoryDatabase(),
  documentsDirectory: Directory.systemTemp.createTempSync('kenta_test_'),
);

/// A share sheet that only remembers what it was asked to share.
class FakeSharer implements Sharer {
  final texts = <String>[];
  final files =
      <({List<int> bytes, String name, String mimeType, String? text})>[];

  @override
  Future<void> shareText(String text, {Rect? origin}) async => texts.add(text);

  @override
  Future<void> shareFile(
    List<int> bytes, {
    required String name,
    required String mimeType,
    String? text,
    Rect? origin,
  }) async =>
      files.add((bytes: bytes, name: name, mimeType: mimeType, text: text));
}

class FakeBackupPicker implements BackupPicker {
  List<int>? next;

  @override
  Future<List<int>?> pickBackup() async => next;
}

class FakePhotos implements PhotoSource {
  ({List<int> bytes, String extension})? next;
  final asked = <PhotoOrigin>[];

  @override
  Future<({List<int> bytes, String extension})?> pick(
    PhotoOrigin origin,
  ) async {
    asked.add(origin);
    return next;
  }
}

/// Services for tests: a fake store, a fake share sheet, fake pickers.
class TestServices extends KentaServices {
  factory TestServices({
    FakeEntitlementService? store,
    FakeSharer? share,
    FakeBackupPicker? picker,
    FakePhotos? camera,
  }) => TestServices._(
    store ?? FakeEntitlementService(),
    share ?? FakeSharer(),
    picker ?? FakeBackupPicker(),
    camera ?? FakePhotos(),
  );

  TestServices._(this.store, this.share, this.picker, this.camera)
    : super(entitlement: store, sharer: share, backups: picker, photos: camera);

  final FakeEntitlementService store;
  final FakeSharer share;
  final FakeBackupPicker picker;
  final FakePhotos camera;
}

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

/// Taps the first visible widget with [text], scrolling it into view.
Future<void> tapText(WidgetTester tester, String text) async {
  // Icon-only controls (the "+" of the group bar) are found by their label.
  if (find.text(text).evaluate().isEmpty) {
    final byLabel = find.bySemanticsLabel(text);
    expect(byLabel, findsWidgets, reason: 'nothing to tap called "$text"');
    await tester.tap(byLabel.first);
    await settle(tester);
    return;
  }
  final finder = find.text(text).hitTestable();
  await tester.ensureVisible(find.text(text).first);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(finder.first);
  await settle(tester);
}

/// Types [text] into the [fieldIndex]-th text field on screen.
Future<void> typeInto(WidgetTester tester, int fieldIndex, String text) async {
  await tester.enterText(find.byType(EditableText).at(fieldIndex), text);
  await tester.pump(const Duration(milliseconds: 50));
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
  KentaServices? services,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetViewInsets);
  addTearDown(KentaToast.hide);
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
      // The size and text settings are the test's; everything else (notably
      // the keyboard, `tester.view.viewInsets`) comes from the real view.
      child: MediaQuery.fromView(
        view: tester.view,
        child: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: size,
              devicePixelRatio: 2,
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: KentaApp(
              storage: storage,
              services: services ?? TestServices(),
              showGallery: false,
              splashMinimum: Duration.zero,
            ),
          ),
        ),
      ),
    ),
  );
  await settle(tester);
}
