import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_engine/split_engine.dart' show usd;

import 'harness.dart';

void main() {
  Future<String> archivedGroup(
    WidgetTester tester,
    KentaStorage storage,
  ) async {
    final id = await seedGroup(tester, storage);
    await tester.runAsync(() => storage.groups.archive(id));
    return id;
  }

  testWidgets('an archived group can be read but not changed', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await archivedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');

    expect(find.text('Archivado'), findsOneWidget);
    expect(find.textContaining('solo lectura'), findsOneWidget);
    expect(find.bySemanticsLabel('Añadir gasto'), findsNothing);
    expect(find.text('Reabrir grupo'), findsOneWidget);

    // The expense is there, and tapping it does not open the editor.
    expect(find.text('Cena en Olón'), findsOneWidget);
    await tester.tap(find.text('Cena en Olón'));
    await settle(tester);
    expect(find.text('Editar gasto'), findsNothing);

    // Balances: payments are listed but cannot be marked.
    await tapText(tester, 'Saldos');
    expect(find.text('Ana te paga a ti'), findsOneWidget);
    expect(find.text('Toca un pago para marcarlo como hecho.'), findsNothing);
    await tester.tap(find.byType(CheckRing).first);
    await settle(tester);
    expect(find.text('PAGOS HECHOS'), findsNothing);
    // It can still be shared.
    expect(find.text('Compartir resumen'), findsOneWidget);
  });

  testWidgets('reopening with a free slot makes it editable again', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await archivedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Reabrir grupo');
    expect(find.bySemanticsLabel('Añadir gasto'), findsOneWidget);
    expect(find.text('Archivado'), findsNothing);
    expect(find.textContaining('solo lectura'), findsNothing);
  });

  testWidgets('reopening does not depend on how many groups are active', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await archivedGroup(tester, storage);
    await tester.runAsync(() async {
      for (final name in ['Activo 1', 'Activo 2']) {
        await storage.groups.createGroup(
          name: name,
          icon: 'initial',
          baseCurrency: usd,
          myName: 'Tú',
        );
      }
    });
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Reabrir grupo');
    expect(find.text('Kenta Pro'), findsNothing);
    expect(find.text('Grupo reabierto'), findsOneWidget);
  });
}
