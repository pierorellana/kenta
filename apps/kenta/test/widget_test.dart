import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/main.dart';

void main() {
  testWidgets('la app vacía arranca y muestra el nombre', (tester) async {
    await tester.pumpWidget(const KentaApp(showGallery: false));
    expect(find.text('Kenta'), findsOneWidget);
    expect(find.byType(ComponentGalleryScreen), findsNothing);
  });

  testWidgets('en debug la galería de componentes está disponible', (
    tester,
  ) async {
    expect(kShowComponentGallery, isTrue);
    await tester.pumpWidget(const KentaApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ComponentGalleryScreen), findsOneWidget);
    expect(find.text('Componentes'), findsOneWidget);
  });
}
