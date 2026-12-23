import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flowpilot/app/providers.dart';
import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/data/repositories/goal_repository.dart';
import 'package:flowpilot/data/repositories/time_entry_repository.dart';
import 'package:flowpilot/features/goals/goals_screen.dart';

void main() {
  test('weekly category goal counts time from current week only', () async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime.now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final entries = TimeEntryRepository(db);
    final goals = GoalRepository(db);
    await db
        .into(db.categories)
        .insert(CategoriesCompanion.insert(id: 'study', name: 'Estudio'));
    await entries.addManual(
      start: monday.add(const Duration(hours: 9)),
      end: monday.add(const Duration(hours: 10, minutes: 30)),
      categoryId: 'study',
    );
    await entries.addManual(
      start: monday.subtract(const Duration(hours: 15)),
      end: monday.subtract(const Duration(hours: 14)),
      categoryId: 'study',
    );
    await goals.insertGoal(
      GoalsCompanion.insert(
        id: 'weekly-study',
        title: 'Estudio semanal',
        categoryId: const Value('study'),
        targetMinutes: const Value(180),
        period: const Value('weekly'),
      ),
    );

    final goal = await goals.getById('weekly-study');
    expect(goal, isNotNull);
    expect(await goals.investedMinutes(goal!), 90);
    expect(await goals.progressOf(goal), 0.5);
  });

  testWidgets('goal editor presents category, hours and period controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db
        .into(db.categories)
        .insert(CategoriesCompanion.insert(id: 'study', name: 'Estudio'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: Scaffold(body: GoalsView())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();

    expect(find.text('Categoría'), findsOneWidget);
    expect(find.text('Objetivo de horas'), findsOneWidget);
    expect(find.text('Frecuencia'), findsOneWidget);
    expect(find.text('Semanal'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
