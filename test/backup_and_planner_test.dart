import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/data/repositories/time_block_repository.dart';
import 'package:flowpilot/features/planning/tasks/smart_planner.dart';

void main() {
  late FlowPilotDatabase db;

  setUp(() {
    db = FlowPilotDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  test(
    'complete backup restores tasks, settings and calendar blocks',
    () async {
      await db
          .into(db.tasks)
          .insert(TasksCompanion.insert(id: 'backup-task', title: 'Conservar'));
      await db.setSetting('accent', 'blue');
      await db
          .into(db.timeBlocks)
          .insert(
            TimeBlocksCompanion.insert(
              id: 'backup-block',
              dayKey: 20261220,
              startMinutes: 540,
              endMinutes: 570,
              title: const Value('Bloque'),
            ),
          );

      final backup = await db.exportCompleteBackup();
      await db.delete(db.tasks).go();
      await db.delete(db.settingsTable).go();
      await db.delete(db.timeBlocks).go();
      await db.restoreCompleteBackup(backup);

      expect(await (db.select(db.tasks).get()), hasLength(1));
      expect(await db.getSetting('accent'), 'blue');
      expect(await (db.select(db.timeBlocks).get()), hasLength(1));
    },
  );

  test('smart planner creates calendar blocks for ranked tasks', () async {
    await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            id: 'planned-task',
            title: 'Importante',
            priority: const Value(2),
            estimatedMinutes: const Value(30),
          ),
        );
    final count = await SmartPlanner().scheduleTopTasks(
      await db.select(db.tasks).get(),
      TimeBlockRepository(db),
      now: DateTime(2026, 12, 20, 9),
    );

    expect(count, 1);
    final block = (await db.select(db.timeBlocks).get()).single;
    expect(block.taskId, 'planned-task');
    expect(block.endMinutes - block.startMinutes, 30);
  });
}
