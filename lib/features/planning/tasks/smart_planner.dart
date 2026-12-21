import '../../../data/local/database.dart';
import '../../../data/repositories/time_block_repository.dart';
import '../../../core/utils/id.dart';
import '../../../core/utils/time_utils.dart';

import 'package:drift/drift.dart' show Value;

class PlannedTask {
  const PlannedTask(this.task, this.reason);
  final Task task;
  final String reason;
}

/// Small, deterministic planner that works offline. It makes its reasoning
/// visible so users can trust and override the recommendation.
class SmartPlanner {
  List<PlannedTask> rank(
    List<Task> tasks, {
    DateTime? now,
    int availableMinutes = 480,
  }) {
    final current = now ?? DateTime.now();
    final open = tasks.where((t) => !t.isArchived && t.status != 'Completada');
    final ranked = open.map((task) {
      var score = task.priority * 40;
      final due = task.dueDate;
      if (due != null) {
        final days = due.difference(current).inHours / 24;
        if (days < 0) {
          score += 100;
        } else if (days < 1) {
          score += 70;
        } else if (days < 3) {
          score += 35;
        }
      }
      if (task.estimatedMinutes != null &&
          task.estimatedMinutes! <= availableMinutes) {
        score += 10;
      }
      final reason = due != null && due.isBefore(current)
          ? 'Vencida'
          : task.priority > 0
          ? 'Prioridad alta'
          : 'Encaja en tu tiempo disponible';
      return (score: score, result: PlannedTask(task, reason));
    }).toList()..sort((a, b) => b.score.compareTo(a.score));
    return ranked.map((item) => item.result).toList();
  }

  /// Turns the top recommendations into real calendar blocks. Blocks are
  /// placed sequentially in the next available work window, rolling to the
  /// following day after 20:00.
  Future<int> scheduleTopTasks(
    List<Task> tasks,
    TimeBlockRepository repository, {
    DateTime? now,
  }) async {
    final ranked = rank(tasks, now: now).take(3).toList();
    var cursor = now ?? DateTime.now();
    cursor = DateTime(
      cursor.year,
      cursor.month,
      cursor.day,
      ((cursor.hour * 60 + cursor.minute + 14) ~/ 15) * 15 ~/ 60,
      ((cursor.hour * 60 + cursor.minute + 14) ~/ 15) * 15 % 60,
    );
    var created = 0;
    for (final item in ranked) {
      if (cursor.hour >= 20) {
        cursor = DateTime(cursor.year, cursor.month, cursor.day + 1, 9);
      }
      final duration = (item.task.estimatedMinutes ?? 25).clamp(15, 180);
      await repository.insert(
        TimeBlocksCompanion.insert(
          id: generateId(),
          dayKey: dayKey(cursor),
          startMinutes: cursor.hour * 60 + cursor.minute,
          endMinutes: cursor.hour * 60 + cursor.minute + duration,
          taskId: Value(item.task.id),
          title: Value(item.task.title),
          type: const Value('smart-plan'),
        ),
      );
      cursor = cursor.add(Duration(minutes: duration + 10));
      created++;
    }
    return created;
  }
}
