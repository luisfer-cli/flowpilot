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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: settings,
                builder: (_, _) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: taskEdit,
        builder: (_, state) =>
            TaskEditScreen(taskId: state.uri.queryParameters['id']),
      ),
    ],
  );
}

class AgendaModuleScreen extends StatelessWidget {
  const AgendaModuleScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: Text('Agenda'),
        bottom: TabBar(
          tabs: [
            Tab(text: 'Calendario', icon: Icon(Icons.calendar_today_outlined)),
            Tab(text: 'Rutinas', icon: Icon(Icons.repeat_outlined)),
            Tab(
              text: 'Horarios',
              icon: Icon(Icons.calendar_view_week_outlined),
            ),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          const CalendarScreen(),
          const RoutinesView(),
          const SchedulesView(),
        ],
      ),
    ),
  );
}

void goToTaskEdit(BuildContext context, {String? id}) {
  final uri = Uri(path: AppRouter.taskEdit, queryParameters: {'id': ?id});
  context.push(uri.toString());
}
