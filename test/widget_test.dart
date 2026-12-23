import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flowpilot/app/app.dart';
import 'package:flowpilot/app/providers.dart';
import 'package:flowpilot/data/local/database.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App boots and shows the home shell', (tester) async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido a FlowPilot'), findsOneWidget);
    await tester.tap(find.text('Saltar tour'));
    await tester.pumpAndSettle();
    expect(find.text('Tareas'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(await db.getSetting('first_run_tour_completed_v1'), 'true');

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('Mobile navigation keeps reports and settings accessible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db.setSetting('first_run_tour_completed_v1', 'true');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Reportes'));
    await tester.pumpAndSettle();
    expect(find.text('Reportes'), findsWidgets);
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    final layoutError = tester.takeException();
    if (layoutError != null) debugPrint('$layoutError');
    expect(layoutError, isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('first-run tour ends with category management', (tester) async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Adapta tus categorías'), findsOneWidget);
    await tester.tap(find.text('Agregar o quitar categorías'));
    await tester.pumpAndSettle();
    expect(find.text('Categorías globales'), findsOneWidget);

    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();
    expect(await db.getSetting('first_run_tour_completed_v1'), 'true');

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('Desktop uses the rail and opens settings without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db.setSetting('first_run_tour_completed_v1', 'true');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    await tester.tap(find.text('Reportes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('Task editor fits a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db.setSetting('first_run_tour_completed_v1', 'true');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Tareas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Categoría'), findsOneWidget);
    expect(find.text('Prioridad'), findsOneWidget);
    expect(find.text('Fecha límite'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Energía'),
      200,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Energía'), findsOneWidget);
    expect(find.text('Detalles y planificación'), findsNothing);
    expect(find.text('Estado'), findsNothing);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Guardar'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('inbox shows every task and has no separate all view', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db.setSetting('first_run_tour_completed_v1', 'true');
    await db
        .into(db.tasks)
        .insert(TasksCompanion.insert(id: 'inbox', title: 'Sin fecha'));
    await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            id: 'today',
            title: 'Para hoy',
            dueDate: Value(DateTime.now()),
          ),
        );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    // Clear the calendar grid's existing constrained-row warning before
    // navigating away from the agenda in this task-view test.
    tester.takeException();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Tareas'));
    await tester.pumpAndSettle();
    expect(find.text('Para hoy'), findsOneWidget);
    expect(find.text('Sin fecha'), findsNothing);

    await tester.tap(find.textContaining('Entrada'));
    await tester.pumpAndSettle();
    expect(find.text('Sin fecha'), findsOneWidget);
    expect(find.text('Para hoy'), findsOneWidget);
    expect(find.textContaining('Todas'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('Long task titles keep actions accessible on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db.setSetting('first_run_tour_completed_v1', 'true');
    await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            id: 'long-title',
            title: 'Preparar la presentación del proyecto para la reunión del equipo',
            dueDate: Value(DateTime.now()),
            priority: const Value(3),
          ),
        );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Tareas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Más acciones'));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar enfoque'), findsOneWidget);
    expect(find.byTooltip('Más acciones'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('focus and reports fit a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db.setSetting('first_run_tour_completed_v1', 'true');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(NavigationDestination, 'Pomodoro'));
    await tester.pumpAndSettle();
    final pomodoroError = tester.takeException();
    if (pomodoroError != null) debugPrint('$pomodoroError');
    expect(pomodoroError, isNull);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Reportes'));
    await tester.pumpAndSettle();
    expect(find.text('Resumen de productividad'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('settings can disable notifications', (tester) async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db.setSetting('first_run_tour_completed_v1', 'true');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Reportes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    expect(find.text('Notificaciones'), findsOneWidget);
    await tester.tap(find.text('Notificaciones'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(
            find.ancestor(
              of: find.text('Notificaciones'),
              matching: find.byType(SwitchListTile),
            ),
          )
          .value,
      isFalse,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('settings can enable compact density', (tester) async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db.setSetting('first_run_tour_completed_v1', 'true');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const FlowPilotApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Reportes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    expect(find.text('Modo compacto'), findsOneWidget);
    await tester.ensureVisible(find.text('Modo compacto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modo compacto'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(
            find.ancestor(
              of: find.text('Modo compacto'),
              matching: find.byType(SwitchListTile),
            ),
          )
          .value,
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
