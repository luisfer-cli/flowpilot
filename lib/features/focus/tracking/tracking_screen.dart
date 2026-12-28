import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/local/database.dart';
import '../../../shared/widgets.dart';
import '../../planning/tasks/task_providers.dart';
import '../../settings/categories/category_manager.dart';
import '../focus_entry_fields.dart';
import '../pomodoro/pomodoro_timer.dart';

class TrackingView extends ConsumerStatefulWidget {
  const TrackingView({super.key});

  @override
  ConsumerState<TrackingView> createState() => _TrackingViewState();
}

class _TrackingViewState extends ConsumerState<TrackingView> {
  Timer? _ticker;
  List<String> _quickCategoryOrder = [];

  @override
  void initState() {
    super.initState();
    _loadQuickCategoryOrder();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final runningAsync = ref.watch(runningTimeEntryProvider);
    final entriesAsync = ref.watch(recentEntriesProvider);
    final categoryGoalsAsync = ref.watch(categoryTimeGoalsProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        runningAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.error_outline,
            title: 'Error',
            subtitle: '$e',
          ),
          data: (entry) {
            if (entry == null) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.timer_outlined),
                      const SizedBox(width: 12),
                      const Expanded(child: Text('Sin temporizador activo')),
                      FilledButton.icon(
                        onPressed: () => _startTimer(),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Iniciar'),
                      ),
                    ],
                  ),
                ),
              );
            }
            final elapsed = DateTime.now().difference(entry.start);
            final taskName = entry.taskId == null
                ? null
                : ref.watch(taskByIdProvider(entry.taskId!)).valueOrNull?.title;
            return Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.timer),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            taskName ?? 'Temporizador',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatElapsed(elapsed),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _stopTimer(entry),
                            icon: const Icon(Icons.stop),
                            label: const Text('Detener'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _discardEntry(entry),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Descartar'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        SectionHeader(
          'Iniciar actividad',
          trailing: IconButton(
            tooltip: 'Ordenar accesos rápidos',
            icon: const Icon(Icons.reorder),
            onPressed: () => _reorderQuickCategories(
              ref.read(globalCategoriesProvider).valueOrNull ??
                  const <Category>[],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in _orderedCategories(
              ref.watch(globalCategoriesProvider).valueOrNull ??
                  const <Category>[],
            ))
              ActionChip(
                avatar: const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(category.name),
                onPressed: runningAsync.valueOrNull == null
                    ? () => _startQuickActivity(category.id)
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 20),
        SectionHeader('Añadir tiempo manual'),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.add_chart),
            title: const Text('Añadir entrada'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _addManual(),
          ),
        ),
        const SizedBox(height: 20),
        SectionHeader(
          'Metas diarias por categoría',
          trailing: IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Nueva meta de tiempo',
            onPressed: () => _editCategoryGoal(),
          ),
        ),
        const SizedBox(height: 8),
        categoryGoalsAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (error, _) => Text('$error'),
          data: (goals) => goals.isEmpty
              ? const Text(
                  'Define, por ejemplo, 3 horas diarias para Ajedrez. '
                  'Se acumulará cualquier tiempo registrado con esa categoría.',
                )
              : Column(
                  children: [
                    for (final goal in goals) _CategoryTimeGoalTile(goal: goal),
                  ],
                ),
        ),
        const SizedBox(height: 20),
        SectionHeader(
          'Historial',
          trailing: IconButton(
            icon: const Icon(Icons.category_outlined),
            tooltip: 'Gestionar categorías',
            onPressed: () => showCategoryManager(context, ref),
          ),
        ),
        const SizedBox(height: 8),
        entriesAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('$e'),
          data: (entries) => entries.isEmpty
              ? const EmptyState(
                  icon: Icons.history,
                  title: 'Sin registros',
                  subtitle: 'El tiempo registrado aparece aquí',
                )
              : Column(
                  children: [for (final e in entries) _EntryTile(entry: e)],
                ),
        ),
        const SizedBox(height: 96),
      ],
    );
  }

  Future<void> _loadQuickCategoryOrder() async {
    final saved = await ref
        .read(databaseProvider)
        .getSetting('quick_category_order');
    if (!mounted || saved == null) return;
    try {
      setState(
        () => _quickCategoryOrder = (jsonDecode(saved) as List).cast<String>(),
      );
    } on Object {
      // Ignore stale or malformed shortcut preferences.
    }
  }

  List<Category> _orderedCategories(List<Category> categories) {
    final byId = {for (final category in categories) category.id: category};
    return [
      for (final id in _quickCategoryOrder)
        if (byId.containsKey(id)) byId.remove(id)!,
      ...byId.values,
    ];
  }

  Future<void> _reorderQuickCategories(List<Category> categories) async {
    final ordered = _orderedCategories(categories);
    if (ordered.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: SizedBox(
            height: 420,
            child: ReorderableListView(
              padding: const EdgeInsets.all(16),
              header: const ListTile(
                title: Text('Ordenar accesos rápidos'),
                subtitle: Text('Arrastra para cambiar el orden'),
              ),
              onReorderItem: (oldIndex, newIndex) {
                setSheetState(() {
                  final item = ordered.removeAt(oldIndex);
                  ordered.insert(newIndex, item);
                  _quickCategoryOrder = ordered
                      .map((category) => category.id)
                      .toList();
                });
                setState(() {});
                ref
                    .read(databaseProvider)
                    .setSetting(
                      'quick_category_order',
                      jsonEncode(_quickCategoryOrder),
                    );
              },
              children: [
                for (final category in ordered)
                  ListTile(
                    key: ValueKey(category.id),
                    leading: const Icon(Icons.drag_handle),
                    title: Text(category.name),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatElapsed(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Future<void> _startTimer() async {
    final tasks = await ref.read(taskRepositoryProvider).watchActive().first;
    final entries = await ref
        .read(timeEntryRepositoryProvider)
        .watchAll(limit: 50)
        .first;
    if (!mounted) return;
    final suggestions = entries
        .map((entry) => entry.note?.trim())
        .whereType<String>()
        .where((note) => note.isNotEmpty)
        .toSet()
        .take(8)
        .toList();
    final selected =
        await showModalBottomSheet<
          ({String taskId, String? categoryId, String? note})
        >(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (context) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .8,
                ),
                child: tasks.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No hay tareas activas'),
                      )
                    : _StartTrackingSheet(
                        tasks: tasks,
                        suggestions: suggestions,
                      ),
              ),
            ),
          ),
        );
    if (!mounted || selected == null) return;
    final controller = ref.read(pomodoroControllerProvider.notifier);
    controller.setMode(FocusMode.free);
    controller.setTask(selected.taskId);
    controller.setCategory(selected.categoryId);
    controller.setEntryNote(selected.note);
    controller.start();
  }

  void _startQuickActivity(String categoryId) {
    final controller = ref.read(pomodoroControllerProvider.notifier);
    controller.setMode(FocusMode.free);
    controller.setTask(null);
    controller.setCategory(categoryId);
    controller.start();
  }

  Future<void> _stopTimer(TimeEntry entry) async {
    final controller = ref.read(pomodoroControllerProvider.notifier);
    if (controller.isRunning) {
      await controller.stop();
    } else {
      await ref.read(timeEntryRepositoryProvider).stopTimer(entry.id);
    }
  }

  Future<void> _discardEntry(TimeEntry entry) async {
    final controller = ref.read(pomodoroControllerProvider.notifier);
    if (controller.isRunning) {
      await controller.discard();
    } else {
      await ref.read(timeEntryRepositoryProvider).delete(entry.id);
    }
  }

  Future<void> _addManual() async {
    final now = DateTime.now();
    var start = DateTime(now.year, now.month, now.day, 9);
    var end = start.add(const Duration(hours: 1));
    String? taskId;
    String? categoryId;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> pickTime(bool isStart) async {
            final base = isStart ? start : end;
            final t = await showTimePicker(
              context: dialogContext,
              initialTime: TimeOfDay.fromDateTime(base),
            );
            if (t != null) {
              setDialogState(() {
                final updated = DateTime(
                  base.year,
                  base.month,
                  base.day,
                  t.hour,
                  t.minute,
                );
                if (isStart) {
                  start = updated;
                  if (!end.isAfter(start)) {
                    end = start.add(const Duration(hours: 1));
                  }
                } else {
                  end = updated;
                  if (end.isBefore(start)) {
                    start = end.subtract(const Duration(hours: 1));
                  }
                }
              });
            }
          }

          final tasks =
              ref.watch(activeTasksProvider).valueOrNull ?? const <Task>[];
          final categories =
              ref.watch(globalCategoriesProvider).valueOrNull ??
              const <Category>[];

          return AlertDialog(
            title: const Text('Añadir tiempo'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => pickTime(true),
                        child: Text('Inicio ${formatTimeOfDay(start)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => pickTime(false),
                        child: Text('Fin ${formatTimeOfDay(end)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FocusCategoryPicker(
                  label: 'Categoría',
                  categories: categories,
                  value: categoryId,
                  onChanged: (v) => setDialogState(() => categoryId = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: taskId,
                  decoration: const InputDecoration(labelText: 'Tarea'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Sin tarea'),
                    ),
                    for (final t in tasks)
                      DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setDialogState(() => taskId = v),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  ref
                      .read(timeEntryRepositoryProvider)
                      .addManual(
                        start: start,
                        end: end,
                        taskId: taskId,
                        categoryId: categoryId,
                      );
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editCategoryGoal([CategoryTimeGoal? goal]) async {
    final categories =
        ref.read(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Crea una categoría antes de definir una meta.'),
        ),
      );
      return;
    }
    String? categoryId = goal?.categoryId;
    final hours = TextEditingController(
      text: ((goal?.dailyTargetMinutes ?? 60) ~/ 60).toString(),
    );
    final minutes = TextEditingController(
      text: ((goal?.dailyTargetMinutes ?? 60) % 60).toString(),
    );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            goal == null ? 'Nueva meta diaria' : 'Editar meta diaria',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: [
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: (value) => setDialogState(() => categoryId = value),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: hours,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Horas'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: minutes,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Minutos'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final total =
                    (int.tryParse(hours.text) ?? 0) * 60 +
                    (int.tryParse(minutes.text) ?? 0);
                if (categoryId == null || total <= 0) return;
                await ref
                    .read(categoryTimeGoalRepositoryProvider)
                    .upsert(categoryId: categoryId!, dailyTargetMinutes: total);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    hours.dispose();
    minutes.dispose();
  }
}

class _StartTrackingSheet extends ConsumerStatefulWidget {
  const _StartTrackingSheet({required this.tasks, required this.suggestions});
  final List<Task> tasks;
  final List<String> suggestions;

  @override
  ConsumerState<_StartTrackingSheet> createState() =>
      _StartTrackingSheetState();
}

class _CategoryTimeGoalTile extends ConsumerWidget {
  const _CategoryTimeGoalTile({required this.goal});

  final CategoryTimeGoal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    final category = categories
        .where((item) => item.id == goal.categoryId)
        .firstOrNull;
    final minutesAsync = ref.watch(
      categoryMinutesTodayProvider(goal.categoryId),
    );
    final target = goal.dailyTargetMinutes;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    category?.name ?? 'Categoría eliminada',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Eliminar meta',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => ref
                      .read(categoryTimeGoalRepositoryProvider)
                      .delete(goal.id),
                ),
              ],
            ),
            minutesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const Text('No se pudo calcular el progreso'),
              data: (minutes) {
                final progress = (minutes / target).clamp(0.0, 1.0);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(value: progress),
                    const SizedBox(height: 6),
                    Text(
                      '${_formatGoalMinutes(minutes)} de '
                      '${_formatGoalMinutes(target)} hoy',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatGoalMinutes(int value) {
    final hours = value ~/ 60;
    final minutes = value % 60;
    if (hours == 0) return '$minutes min';
    return minutes == 0 ? '$hours h' : '$hours h $minutes min';
  }
}

class _StartTrackingSheetState extends ConsumerState<_StartTrackingSheet> {
  final _note = TextEditingController();
  String? _categoryId;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    return ListView.builder(
      shrinkWrap: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 16),
      itemCount: widget.tasks.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  '¿En qué actividad trabajas?',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 16),
              FocusCategoryPicker(
                label: 'Categoría',
                categories: categories,
                value: _categoryId,
                onChanged: (value) => setState(() => _categoryId = value),
              ),
              const SizedBox(height: 16),
              FocusCommentField(
                controller: _note,
                label: 'Comentario',
                hint: '¿En qué vas a trabajar?',
              ),
              FocusRecentComments(
                comments: widget.suggestions,
                onSelected: (comment) => _note.text = comment,
              ),
              const SizedBox(height: 8),
              const Divider(),
              const SizedBox(height: 4),
              Semantics(
                header: true,
                child: Text(
                  'Tareas',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          );
        }
        final task = widget.tasks[index - 1];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const ExcludeSemantics(child: Icon(Icons.task_alt)),
          title: Text(task.title),
          onTap: () {
            final note = _note.text.trim();
            Navigator.of(context).pop((
              taskId: task.id,
              categoryId: _categoryId,
              note: note.isEmpty ? null : note,
            ));
          },
        );
      },
    );
  }
}

