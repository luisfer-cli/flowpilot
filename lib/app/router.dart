import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/home/dashboard/dashboard_screen.dart';
import '../features/goals/goals_screen.dart';
import '../features/goals/habits/habits_module_screen.dart';
import '../features/goals/habits/routines_screen.dart';
import '../features/planning/calendar/calendar_screen.dart';
import '../features/planning/schedules/schedules_screen.dart';
import '../features/focus/pomodoro/pomodoro_screen.dart';
import '../features/insights/stats/analysis_screen.dart';
import '../features/planning/tasks/task_edit_screen.dart';
import '../features/planning/tasks/tasks_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';
import 'home_shell.dart';

class AppRouter {
  static const tasks = '/';
  static const dashboard = '/dashboard';
  static const pomodoro = '/pomodoro';
  static const agenda = '/agenda';
  static const routines = '/routines';
  static const goals = '/goals';
  static const stats = '/reports';
  static const taskEdit = '/task/edit';
  static const settings = '/settings';

  static GoRouter router() => GoRouter(
    initialLocation: dashboard,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: dashboard,
                builder: (_, _) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: agenda,
                builder: (_, _) => const AgendaModuleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: tasks, builder: (_, _) => const TasksScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: pomodoro,
                builder: (_, _) => const PomodoroModuleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: routines,
                builder: (_, _) => const HabitsModuleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: goals, builder: (_, _) => const GoalsView()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: stats, builder: (_, _) => const AnalysisScreen()),
            ],
          ),
        ],
      ),
      GoRoute(path: settings, builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: taskEdit,
        builder: (_, state) => TaskEditScreen(
          taskId: state.uri.queryParameters['id'],
          startToday: state.uri.queryParameters['startToday'] == 'true',
        ),
      ),
    ],
  );
}

class AgendaModuleScreen extends StatelessWidget {
  const AgendaModuleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.agenda),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerColor: scheme.outlineVariant,
            indicator: UnderlineTabIndicator(
              borderSide: BorderSide(color: scheme.primary, width: 2),
            ),
            indicatorSize: TabBarIndicatorSize.label,
            labelColor: scheme.onSurface,
            tabs: [
              Tab(text: l10n.agendaCalendarTab),
              Tab(text: l10n.routines),
              Tab(text: l10n.agendaSchedulesTab),
            ],
          ),
        ),
        body: const TabBarView(
          children: [CalendarScreen(), RoutinesView(), SchedulesView()],
        ),
      ),
    );
  }
}

void goToTaskEdit(BuildContext context, {String? id, bool startToday = false}) {
  final uri = Uri(
    path: AppRouter.taskEdit,
    queryParameters: {'id': ?id, if (startToday) 'startToday': 'true'},
  );
  context.push(uri.toString());
}
