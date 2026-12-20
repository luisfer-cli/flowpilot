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
        icon: Icons.space_dashboard_outlined,
        selected: Icons.space_dashboard,
        label: Localizations.localeOf(context).languageCode == 'en'
            ? 'Home'
            : 'Inicio',
      ),
      (
        icon: Icons.calendar_today_outlined,
        selected: Icons.calendar_today,
        label: l10n.agenda,
      ),
      (
        icon: Icons.check_circle_outline,
        selected: Icons.check_circle,
        label: l10n.tasks,
      ),
      (icon: Icons.timer_outlined, selected: Icons.timer, label: l10n.pomodoro),
      (
        icon: Icons.repeat_outlined,
        selected: Icons.repeat,
        label: l10n.routines,
      ),
      (icon: Icons.flag_outlined, selected: Icons.flag, label: 'Metas'),
      (
        icon: Icons.insights_outlined,
        selected: Icons.insights,
        label: l10n.reports,
      ),
      (
        icon: Icons.settings_outlined,
        selected: Icons.settings,
        label: l10n.settings,
      ),
    ];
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
                  selectedIndex: navigationShell.currentIndex,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (index) => navigationShell.goBranch(
                    index,
                    initialLocation: index == navigationShell.currentIndex,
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
            selectedIndex: navigationShell.currentIndex < 4
                ? navigationShell.currentIndex
                : 4,
            onDestinationSelected: (index) {
              if (index == 4) {
                _showMore(context, destinations);
              } else {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              }
            },
            destinations: [
              for (final item in destinations.take(4))
                NavigationDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.selected),
                  label: item.label,
                ),
              NavigationDestination(
                icon: const Icon(Icons.more_horiz),
                selectedIcon: const Icon(Icons.more_horiz),
                label: Localizations.localeOf(context).languageCode == 'en'
                    ? 'More'
                    : 'Más',
              ),
            ],
          );
        },
      ),
    );
  }

  void _showMore(
    BuildContext context,
    List<({IconData icon, IconData selected, String label})> destinations,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * .7,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                  child: Text(
                    Localizations.localeOf(context).languageCode == 'en'
                        ? 'Explore FlowPilot'
                        : 'Explora FlowPilot',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                for (var index = 4; index < destinations.length; index++)
                  ListTile(
                    leading: Icon(
                      navigationShell.currentIndex == index
                          ? destinations[index].selected
                          : destinations[index].icon,
                    ),
                    title: Text(destinations[index].label),
                    selected: navigationShell.currentIndex == index,
                    selectedTileColor: Theme.of(context)
                        .colorScheme
                        .primaryContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      navigationShell.goBranch(
                        index,
                        initialLocation: index == navigationShell.currentIndex,
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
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
