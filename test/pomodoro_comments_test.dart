import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flowpilot/app/providers.dart';
import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/features/focus/pomodoro/pomodoro_screen.dart';
import 'package:flowpilot/features/focus/pomodoro/pomodoro_timer.dart';

void main() {
  testWidgets('starting without category or comment asks for confirmation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: Scaffold(body: PomodoroView())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iniciar'));
    await tester.pumpAndSettle();
    expect(find.text('Sesión sin detalles'), findsOneWidget);
    await tester.tap(find.text('Iniciar de todos modos'));
    await tester.pumpAndSettle();
    expect(find.text('Pausar'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('Pomodoro comments can be saved, reused, and tracked', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db
        .into(db.categories)
        .insert(CategoriesCompanion.insert(id: 'work', name: 'Trabajo'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: Scaffold(body: PomodoroView())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Historial'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Actividad'),
      160,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .first,
    );
    final categoryDropdown = find.byType(DropdownButtonFormField<String?>).last;
    await tester.tap(categoryDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trabajo').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Comentario de la sesión'),
      160,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    final commentField = find.byType(TextField).first;
    await tester.enterText(commentField, 'Repasar capítulo 3');
    await tester.pump();
    final save = find.widgetWithText(TextButton, 'Guardar para reutilizar');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    final savedSection = find.widgetWithText(
      ExpansionTile,
      'Comentarios guardados',
    );
    await tester.ensureVisible(savedSection);
    await tester.tap(find.text('Comentarios guardados'));
    await tester.pumpAndSettle();

    final savedComment = find.descendant(
      of: savedSection,
      matching: find.text('Repasar capítulo 3'),
    );
    expect(savedComment, findsOneWidget);
    await tester.ensureVisible(savedComment);
    await tester.tap(savedComment);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(commentField).controller?.text,
      'Repasar capítulo 3',
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PomodoroView)),
    );
    expect(container.read(pomodoroControllerProvider).categoryId, 'work');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await db.close();
  });
}
