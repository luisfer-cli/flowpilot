import 'package:drift/drift.dart';

import '../local/database.dart';

class CategoryTimeGoalRepository {
  CategoryTimeGoalRepository(this._db);

  final FlowPilotDatabase _db;

  Stream<List<CategoryTimeGoal>> watchAll() {
    return (_db.select(_db.categoryTimeGoals)
          ..where((goal) => goal.active.equals(true))
          ..orderBy([(goal) => OrderingTerm(expression: goal.createdAt)]))
        .watch();
  }

  Future<void> upsert({
    required String categoryId,
    required int dailyTargetMinutes,
  }) async {
    final existing = await (_db.select(
      _db.categoryTimeGoals,
    )..where((goal) => goal.categoryId.equals(categoryId))).getSingleOrNull();
    final values = CategoryTimeGoalsCompanion(
      categoryId: Value(categoryId),
      dailyTargetMinutes: Value(dailyTargetMinutes),
      active: const Value(true),
    );
    if (existing == null) {
      await _db
          .into(_db.categoryTimeGoals)
          .insert(
            values.copyWith(
              id: Value(DateTime.now().microsecondsSinceEpoch.toString()),
            ),
          );
    } else {
      await (_db.update(
        _db.categoryTimeGoals,
      )..where((goal) => goal.id.equals(existing.id))).write(values);
    }
  }

  Future<void> delete(String id) async {
    await (_db.delete(
      _db.categoryTimeGoals,
    )..where((goal) => goal.id.equals(id))).go();
  }

  Future<int> minutesToday(String categoryId, {DateTime? now}) async {
    final date = now ?? DateTime.now();
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(duration_minutes), 0) AS total '
          'FROM time_entries '
          'WHERE category_id = ? AND start >= ? AND start < ? AND end IS NOT NULL',
          variables: [Variable(categoryId), Variable(start), Variable(end)],
          readsFrom: {_db.timeEntries},
        )
        .getSingle();
    return row.read<int>('total');
  }
}
