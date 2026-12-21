import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowpilot/app/theme.dart';
import 'package:flowpilot/data/repositories/reports_repository.dart';
import 'package:flowpilot/features/insights/stats/reports_charts.dart';

void main() {
  testWidgets('yearly consistency map fills the report card width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(820, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final snapshot = ReportsSnapshot(
      totalMinutes: 0,
      focusMinutes: 0,
      pomodoroMinutes: 0,
      pomodoroSessions: 0,
      completedTasks: 0,
      pendingTasks: 0,
      categoryMinutes: {},
      categoryTaskCompletions: {},
      plannedRoutineCount: 0,
      completedRoutineCount: 0,
      plannedRoutineMinutes: 0,
      completedRoutineMinutes: 0,
      plannedScheduleMinutes: 0,
      dailyMinutes: {DateTime(2026, 12, 20): 45},
      dailyTaskCompletions: {DateTime(2026, 12, 20): 2},
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: ReportsDashboard(snapshot: snapshot, year: 2026),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final heatmap = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label == 'Mapa de consistencia de 1 días',
    );
    expect(heatmap, findsOneWidget);
    expect(tester.getSize(heatmap).width, greaterThan(740));
    expect(tester.takeException(), isNull);
  });
}
