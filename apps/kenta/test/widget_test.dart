import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/app.dart';

import 'harness.dart';

void main() {
  testWidgets('first launch shows Welcome, not the gallery', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await pumpKentaApp(tester, storage);
    expect(find.text('Divide gastos sin complicarte'), findsOneWidget);
    expect(find.byType(ComponentGalleryScreen), findsNothing);
  });

  testWidgets('the component gallery opens when asked for', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    expect(kShowComponentGallery, isTrue);
    await tester.pumpWidget(
      KentaApp(storage: storage, services: TestServices(), showGallery: true),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ComponentGalleryScreen), findsOneWidget);
    expect(find.text('Reducir mov.'), findsOneWidget);
  });
}
