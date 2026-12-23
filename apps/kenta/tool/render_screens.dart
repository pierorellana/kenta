// Draws the real screens with the real fonts (Roboto and Noto Serif) and saves them as PNGs, to
// compare with docs/diseno/capturas without a phone or a simulator.
//
//   KENTA_SHOTS=/some/folder fvm flutter test tool/render_screens.dart
//
// Not part of the test suite (no `_test` suffix): it only produces pictures.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:core_paywall/core_paywall.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_engine/split_engine.dart' show usd;

import '../test/harness.dart';

Future<void> loadFonts() async {
  const fonts = {
    'Roboto': ['Regular', 'Medium', 'Bold'],
    'NotoSerif': ['Regular', 'Medium', 'SemiBold', 'Bold'],
  };
  for (final entry in fonts.entries) {
    final loader = FontLoader('packages/core_ui/${entry.key}');
    for (final weight in entry.value) {
      final bytes = File(
        '../../packages/core_ui/assets/fonts/${entry.key}-$weight.ttf',
      ).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

Future<void> shot(WidgetTester tester, String name) async {
  final dir = Directory(
    Platform.environment['KENTA_SHOTS'] ?? '/tmp/kenta_shots',
  )..createSync(recursive: true);
  await settle(tester, rounds: 6);
  final boundary =
      shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  for (final variant in const [
    ('light', 1.0, false),
    ('dark', 1.0, false),
    ('light130', 1.3, true),
  ]) {
    final (theme, scale, _) = variant;
    testWidgets('screens $theme', (tester) async {
      await loadFonts();
      // The first launch.
      var storage = memoryStorage();
      await pumpKentaApp(
        tester,
        storage,
        themeMode: theme.startsWith('dark') ? 'dark' : 'light',
        textScale: scale,
      );
      await shot(tester, '$theme-1-bienvenida');
      await tapText(tester, 'Crear mi primer grupo');
      await typeInto(tester, 0, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir persona');
      await typeInto(tester, 1, 'Ana');
      await shot(tester, '$theme-6-nuevo-grupo');
      await tester.runAsync(storage.database.close);

      // A group with some history.
      storage = memoryStorage();
      await seedGroup(tester, storage);
      await pumpKentaApp(
        tester,
        storage,
        themeMode: theme.startsWith('dark') ? 'dark' : 'light',
        textScale: scale,
      );
      await shot(tester, '$theme-2-grupos');
      await tapText(tester, 'Viaje a Cuenca');
      await shot(tester, '$theme-3-gastos');
      await tapText(tester, 'Saldos');
      await tapText(tester, 'Ana te paga a ti');
      await shot(tester, '$theme-4-saldos');
      await tapText(tester, 'Gastos');
      await tapText(tester, 'Añadir gasto');
      await typeInto(tester, 0, '68');
      await typeInto(tester, 1, 'Cena en Olón');
      await shot(tester, '$theme-5-nuevo-gasto');
      await tapText(tester, 'Pagó');
      await shot(tester, '$theme-7-pagadores');
      await tester.runAsync(storage.database.close);
    });
  }

  testWidgets('paywall', (tester) async {
    await loadFonts();
    final storage = memoryStorage();
    await seedGroup(tester, storage);
    await tester.runAsync(
      () => storage.groups.createGroup(
        name: 'Cena de cumpleaños',
        icon: 'initial',
        baseCurrency: usd,
        myName: 'Tú',
        otherNames: ['Ana'],
      ),
    );
    await pumpKentaApp(tester, storage);
    await shot(tester, 'paywall-0-grupos-2-de-2');
    await tapText(tester, 'Nuevo grupo');
    await shot(tester, 'paywall-1');
    await tester.runAsync(storage.database.close);
  });

  testWidgets('share and people', (tester) async {
    await loadFonts();
    final storage = memoryStorage();
    final groupId = await seedGroup(tester, storage);
    await tester.runAsync(() async {
      final members = await storage.groups.members(groupId);
      await storage.groups.setPaymentInfo(
        members.first.id,
        'Banco Pichincha · cta. ahorros 2200123456',
      );
      await storage.groups.renameMember(members.first.id, 'Piero');
    });
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tester.tap(find.bySemanticsLabel('Más opciones').first);
    await settle(tester);
    await shot(tester, 'share-0-menu');
    await tapText(tester, 'Compartir resumen');
    await shot(tester, 'share-1-resumen');
    await tester.tap(find.bySemanticsLabel(RegExp('Viaje a Cuenca')).first);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Más opciones').first);
    await settle(tester);
    await tapText(tester, 'Personas y datos de pago');
    await shot(tester, 'share-2-personas');
    await tapText(tester, 'Piero');
    await shot(tester, 'share-3-editar');
    await tester.runAsync(storage.database.close);
  });

  testWidgets('settings', (tester) async {
    await loadFonts();
    final storage = memoryStorage();
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await shot(tester, 'settings-0-grupos');
    await tester.tap(find.bySemanticsLabel('Ajustes').first);
    await settle(tester);
    await shot(tester, 'settings-1');
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -2000),
    );
    await settle(tester);
    await shot(tester, 'settings-2-abajo');
    await tester.runAsync(storage.database.close);
  });

  testWidgets('multi-currency', (tester) async {
    await loadFonts();
    final storage = memoryStorage();
    await seedGroup(tester, storage);
    await pumpKentaApp(
      tester,
      storage,
      services: TestServices(store: FakeEntitlementService(pro: true)),
    );
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await tapText(tester, 'Moneda');
    await shot(tester, 'moneda-0-selector');
    await tapText(tester, 'Euro');
    await typeInto(tester, 0, '100');
    await typeInto(tester, 1, 'Hotel en Quito');
    await typeInto(tester, 2, '1.085');
    await shot(tester, 'moneda-1-formulario');
    await tester.runAsync(storage.database.close);
  });
}
