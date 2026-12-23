import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/data/repositories/reports_repository.dart';
import 'package:flowpilot/data/repositories/habit_repository.dart';

void main() {
  test('routine completion is included in the report', () async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final routineRepo = RoutineRepository(db);
    final today = DateTime.now();
    final routineId = 'routine-1';

    await routineRepo.insert(
      RoutinesCompanion.insert(
        id: routineId,
        name: 'Rutina diaria',
        timeOfDayMinutes: const Value(8 * 60),
        endTimeMinutes: const Value(9 * 60),
        daysOfWeekJson: Value('[${today.weekday}]'),
      ),
    );
    await routineRepo.toggleCompletion(routineId, today);

    final report = await ReportsRepository(db).load(
      ReportFilter(
        start: DateTime(today.year, today.month, today.day),
        end: DateTime(today.year, today.month, today.day, 23, 59, 59),
      ),
    );

    expect(report.plannedRoutineCount, 1);
    expect(report.completedRoutineCount, 1);
    expect(report.completedRoutineMinutes, 60);
  });

  test('report tracks daily minutes and completed tasks', () async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final taskId = 'daily-task';

    await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            id: taskId,
            title: 'Tarea terminada',
            status: const Value('Completada'),
            completedAt: Value(day.add(const Duration(hours: 10))),
          ),
        );
    await db
        .into(db.timeEntries)
        .insert(
          TimeEntriesCompanion.insert(
            id: 'daily-entry',
            start: day.add(const Duration(hours: 9)),
            end: Value(day.add(const Duration(hours: 10))),
            durationMinutes: const Value(60),
            taskId: Value(taskId),
          ),
        );

    final report = await ReportsRepository(db).load(
      ReportFilter(
        start: day,
        end: day
            .add(const Duration(days: 1))
            .subtract(const Duration(seconds: 1)),
      ),
    );

    expect(report.dailyMinutes[day], 60);
    expect(report.dailyTaskCompletions[day], 1);
  });

  test(
    'historical report finds the strongest focus window after enough data',
    () async {
      final db = FlowPilotDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final now = DateTime.now();
      for (var day = 0; day < 5; day++) {
        final date = DateTime(now.year, now.month, now.day - 14 + day);
        for (final session in [
          (hour: 9, minutes: 60),
          (hour: 19, minutes: 30),
        ]) {
          await db
              .into(db.timeEntries)
              .insert(
                TimeEntriesCompanion.insert(
                  id: '$day-${session.hour}',
                  start: date.add(Duration(hours: session.hour)),
                  end: Value(
                    date.add(
                      Duration(hours: session.hour, minutes: session.minutes),
                    ),
                  ),
                  durationMinutes: Value(session.minutes),
                ),
              );
        }
      }

      final report = await ReportsRepository(db).load(
        ReportFilter(start: now.subtract(const Duration(days: 1)), end: now),
      );

      expect(report.focusInsights?.bestTimeOfDay, 'Mañana');
      expect(report.focusInsights?.sampleCount, 10);
      expect(report.focusInsights?.activeDays, 5);
    },
  );
}
