import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// Pretends the keyboard slides up.
Future<void> showKeyboard(WidgetTester tester, [double height = 300]) async {
  tester.view.viewInsets = FakeViewPadding(bottom: height * 2);
  addTearDown(tester.view.resetViewInsets);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> hideKeyboard(WidgetTester tester) async {
  tester.view.resetViewInsets();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('Nuevo grupo: people', () {
    testWidgets('"+" does not pile up empty rows', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Crear mi primer grupo');
      await tapText(tester, 'Añadir persona');
      await tapText(tester, 'Añadir persona');
      await tapText(tester, 'Añadir persona');
      // "Tú" + the name of the group + one empty person field.
      expect(find.byType(EditableText), findsNWidgets(2));
    });

    testWidgets('"done" on an empty row removes it instead of adding more', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Crear mi primer grupo');
      await tapText(tester, 'Añadir persona');
      expect(find.byType(EditableText), findsNWidgets(2));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(find.byType(EditableText), findsNWidgets(1));
      // And again: nothing appears.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(find.byType(EditableText), findsNWidgets(1));
    });

    testWidgets('"done" after a name offers the next row, once', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Crear mi primer grupo');
      await tapText(tester, 'Añadir persona');
      await typeInto(tester, 1, 'Ana');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(find.byType(EditableText), findsNWidgets(3));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(find.byType(EditableText), findsNWidgets(2));
    });

    testWidgets('blank and spaces-only rows never become people', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Crear mi primer grupo');
      await typeInto(tester, 0, 'Viaje');
      await tapText(tester, 'Añadir persona');
      await typeInto(tester, 1, '   ');
      await tapText(tester, 'Crear grupo');
      final id = (await tester.runAsync(storage.groups.listSummaries))!
          .single
          .group
          .id;
      final members = (await tester.runAsync(
        () => storage.groups.members(id),
      ))!;
      expect(members.map((m) => m.name), ['Tú']);
    });
  });

  group('keyboard', () {
    testWidgets('a field low on the screen stays visible above the keyboard', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage, size: const Size(360, 640));
      await tapText(tester, 'Crear mi primer grupo');
      await typeInto(tester, 0, 'Viaje');
      for (var i = 0; i < 4; i++) {
        await tapText(tester, 'Añadir persona');
        await typeInto(tester, i + 1, 'Persona ${i + 1}');
      }
      // Focus the last field and raise the keyboard.
      await tester.tap(find.byType(EditableText).last);
      await tester.pump();
      await showKeyboard(tester);
      final field = tester.getRect(find.byType(EditableText).last);
      final keyboardTop = 640.0 - 300;
      expect(field.bottom, lessThanOrEqualTo(keyboardTop));
      // The "Crear grupo" bar sits right above the keyboard, and the field is
      // above that bar, not behind it.
      final bar = tester.getRect(find.text('Crear grupo'));
      expect(bar.bottom, lessThanOrEqualTo(keyboardTop));
      expect(field.bottom, lessThanOrEqualTo(bar.top));
    });

    testWidgets('tapping outside the field puts the keyboard away', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Crear mi primer grupo');
      await tester.tap(find.byType(EditableText).first);
      await tester.pump();
      expect(
        tester
            .state<EditableTextState>(find.byType(EditableText).first)
            .widget
            .focusNode
            .hasFocus,
        isTrue,
      );
      await tester.tapAt(const Offset(200, 400));
      await tester.pump();
      expect(
        tester
            .state<EditableTextState>(find.byType(EditableText).first)
            .widget
            .focusNode
            .hasFocus,
        isFalse,
      );
    });

    testWidgets('the amount pad (no "done" key) can be dismissed by tapping', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage, size: const Size(360, 640));
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir gasto');
      await showKeyboard(tester);
      final amount = find.byType(EditableText).first;
      expect(
        tester.state<EditableTextState>(amount).widget.focusNode.hasFocus,
        isTrue,
      );
      await tester.tapAt(const Offset(180, 330));
      await tester.pump();
      expect(
        tester.state<EditableTextState>(amount).widget.focusNode.hasFocus,
        isFalse,
      );
    });

    testWidgets(
      'the concept and note fields are reachable with the keyboard up',
      (tester) async {
        final storage = memoryStorage();
        addTearDown(() => tester.runAsync(storage.database.close));
        await seedGroup(tester, storage);
        await pumpKentaApp(tester, storage, size: const Size(360, 640));
        await tapText(tester, 'Viaje a Cuenca');
        await tapText(tester, 'Añadir gasto');
        await showKeyboard(tester);
        final fields = find.byType(EditableText);
        final last = fields.last; // the note
        await tester.ensureVisible(last);
        await tester.pump(const Duration(milliseconds: 300));
        final rect = tester.getRect(last);
        expect(rect.bottom, lessThanOrEqualTo(640.0 - 300));
        expect(rect.top, greaterThanOrEqualTo(0));
      },
    );
  });
}
