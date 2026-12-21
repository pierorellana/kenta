import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/main.dart';

void main() {
  testWidgets('la app vacía arranca y muestra el nombre', (tester) async {
    await tester.pumpWidget(const KentaApp());
    expect(find.text('Kenta'), findsOneWidget);
  });
}
