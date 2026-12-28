import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/constants.dart';
import '../../../core/services/widget_bridge.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/local/database.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets.dart';
import '../../planning/tasks/task_providers.dart';

typedef _TaskOverview = ({
  int total,
  int completed,
  Task? nextTask,
  List<String> pendingTitles,
});

final _dashboardTasksProvider =
    Provider.family<AsyncValue<_TaskOverview>, DateTime>(
      (ref, date) => ref.watch(tasksForDayProvider(date)).whenData((tasks) {
        final pending = tasks
            .where((task) => task.status != kStatusCompleted)
            .toList();
        return (
          total: tasks.length,
          completed: tasks.length - pending.length,
          nextTask:
              pending
                  .where((task) => task.status == kStatusInProgress)
                  .firstOrNull ??
              pending.firstOrNull,
          pendingTitles: pending.map((task) => task.title).toList(),
        );
      }),
    );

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
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final tasksAsync = ref.watch(_dashboardTasksProvider(today));
    final eventsAsync = ref.watch(_dashboardEventsProvider(today));
    final sessionsAsync = ref.watch(_dashboardSessionsProvider(today));
    final habitsAsync = ref.watch(_dashboardHabitsProvider(today));
    final runningEntryAsync = ref.watch(runningTimeEntryProvider);
    final taskOverview = tasksAsync.valueOrNull;
    final sessions = sessionsAsync.valueOrNull ?? const <PomodoroSession>[];
    final nextEvent = eventsAsync.valueOrNull
        ?.where((event) => event.end.isAfter(now))
        .firstOrNull;
    void addTask() => goToTaskEdit(context, startToday: true);
    void retryTasks() => ref.invalidate(tasksForDayProvider(today));
    if (taskOverview != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        WidgetBridge.updateToday(
          completed: taskOverview.completed,
          total: taskOverview.total,
          taskTitles: taskOverview.pendingTitles,
          timerRunning: runningEntryAsync.valueOrNull != null,
        );
      });
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          retryTasks();
          ref.invalidate(_dashboardEventsProvider(today));
          ref.invalidate(allTasksProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 28),
          children: [
            _DayHeader(date: _shortDate(now)),
            const SizedBox(height: AppSpace.md),
            if (nextEvent != null) ...[
              _NextItemCard(
                label: nextEvent.start.isAfter(now)
                    ? l10n.dashboardNextEvent
                    : l10n.dashboardEventInProgress,
                title: nextEvent.title,
                detail: [
                  formatTimeOfDay(nextEvent.start),
                  if (nextEvent.location case final location?
                      when location.isNotEmpty)
                    location,
                ].join(' · '),
                icon: Icons.event_outlined,
                onTap: () => context.go(AppRouter.agenda),
              ),
              const SizedBox(height: AppSpace.sm),
            ],
            _TodayTasks(
              overview: tasksAsync,
              onAddTask: addTask,
              onOpenTask: (id) => goToTaskEdit(context, id: id),
              onRetry: retryTasks,
            ),
            const SizedBox(height: 24),
            const _SectionTitle('Enfoque rápido'),
            const SizedBox(height: 8),
            _QuickActions(
              onPomodoro: () => context.go(AppRouter.pomodoro),
              onTask: taskOverview?.total == 0 ? null : addTask,
            ),
            const SizedBox(height: 16),
            _DaySummary(
              focusedMinutes: sessions
                  .where((session) => session.completed)
                  .fold(0, (sum, session) => sum + session.plannedMinutes),
              streak: habitsAsync.valueOrNull?.streak ?? 0,
            ),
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

class _TodayTasks extends StatelessWidget {
  const _TodayTasks({
    required this.overview,
    required this.onAddTask,
    required this.onOpenTask,
    required this.onRetry,
  });

  final AsyncValue<_TaskOverview> overview;
  final VoidCallback onAddTask;
  final ValueChanged<String> onOpenTask;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return overview.when(
      skipError: true,
      loading: () => _TaskStatusCard(message: l10n.dashboardLoadingTasks),
      error: (_, _) => _TaskStatusCard(
        message: l10n.dashboardTasksLoadFailed,
        action: OutlinedButton(onPressed: onRetry, child: Text(l10n.retry)),
      ),
      data: (data) => data.total == 0
          ? _TaskStatusCard(
              message: l10n.dashboardNoTasks,
              action: FilledButton(
                onPressed: onAddTask,
                child: Text(l10n.dashboardAddTask),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (data.nextTask case final task?) ...[
                  _NextItemCard(
                    label: task.status == kStatusInProgress
                        ? l10n.dashboardTaskInProgress
                        : l10n.dashboardNextTask,
                    title: task.title,
                    icon: Icons.task_alt_outlined,
                    onTap: () => onOpenTask(task.id),
                  ),
                  const SizedBox(height: AppSpace.sm),
                ],
                _ProgressCard(completed: data.completed, total: data.total),
              ],
            ),
    );
  }
}

class _TaskStatusCard extends StatelessWidget {
  const _TaskStatusCard({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(liveRegion: true, child: Text(message)),
          if (action case final button?) ...[
            const SizedBox(height: AppSpace.sm),
            button,
          ],
        ],
      ),
    ),
  );
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.dashboardProgress, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpace.xxs),
            Text(l10n.dashboardTasksCompleted(completed, total)),
            const SizedBox(height: AppSpace.sm),
            ExcludeSemantics(
              child: LinearProgressIndicator(value: completed / total),
            ),
          ],
        ),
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
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _NextItemCard extends StatelessWidget {
  const _NextItemCard({
    required this.label,
    required this.title,
    required this.icon,
    required this.onTap,
    this.detail,
  });

  final String label;
  final String title;
  final String? detail;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Semantics(
        button: true,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.xs,
          ),
          leading: ExcludeSemantics(
            child: Icon(icon, color: theme.colorScheme.primary),
          ),
          title: Text(label, style: theme.textTheme.labelMedium),
          subtitle: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              if (detail case final description?) Text(description),
            ],
          ),
          trailing: const ExcludeSemantics(child: Icon(Icons.chevron_right)),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onPomodoro, required this.onTask});

  final VoidCallback onPomodoro;
  final VoidCallback? onTask;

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
        if (onTask case final addTask?) ...[
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: _ActionTile(
              icon: Icons.add_task,
              label: AppLocalizations.of(context).dashboardAddTask,
              onTap: addTask,
            ),
          ),
        ],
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
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: Icon(icon, color: scheme.primary)),
              const SizedBox(height: AppSpace.xs),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),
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
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
