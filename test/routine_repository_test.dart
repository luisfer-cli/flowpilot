import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/data/repositories/habit_repository.dart';

void main() {
  test('routine completion is saved independently for each day', () async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = RoutineRepository(db);
    await repository.insert(
      RoutinesCompanion.insert(id: 'calisthenics', name: 'Calistenia'),
    );
    final routine = await db.select(db.routines).getSingle();
    final monday = DateTime(2026, 7, 13);
    final tuesday = DateTime(2026, 7, 14);

    expect(await repository.isCompletedOn(routine.id, monday), isFalse);
    await repository.toggleCompletion(routine.id, monday);

    expect(await repository.isCompletedOn(routine.id, monday), isTrue);
    expect(await repository.isCompletedOn(routine.id, tuesday), isFalse);
    expect(await db.select(db.routineCompletions).get(), hasLength(1));
  });

  test('routine completion stream updates when toggled', () async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = RoutineRepository(db);
    await repository.insert(
      RoutinesCompanion.insert(id: 'mobility', name: 'Movilidad'),
    );

    final day = DateTime(2026, 7, 13);
    final changes = repository.watchCompletion('mobility', day);
    expect(await changes.first, isFalse);
    await repository.toggleCompletion('mobility', day);
    expect(await changes.first, isTrue);
  });

  test('routine streak counts consecutive completions through today', () async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = RoutineRepository(db);
    await repository.insert(
      RoutinesCompanion.insert(id: 'reading', name: 'Lectura'),
    );

    final today = DateTime.now();
    await repository.toggleCompletion('reading', today);
    await repository.toggleCompletion(
      'reading',
      today.subtract(const Duration(days: 1)),
    );

    expect(await repository.streak('reading'), 2);
  });
}
