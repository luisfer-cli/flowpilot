import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/router.dart';
import '../app/providers.dart';
import '../features/onboarding/first_run_tour.dart';
import '../l10n/app_localizations.dart';
import '../shared/widgets.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  StatefulNavigationShell get navigationShell => widget.navigationShell;
  bool _tourChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _tourChecked) return;
      _tourChecked = true;
      final db = ref.read(databaseProvider);
      if (await db.getSetting('first_run_tour_completed_v1') == 'true') return;
      if (!mounted) return;
      final completed = await showFirstRunTour(context);
      if (completed) {
        await db.setSetting('first_run_tour_completed_v1', 'true');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final destinations = [
      (
        branch: 0,
        icon: Icons.space_dashboard_outlined,
        selected: Icons.space_dashboard,
        label: Localizations.localeOf(context).languageCode == 'en'
            ? 'Home'
            : 'Inicio',
      ),
      (
        branch: 1,
        icon: Icons.calendar_today_outlined,
        selected: Icons.calendar_today,
        label: l10n.agenda,
      ),
      (
        branch: 2,
        icon: Icons.check_circle_outline,
        selected: Icons.check_circle,
        label: l10n.tasks,
      ),
      (
        branch: 3,
        icon: Icons.timer_outlined,
        selected: Icons.timer,
        label: l10n.pomodoro,
      ),
      (
        branch: 6,
        icon: Icons.insights_outlined,
        selected: Icons.insights,
        label: l10n.reports,
      ),
    ];
    final selectedDestination = destinations.indexWhere(
      (item) => item.branch == navigationShell.currentIndex,
    );
    final selectedIndex = selectedDestination >= 0
        ? selectedDestination
        : navigationShell.currentIndex == 4 || navigationShell.currentIndex == 5
        ? 3
        : 4;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final useRail = constraints.maxWidth >= 840;
          final content = AppContent(maxWidth: 1360, child: navigationShell);
          if (!useRail) return content;
          return Row(
            children: [
              SafeArea(
                child: NavigationRail(
                  selectedIndex: selectedIndex,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (index) => navigationShell.goBranch(
                    destinations[index].branch,
                    initialLocation:
                        destinations[index].branch ==
                        navigationShell.currentIndex,
                  ),
                  leading: Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 28),
                    child: Tooltip(
                      message: 'FlowPilot',
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.auto_awesome_motion_outlined,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                  destinations: [
                    for (final item in destinations)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selected),
                        label: Text(item.label),
                      ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ],
          );
        },
      ),
      floatingActionButton: _buildFab(context),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 840) return const SizedBox.shrink();
          return NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) => navigationShell.goBranch(
              destinations[index].branch,
              initialLocation:
                  destinations[index].branch == navigationShell.currentIndex,
            ),
            destinations: [
              for (final item in destinations)
                NavigationDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.selected),
                  label: item.label,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFab(BuildContext context) {
    final index = navigationShell.currentIndex;
    if (index == 2) {
      return FloatingActionButton.extended(
        onPressed: () => goToTaskEdit(context),
        icon: const Icon(Icons.add),
        label: Text(
          Localizations.localeOf(context).languageCode == 'en'
              ? 'New task'
              : 'Nueva tarea',
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