class _EntryTile extends ConsumerWidget {
  const _EntryTile({required this.entry});

  final TimeEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentNotes =
        (ref.watch(recentEntriesProvider).valueOrNull ?? const <TimeEntry>[])
            .where((item) => item.note?.trim().isNotEmpty ?? false)
            .map((item) => item.note!.trim())
            .toSet()
            .take(8)
            .toList();
    final categoryName = entry.categoryId == null
        ? null
        : ref
              .watch(globalCategoriesProvider)
              .valueOrNull
              ?.where((category) => category.id == entry.categoryId)
              .firstOrNull
              ?.name;
    final taskNameAsync = entry.taskId == null
        ? null
        : ref.watch(projectNameForTaskProvider2(entry.taskId!));
    final theme = Theme.of(context);
    final duration = entry.durationMinutes;

    return Card(
      child: ListTile(
        leading: Icon(
          Icons.play_circle_outline,
          color: theme.colorScheme.primary,
        ),
        title: Text(
          categoryName ?? taskNameAsync?.valueOrNull ?? 'Sin categoría',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${formatDate(entry.start)} · ${formatTimeOfDay(entry.start)}–${entry.end == null ? '…' : formatTimeOfDay(entry.end!)}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (entry.note?.isNotEmpty ?? false)
              const Icon(Icons.sticky_note_2_outlined, size: 17),
            Text(
              duration == null ? '—' : formatMinutes(duration),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            IconButton(
              tooltip: entry.note?.isNotEmpty == true
                  ? 'Editar comentario'
                  : 'Añadir comentario',
              icon: const Icon(Icons.edit_note_outlined),
              onPressed: () => _editNote(context, ref, recentNotes),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editNote(
    BuildContext context,
    WidgetRef ref,
    List<String> suggestions,
  ) async {
    final repository = ref.read(timeEntryRepositoryProvider);
    await showDialog<void>(
      context: context,
      builder: (_) => _EntryCommentDialog(
        initialNote: entry.note ?? '',
        suggestions: suggestions,
        onSave: (note) => repository.updateEntry(
          entry.id,
          TimeEntriesCompanion(note: Value(note)),
        ),
      ),
    );
  }
}

class _EntryCommentDialog extends StatefulWidget {
  const _EntryCommentDialog({
    required this.initialNote,
    required this.suggestions,
    required this.onSave,
  });

  final String initialNote;
  final List<String> suggestions;
  final Future<void> Function(String) onSave;

  @override
  State<_EntryCommentDialog> createState() => _EntryCommentDialogState();
}

class _EntryCommentDialogState extends State<_EntryCommentDialog> {
  late final _note = TextEditingController(text: widget.initialNote);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Comentario del registro'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FocusCommentField(
          controller: _note,
          label: 'Comentario',
          hint: '¿En qué trabajaste?',
          autofocus: true,
        ),
        FocusRecentComments(
          comments: widget.suggestions,
          onSelected: (comment) => _note.text = comment,
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () async {
          await widget.onSave(_note.text.trim());
          if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.pop(context);
          }
        },
        child: const Text('Guardar'),
      ),
    ],
  );
}

final recentEntriesProvider = StreamProvider<List<TimeEntry>>(
  (ref) => ref.watch(timeEntryRepositoryProvider).watchAll(limit: 50),
);

final categoryTimeGoalsProvider = StreamProvider<List<CategoryTimeGoal>>(
  (ref) => ref.watch(categoryTimeGoalRepositoryProvider).watchAll(),
);

final categoryMinutesTodayProvider = FutureProvider.family<int, String>(
  (ref, categoryId) =>
      ref.watch(categoryTimeGoalRepositoryProvider).minutesToday(categoryId),
);

final projectNameForTaskProvider2 = FutureProvider.family<String?, String>((
  ref,
  taskId,
) async {
  final task = await ref.watch(taskRepositoryProvider).getById(taskId);
  if (task == null || task.projectId == null) return null;
  final project = await ref
      .watch(projectRepositoryProvider)
      .getById(task.projectId!);
  return project?.name ?? task.title;
});
