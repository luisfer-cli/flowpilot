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

  testWidgets('Mobile navigation keeps secondary modules accessible', (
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
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    expect(find.text('Reportes'), findsWidgets);
    await tester.tap(find.text('Configuración').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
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
    await tester.tap(find.text('Configuración').first);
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
    await tester.tap(find.text('Tareas').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva tarea').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
