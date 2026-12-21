import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/providers.dart';
import '../../../core/constants.dart';
import '../../../core/services/widget_bridge.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/local/database.dart';
import '../../../shared/widgets.dart';
import '../../planning/tasks/task_providers.dart';
import '../../planning/tasks/widgets/task_card.dart';
import '../../planning/tasks/quick_capture_dialog.dart';
import '../../planning/tasks/smart_planner.dart';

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
      body: LayoutBuilder(
        builder: (context, constraints) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(tasksForDayProvider(today));
            ref.invalidate(allTasksProvider);
          },
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              constraints.maxWidth > 960
                  ? (constraints.maxWidth - 920) / 2
                  : 16,
              24,
              constraints.maxWidth > 960
                  ? (constraints.maxWidth - 920) / 2
                  : 16,
              112,
            ),
            children: [
              _DashboardHeader(greeting: greeting, date: now),
              const SizedBox(height: AppSpace.lg),
              _TodayHero(
                completed: completedToday,
                total: todayTasks.length,
                progress: progress,
                openTasks: openTasks,
                onAgenda: () => context.go(AppRouter.agenda),
              ),
              const SizedBox(height: AppSpace.lg),
              const SectionHeader('Accesos rápidos'),
              const SizedBox(height: AppSpace.sm),
              _QuickActions(
                onTask: () => goToTaskEdit(context),
                onFocus: () => context.go(AppRouter.pomodoro),
                onAgenda: () => context.go(AppRouter.agenda),
                onQuickCapture: () => showQuickCapture(context, ref),
              ),
              const SizedBox(height: AppSpace.xl),
              _SmartPlanCard(tasks: allTasks),
              const SizedBox(height: AppSpace.xl),
              SectionHeader(
                'Tareas de hoy',
                icon: Icons.today_rounded,
                trailing: Text('${todayTasks.length}'),
              ),
              const SizedBox(height: 10),
              tasksAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpace.lg),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: 'No se pudieron cargar las tareas',
                  subtitle: 'Comprueba la conexión e inténtalo de nuevo.',
                  compact: true,
                  action: FilledButton.tonalIcon(
                    onPressed: () => ref.invalidate(tasksForDayProvider(today)),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ),
                data: (tasks) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    WidgetBridge.updateToday(
                      completed: tasks
                          .where((task) => task.status == kStatusCompleted)
                          .length,
                      total: tasks.length,
                      taskTitles: tasks
                          .where((task) => task.status != kStatusCompleted)
                          .map((task) => task.title)
                          .toList(),
                    );
                  });
                  final visible = tasks
                      .where((task) => task.status != kStatusCompleted)
                      .take(4)
                      .toList();
                  if (visible.isEmpty) {
                    return EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Todo despejado',
                      subtitle: 'No tienes tareas pendientes para hoy.',
                      compact: true,
                      action: TextButton.icon(
                        onPressed: () => goToTaskEdit(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Crear tarea'),
                      ),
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
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text('Tu día, a tu ritmo', style: theme.textTheme.headlineMedium),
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

class _SmartPlanCard extends StatelessWidget {
  const _SmartPlanCard({required this.tasks});
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final ranked = SmartPlanner().rank(tasks);
    if (ranked.isEmpty) return const SizedBox.shrink();
    final recommendation = ranked.first;
    return Consumer(
      builder: (context, ref, _) => Card(
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.auto_awesome)),
          title: const Text('Siguiente recomendación'),
          subtitle: Text(
            '${recommendation.task.title} · ${recommendation.reason}',
          ),
          trailing: FilledButton.tonal(
            onPressed: () async {
              final count = await SmartPlanner().scheduleTopTasks(
                tasks,
                ref.read(timeBlockRepositoryProvider),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$count bloques añadidos a la agenda'),
                  ),
                );
              }
            },
            child: const Text('Planificar'),
          ),
        ),
      ),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'HOY EN FLOWPILOT',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    total == 0
                        ? 'Empieza con una tarea pequeña'
                        : '$completed de $total tareas completadas',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: scheme.onPrimary, height: 1.25),
                  ),
                  const SizedBox(height: AppSpace.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: scheme.onPrimary.withValues(alpha: .18),
                      valueColor: AlwaysStoppedAnimation(scheme.onPrimary),
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    '$openTasks tareas abiertas en total',
                    style: TextStyle(
                      color: scheme.onPrimary.withValues(alpha: .9),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  TextButton.icon(
                    onPressed: onAgenda,
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onPrimary,
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Ver mi agenda'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            if (MediaQuery.textScalerOf(context).scale(1) < 1.4)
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
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 7,
                backgroundColor: color.withValues(alpha: .24),
                valueColor: AlwaysStoppedAnimation(color),
              ),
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
    required this.onQuickCapture,
  });

  final VoidCallback onTask;
  final VoidCallback onFocus;
  final VoidCallback onAgenda;
  final VoidCallback onQuickCapture;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 680 ? 4 : 2;
        final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SizedBox(
              width: width,
              child: _QuickAction(
                icon: Icons.add_task_rounded,
                label: 'Nueva tarea',
                onTap: onTask,
              ),
            ),
            SizedBox(
              width: width,
              child: _QuickAction(
                icon: Icons.flash_on_outlined,
                label: 'Captura rápida',
                onTap: onQuickCapture,
              ),
            ),
            SizedBox(
              width: width,
              child: _QuickAction(
                icon: Icons.play_circle_outline_rounded,
                label: 'Foco',
                onTap: onFocus,
              ),
            ),
            SizedBox(
              width: width,
              child: _QuickAction(
                icon: Icons.calendar_today_rounded,
                label: 'Agenda',
                onTap: onAgenda,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: scheme.onPrimaryContainer, size: 20),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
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
