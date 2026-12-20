import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/constants.dart';
import '../../core/utils/time_utils.dart';
import '../../data/local/database.dart';
import '../../shared/widgets.dart';
import '../tasks/task_providers.dart';
import '../tasks/widgets/task_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tasksAsync = ref.watch(tasksForDayProvider(today));
    final allTasks = ref.watch(allTasksProvider).valueOrNull ?? const <Task>[];
    final openTasks = allTasks
        .where((task) => !task.isArchived && task.status != kStatusCompleted)
        .length;
    final todayTasks = tasksAsync.valueOrNull ?? const <Task>[];
    final completedToday = todayTasks
        .where((task) => task.status == kStatusCompleted)
        .length;
    final progress = todayTasks.isEmpty
        ? 0.0
        : completedToday / todayTasks.length;
    final greeting = switch (now.hour) {
      < 12 => 'Buenos días',
      < 19 => 'Buenas tardes',
      _ => 'Buenas noches',
    };

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(tasksForDayProvider(today));
          ref.invalidate(allTasksProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
          children: [
            _DashboardHeader(greeting: greeting, date: now),
            const SizedBox(height: 20),
            _TodayHero(
              completed: completedToday,
              total: todayTasks.length,
              progress: progress,
              openTasks: openTasks,
              onAgenda: () => context.go(AppRouter.agenda),
            ),
            const SizedBox(height: 16),
            _QuickActions(
              onTask: () => goToTaskEdit(context),
              onFocus: () => context.go(AppRouter.pomodoro),
              onAgenda: () => context.go(AppRouter.agenda),
            ),
            const SizedBox(height: 22),
            SectionHeader(
              'Tareas de hoy',
              icon: Icons.today_rounded,
              trailing: Text('${todayTasks.length}'),
            ),
            const SizedBox(height: 10),
            tasksAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) =>
                  Text('No se pudieron cargar las tareas: $error'),
              data: (tasks) {
                final visible = tasks
                    .where((task) => task.status != kStatusCompleted)
                    .take(4)
                    .toList();
                if (visible.isEmpty) {
                  return const EmptyState(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'Todo despejado',
                    subtitle: 'No tienes tareas pendientes para hoy.',
                  );
                }
                return Column(
                  children: [
                    for (final task in visible) ...[
                      TaskCard(task: task),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),
            if (todayTasks
                    .where((task) => task.status != kStatusCompleted)
                    .length >
                4)
              Align(
                alignment: Alignment.center,
                child: TextButton.icon(
                  onPressed: () => context.go(AppRouter.tasks),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Ver todas las tareas'),
                ),
              ),
            const SizedBox(height: 8),
            _FocusTip(onTap: () => context.go(AppRouter.pomodoro)),
          ],
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.greeting, required this.date});

  final String greeting;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
            letterSpacing: .2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Tu día, a tu ritmo',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          formatFullDate(date),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TodayHero extends StatelessWidget {
  const _TodayHero({
    required this.completed,
    required this.total,
    required this.progress,
    required this.openTasks,
    required this.onAgenda,
  });

  final int completed;
  final int total;
  final double progress;
  final int openTasks;
  final VoidCallback onAgenda;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Progreso de hoy',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    total == 0
                        ? 'Empieza con una tarea pequeña'
                        : '$completed de $total tareas completadas',
                    style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: .78),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: scheme.onPrimary.withValues(alpha: .18),
                      valueColor: AlwaysStoppedAnimation(scheme.onPrimary),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '$openTasks tareas abiertas en total',
                    style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: .78),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            _ProgressBadge(progress: progress, color: scheme.onPrimary),
          ],
        ),
      ),
    );
  }
}

class _ProgressBadge extends StatelessWidget {
  const _ProgressBadge({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      height: 74,
      child: Semantics(
        label: 'Progreso de hoy: ${(progress * 100).round()} por ciento',
        value: '${(progress * 100).round()}%',
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: progress,
              strokeWidth: 7,
              backgroundColor: color.withValues(alpha: .18),
              valueColor: AlwaysStoppedAnimation(color),
            ),
            Text(
              '${(progress * 100).round()}%',
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onTask,
    required this.onFocus,
    required this.onAgenda,
  });

  final VoidCallback onTask;
  final VoidCallback onFocus;
  final VoidCallback onAgenda;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 16) / 3;
        return Row(
          children: [
            _QuickAction(
              width: width,
              icon: Icons.add_task_rounded,
              label: 'Tarea',
              onTap: onTask,
            ),
            const SizedBox(width: 8),
            _QuickAction(
              width: width,
              icon: Icons.play_circle_outline_rounded,
              label: 'Enfocarme',
              onTap: onFocus,
            ),
            const SizedBox(width: 8),
            _QuickAction(
              width: width,
              icon: Icons.calendar_today_rounded,
              label: 'Agenda',
              onTap: onAgenda,
            ),
          ],
        );
      },
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.width,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(
              children: [
                Icon(icon, color: scheme.primary, size: 22),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusTip extends StatelessWidget {
  const _FocusTip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: ListTile(
        leading: Icon(
          Icons.center_focus_strong_rounded,
          color: scheme.onSecondaryContainer,
        ),
        title: Text(
          '¿Quieres avanzar un poco?',
          style: TextStyle(
            color: scheme.onSecondaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          'Inicia una sesión de foco y deja que FlowPilot te acompañe.',
          style: TextStyle(
            color: scheme.onSecondaryContainer.withValues(alpha: .78),
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_rounded,
          color: scheme.onSecondaryContainer,
        ),
        onTap: onTap,
      ),
    );
  }
}
