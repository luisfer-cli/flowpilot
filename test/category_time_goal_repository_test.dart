import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/data/repositories/category_time_goal_repository.dart';
import 'package:flowpilot/data/repositories/time_entry_repository.dart';

void main() {
  test('category time goal sums today registered time', () async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final goals = CategoryTimeGoalRepository(db);
    final entries = TimeEntryRepository(db);
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day, 8);

    await db
        .into(db.categories)
        .insert(CategoriesCompanion.insert(id: 'chess', name: 'Ajedrez'));
    await goals.upsert(categoryId: 'chess', dailyTargetMinutes: 180);
    await entries.addManual(
      start: start,
      end: start.add(const Duration(minutes: 90)),
      categoryId: 'chess',
    );

    expect(await goals.minutesToday('chess', now: now), 90);
    expect((await goals.watchAll().first).single.dailyTargetMinutes, 180);
  });

  test('updating a category goal does not create a duplicate', () async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final goals = CategoryTimeGoalRepository(db);

    await goals.upsert(categoryId: 'chess', dailyTargetMinutes: 60);
    await goals.upsert(categoryId: 'chess', dailyTargetMinutes: 180);

    final saved = await goals.watchAll().first;
    expect(saved, hasLength(1));
    expect(saved.single.dailyTargetMinutes, 180);
  });
}
