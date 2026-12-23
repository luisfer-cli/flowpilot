import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../data/local/database.dart';
import '../../../shared/widgets.dart';
import 'task_providers.dart';
import 'widgets/task_card.dart';

enum _TaskView { inbox, today, upcoming, all }

extension on _TaskView {
  String get label => switch (this) {
    _TaskView.inbox => 'Entrada',
    _TaskView.today => 'Hoy',
    _TaskView.upcoming => 'Próximas',
    _TaskView.all => 'Todas',
  };
}

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  _TaskView _view = _TaskView.today;
  final _search = TextEditingController();
  String _query = '';
  String? _categoryId;
  int? _priorityFilter;
  bool _showAdvancedFilters = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statusesAsync = ref.watch(statusesProvider);
    final tasksAsync = ref.watch(allTasksProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {},
        child: statusesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.error_outline,
            title: 'Error',
            subtitle: '$e',
          ),
          data: (statuses) {
            final tasks = tasksAsync.valueOrNull ?? const <Task>[];
            final filtered = _filterTasks(tasks);
            final grouped = _view == _TaskView.all
                ? _groupByStatus(filtered, statuses)
                : const <MapEntry<TaskStatus, List<Task>>>[];

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Localizations.localeOf(context).languageCode == 'en'
                              ? 'YOUR SPACE'
                              : 'TU ESPACIO',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          Localizations.localeOf(context).languageCode == 'en'
                              ? 'Tasks'
                              : 'Tareas',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Localizations.localeOf(context).languageCode == 'en'
                              ? 'Make room for what matters.'
                              : 'Haz espacio para lo que importa.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: _buildFilters(tasks)),
                if (_query.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        '${filtered.length} resultado(s)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                if (tasksAsync.isLoading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (tasksAsync.hasError)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.error_outline,
                      title: 'No se pudieron cargar las tareas',
                      subtitle: '${tasksAsync.error}',
                    ),
                  )
                else if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.task_alt,
                      title: _query.isNotEmpty ? 'Sin resultados' : _emptyTitle,
                      subtitle: _query.isNotEmpty
                          ? 'Prueba con otra búsqueda o filtro.'
                          : _emptySubtitle,
                      action: _query.isNotEmpty
                          ? TextButton(
                              onPressed: () => setState(() {
                                _search.clear();
                                _query = '';
                              }),
                              child: const Text('Limpiar filtros'),
                            )
                          : FilledButton.icon(
                              onPressed: () => goToTaskEdit(context),
                              icon: const Icon(Icons.add),
                              label: const Text('Nueva tarea'),
                            ),
                    ),
                  )
                else if (_view == _TaskView.all) ...[
                  for (final entry in grouped)
                    SliverToBoxAdapter(
                      child: _buildSection(entry.key, entry.value),
                    ),
                ] else
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SectionHeader(
                            _view.label,
                            trailing: Text('${filtered.length}'),
                          ),
                          const SizedBox(height: 6),
                          for (final task in filtered)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: TaskCard(task: task),
                            ),
                        ],
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 96)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilters(List<Task> tasks) {
    final categories =
        ref.watch(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Buscar tareas…',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: _showAdvancedFilters
                    ? 'Ocultar filtros'
                    : 'Más filtros',
                onPressed: () => setState(
                  () => _showAdvancedFilters = !_showAdvancedFilters,
                ),
                icon: Icon(
                  _categoryId != null || _priorityFilter != null
                      ? Icons.filter_alt
                      : Icons.tune,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<_TaskView>(
              showSelectedIcon: false,
              segments: [
                for (final view in _TaskView.values)
                  ButtonSegment(
                    value: view,
                    label: Text('${view.label} ${_countFor(tasks, view)}'),
                  ),
              ],
              selected: {_view},
              onSelectionChanged: (selection) =>
                  setState(() => _view = selection.first),
            ),
          ),
          if (_showAdvancedFilters) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: categories.any((c) => c.id == _categoryId)
                        ? _categoryId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Categoría',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Todas')),
                      for (final category in categories)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(
                            category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _categoryId = value),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  avatar: const Icon(Icons.flag_outlined, size: 16),
                  label: const Text('Alta'),
                  selected: _priorityFilter == 3,
                  onSelected: (selected) =>
                      setState(() => _priorityFilter = selected ? 3 : null),
                ),
                if (_categoryId != null || _priorityFilter != null)
                  IconButton(
                    tooltip: 'Limpiar filtros',
                    onPressed: () => setState(() {
                      _categoryId = null;
                      _priorityFilter = null;
                    }),
                    icon: const Icon(Icons.clear),
                  ),
              ],
            ),
            if (_categoryId != null || _priorityFilter != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Filtros avanzados activos',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildSection(TaskStatus status, List<Task> tasks) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(status.name, trailing: Text('${tasks.length}')),
          const SizedBox(height: 6),
          for (final task in tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TaskCard(task: task),
            ),
        ],
      ),
    );
  }

  List<Task> _filterTasks(List<Task> tasks, {_TaskView? view, String? query}) {
    final selectedView = view ?? _view;
    final search = query ?? _query;
    var result = tasks.where((task) {
      if (task.isArchived) return false;
      if (selectedView == _TaskView.all) return true;
      if (selectedView == _TaskView.inbox) {
        return task.status != kStatusCompleted &&
            task.startDate == null &&
            task.dueDate == null;
      }
      if (task.status == kStatusCompleted) return false;
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final tomorrow = todayStart.add(const Duration(days: 1));
      final start = task.startDate;
      final due = task.dueDate;
      if (selectedView == _TaskView.upcoming) {
        return (start != null && !start.isBefore(tomorrow)) ||
            (due != null && !due.isBefore(tomorrow));
      }
      return task.status == kStatusInProgress ||
          (start != null && start.isBefore(tomorrow)) ||
          (due != null && due.isBefore(tomorrow));
    }).toList();
    if (search.isNotEmpty) {
      result = result.where((t) {
        return t.title.toLowerCase().contains(search) ||
            (t.description?.toLowerCase().contains(search) ?? false);
      }).toList();
    }
    if (_categoryId != null) {
      result = result.where((task) => task.categoryId == _categoryId).toList();
    }
    if (_priorityFilter != null) {
      result = result
          .where((task) => task.priority >= _priorityFilter!)
          .toList();
    }
    result.sort((a, b) {
      final dueA = a.dueDate;
      final dueB = b.dueDate;
      if (dueA == null && dueB != null) return 1;
      if (dueA != null && dueB == null) return -1;
      if (dueA != null && dueB != null) {
        final dueOrder = dueA.compareTo(dueB);
        if (dueOrder != 0) return dueOrder;
      }
      return b.priority.compareTo(a.priority);
    });
    return result;
  }

  int _countFor(List<Task> tasks, _TaskView view) {
    return _filterTasks(tasks, view: view, query: '').length;
  }

  String get _emptyTitle => switch (_view) {
    _TaskView.inbox => 'La bandeja está vacía',
    _TaskView.today => 'Nada pendiente para hoy',
    _TaskView.upcoming => 'Sin tareas próximas',
    _TaskView.all => 'Sin tareas',
  };

  String get _emptySubtitle => switch (_view) {
    _TaskView.inbox => 'Captura aquí las tareas que aún no tienen fecha.',
    _TaskView.today => 'Crea una tarea o disfruta el espacio libre.',
    _TaskView.upcoming => 'Las tareas con fecha futura aparecerán aquí.',
    _TaskView.all => 'Empieza por añadir algo que quieras lograr.',
  };

  List<MapEntry<TaskStatus, List<Task>>> _groupByStatus(
    List<Task> tasks,
    List<TaskStatus> statuses,
  ) {
    final groups = <String, List<Task>>{};
    for (final t in tasks) {
      groups.putIfAbsent(t.status, () => []).add(t);
    }
    // Sort statuses in pipeline order, active first.
    final ordered = [
      ...statuses.where((s) => !_isTerminal(s.name)),
      ...statuses.where((s) => _isTerminal(s.name)),
    ];
    return [
      for (final s in ordered)
        if (groups.containsKey(s.name)) MapEntry(s, groups[s.name]!),
    ];
  }

  bool _isTerminal(String status) => status == kStatusCompleted;
}
