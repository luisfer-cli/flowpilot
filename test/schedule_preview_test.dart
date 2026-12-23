import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flowpilot/app/providers.dart';
import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/features/planning/schedules/schedules_screen.dart';

void main() {
  testWidgets('schedule menu opens a classic weekly preview', (tester) async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await db
        .into(db.scheduleTemplates)
        .insert(
          ScheduleTemplatesCompanion.insert(
            id: 'uni',
            name: 'Universidad',
            active: const Value(true),
          ),
        );
    await db
        .into(db.scheduleTemplateBlocks)
        .insert(
          ScheduleTemplateBlocksCompanion.insert(
            id: 'math',
            templateId: 'uni',
            weekday: 1,
            startMinutes: 9 * 60,
            endMinutes: 10 * 60,
            title: 'Matemáticas',
          ),
        );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: Scaffold(body: SchedulesView())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver horario'));
    await tester.pumpAndSettle();

    expect(find.text('Universidad').last, findsOneWidget);
    expect(find.text('Lun'), findsOneWidget);
    expect(find.text('Matemáticas'), findsOneWidget);
    expect(find.text('09:00–10:00'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await db.close();
  });
}
