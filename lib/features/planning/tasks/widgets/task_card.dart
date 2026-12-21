import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import '../../../../app/providers.dart';
import '../../../../app/router.dart';
import '../../../../core/constants.dart';
import '../../../../core/utils/time_utils.dart';
import '../../../../data/local/database.dart';
import '../../../../shared/widgets.dart';
import '../../recurrence/recurrence_engine.dart';
import '../../../focus/pomodoro/pomodoro_timer.dart';

class TaskCard extends ConsumerWidget {
  const TaskCard({super.key, required this.task, this.dense = false});

  final Task task;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final done = task.status == kStatusCompleted;
    final category = task.categoryId == null
        ? null
        : ref
              .watch(globalCategoriesProvider)
              .valueOrNull
              ?.where((item) => item.id == task.categoryId)
              .firstOrNull;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => goToTaskEdit(context, id: task.id),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            dense ? 10 : AppSpace.md,
            dense ? 10 : AppSpace.md,
            dense ? 10 : AppSpace.sm,
            dense ? 10 : AppSpace.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CompleteBox(task: task, done: done),
              const SizedBox(width: AppSpace.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration: done ? TextDecoration.lineThrough : null,
                        color: done ? theme.colorScheme.onSurfaceVariant : null,
                      ),
                    ),
                    if (task.description != null &&
                        task.description!.isNotEmpty &&
                        !dense) ...[
                      const SizedBox(height: 2),
                      Text(
                        task.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpace.xs),
                    Wrap(
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (category != null)
                          _LabelChip(
                            text: category.name,
                            color: Color(category.color),
                          ),
                        if (task.priority > 0)
                          _LabelChip(
                            text: kPriorityLabels[task.priority] ?? 'Prioridad',
                            color: kPriorityColors[task.priority]!,
                            icon: Icons.flag_outlined,
                          ),
                        if (task.dueDate != null) _DueChip(task: task),
                        if (task.estimatedMinutes != null)
                          TimeBadge(
                            minutes: task.estimatedMinutes!,
                            icon: Icons.schedule,
                          ),
                        if (task.actualMinutes > 0)
                          TimeBadge(
                            minutes: task.actualMinutes,
                            icon: Icons.timelapse,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Row(
                      children: [
                        if (!done)
                          Expanded(
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                              ),
                              onPressed: () async {
                                final mode = await ref
                                    .read(preferredFocusModeProvider.notifier)
                                    .resolve();
                                final controller = ref.read(
                                  pomodoroControllerProvider.notifier,
                                );
                                controller.setMode(mode);
                                controller.setTask(task.id);
                                controller.setCategory(task.categoryId);
                                controller.start();
                                if (context.mounted) context.go('/pomodoro');
                              },
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                'Iniciar foco',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        if (done) const Spacer(),
                        PopupMenuButton<String>(
                          tooltip: 'Más acciones',
                          icon: const Icon(Icons.more_horiz),
                          onSelected: (action) =>
                              _runAction(context, ref, action),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'duplicate',
                              child: ListTile(
                                leading: Icon(Icons.copy_outlined),
                                title: Text('Duplicar'),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'tomorrow',
                              child: ListTile(
                                leading: Icon(Icons.event_repeat_outlined),
                                title: Text('Posponer a mañana'),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'archive',
                              child: ListTile(
                                leading: Icon(Icons.archive_outlined),
                                title: Text('Archivar'),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _runAction(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    final repository = ref.read(taskRepositoryProvider);
    switch (action) {
      case 'duplicate':
        final id = await repository.duplicate(task.id);
        if (context.mounted) goToTaskEdit(context, id: id);
      case 'tomorrow':
        final now = DateTime.now();
        final currentDue = task.dueDate;
        final tomorrow = DateTime(
          now.year,
          now.month,
          now.day + 1,
          currentDue?.hour ?? 9,
          currentDue?.minute ?? 0,
        );
        await repository.update(
          task.id,
          TasksCompanion(dueDate: Value(tomorrow)),
        );
      case 'archive':
        await repository.update(
          task.id,
          const TasksCompanion(isArchived: Value(true)),
        );
    }
  }
}

class _CompleteBox extends ConsumerWidget {
  const _CompleteBox({required this.task, required this.done});

  final Task task;
  final bool done;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Checkbox(
      value: done,
      onChanged: (_) async {
        await ref.read(taskRepositoryProvider).complete(task.id, done: !done);
        if (task.recurrenceId != null && !done) {
          await ref.read(recurrenceServiceProvider).onTaskCompleted(task);
        }
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    );
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip({
    required this.text,
    required this.color,
    this.icon = Icons.folder_outlined,
  });

  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DueChip extends StatelessWidget {
  const _DueChip({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final due = task.dueDate!;
    final now = DateTime.now();
    final overdue = due.isBefore(now) && task.status != kStatusCompleted;
    final scheme = Theme.of(context).colorScheme;
    final color = overdue ? scheme.error : scheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: overdue ? scheme.errorContainer : scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            overdue ? Icons.error_outline : Icons.event,
            size: 12,
            color: overdue ? scheme.onErrorContainer : color,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              overdue ? 'Vencida · ${formatDate(due)}' : formatDate(due),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: overdue ? scheme.onErrorContainer : scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared task providers used across features.
final taskByIdProvider = StreamProvider.family<Task?, String>(
  (ref, id) => ref.watch(taskRepositoryProvider).watchById(id),
);

final projectByIdProvider = StreamProvider.family<Project?, String>(
  (ref, id) => ref.watch(projectRepositoryProvider).getByIdStream(id),
);

final projectNameForTaskProvider = FutureProvider.family<String?, String>((
  ref,
  projectId,
) async {
  final project = await ref.watch(projectRepositoryProvider).getById(projectId);
  return project?.name;
});
