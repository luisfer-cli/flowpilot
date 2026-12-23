import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/constants.dart';
import '../../../core/services/widget_bridge.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/local/database.dart';
import '../../planning/tasks/task_providers.dart';

final _dashboardEventsProvider =
    StreamProvider.family<List<CalendarEvent>, DateTime>(
      (ref, date) => ref.watch(calendarRepositoryProvider).watchByDay(date),
    );

final _dashboardSessionsProvider =
    StreamProvider.family<List<PomodoroSession>, DateTime>((ref, date) {
      final start = DateTime(date.year, date.month, date.day);
      return ref
          .watch(pomodoroRepositoryProvider)
          .watchBetween(start, start.add(const Duration(days: 1)));
    });

final _dashboardHabitsProvider =
    FutureProvider.family<({int total, int completed, int streak}), DateTime>((
      ref,
      date,
    ) async {
      final repository = ref.watch(habitRepositoryProvider);
      final habits = await repository.watchAll().first;
      var completed = 0;
      var streak = 0;
      for (final habit in habits) {
        if (await repository.isDoneOn(habit, date)) completed++;
        final habitStreak = await repository.streak(habit);
        if (habitStreak > streak) streak = habitStreak;
      }
      return (total: habits.length, completed: completed, streak: streak);
    });

/// Home screen based on the `Inicio` frame from App.figcraft.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tasksAsync = ref.watch(tasksForDayProvider(today));
    final eventsAsync = ref.watch(_dashboardEventsProvider(today));
    final sessionsAsync = ref.watch(_dashboardSessionsProvider(today));
    final habitsAsync = ref.watch(_dashboardHabitsProvider(today));
    final runningEntryAsync = ref.watch(runningTimeEntryProvider);
    final tasks = tasksAsync.valueOrNull ?? const <Task>[];
    final sessions = sessionsAsync.valueOrNull ?? const <PomodoroSession>[];
    final nextEvent = eventsAsync.valueOrNull
        ?.where((event) => event.end.isAfter(now))
        .firstOrNull;
    final completed = tasks
        .where((task) => task.status == kStatusCompleted)
        .length;
    final total = tasks.length;
    final progress = total == 0 ? 0.0 : completed / total;
    if (tasksAsync.hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        WidgetBridge.updateToday(
          completed: completed,
          total: total,
          taskTitles: tasks
              .where((task) => task.status != kStatusCompleted)
              .map((task) => task.title)
              .toList(),
          timerRunning: runningEntryAsync.valueOrNull != null,
        );
      });
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(tasksForDayProvider(today));
          ref.invalidate(allTasksProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 28),
          children: [
            _DayHeader(date: _shortDate(now)),
            const SizedBox(height: 16),
            _ProgressCard(
              completed: completed,
              total: total,
              progress: progress,
            ),
            const SizedBox(height: 24),
            const _SectionTitle('Próximo en tu agenda'),
            const SizedBox(height: 8),
            _AgendaPreview(
              event: nextEvent,
              onTap: () => context.go(AppRouter.agenda),
            ),
            const SizedBox(height: 24),
            const _SectionTitle('Enfoque rápido'),
            const SizedBox(height: 8),
            _QuickActions(
              onPomodoro: () => context.go(AppRouter.pomodoro),
              onTask: () => goToTaskEdit(context),
            ),
            const SizedBox(height: 16),
            _DaySummary(
              focusedMinutes: sessions
                  .where((session) => session.completed)
                  .fold(0, (sum, session) => sum + session.plannedMinutes),
              streak: habitsAsync.valueOrNull?.streak ?? 0,
            ),
            if (tasksAsync.hasError) ...[
              const SizedBox(height: 12),
              Text(
                'No se pudieron actualizar las tareas.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _shortDate(DateTime date) {
    final formatted = formatFullDate(date);
    final year = ' ${date.year}';
    return formatted.endsWith(year)
        ? formatted.substring(0, formatted.length - year.length)
        : formatted;
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.date});

  final String date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tu día',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          date,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.completed,
    required this.total,
    required this.progress,
  });

  final int completed;
  final int total;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 6,
                      backgroundColor: scheme.primary.withValues(alpha: .16),
                      color: scheme.primary,
                    ),
                    Text(
                      '${(progress * 100).round()}%',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progreso de hoy',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$completed de $total objetivos',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: scheme.primary.withValues(alpha: .16),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              total == 0
                  ? 'Añade una tarea pequeña para empezar.'
                  : 'Vas muy bien. Un paso más.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _AgendaPreview extends StatelessWidget {
  const _AgendaPreview({required this.event, required this.onTap});

  final CalendarEvent? event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 80,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event == null ? '—' : formatTimeOfDay(event!.start),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      event == null
                          ? ''
                          : event!.start.hour < 12
                          ? 'AM'
                          : 'PM',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Container(
                width: 3,
                height: 42,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event?.title ?? 'No hay eventos próximos',
                      style: Theme.of(context).textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      event == null
                          ? 'Tu agenda está libre por ahora'
                          : _eventMeta(event!),
                      style: Theme.of(context).textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  String _eventMeta(CalendarEvent event) {
    final minutes = event.end.difference(event.start).inMinutes;
    final duration = minutes >= 60
        ? '${minutes ~/ 60} h${minutes % 60 == 0 ? '' : ' ${minutes % 60} min'}'
        : '$minutes min';
    return [if (event.location != null) event.location!, duration].join(' · ');
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onPomodoro, required this.onTask});

  final VoidCallback onPomodoro;
  final VoidCallback onTask;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            icon: Icons.timer_outlined,
            label: 'Pomodoro',
            onTap: onPomodoro,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            icon: Icons.add_task,
            label: 'Nueva tarea',
            onTap: onTask,
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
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
    return Material(
      color: scheme.primary.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 84,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: scheme.primary, size: 26),
              const SizedBox(height: 8),
              Text(label, style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ),
      ),
    );
  }
}

class _DaySummary extends StatelessWidget {
  const _DaySummary({required this.focusedMinutes, required this.streak});

  final int focusedMinutes;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryValue(
              value: '$focusedMinutes min',
              label: 'de concentración',
            ),
          ),
          Container(width: 1, height: 38, color: scheme.outlineVariant),
          Expanded(
            child: _SummaryValue(value: '$streak días', label: 'de constancia'),
          ),
        ],
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
