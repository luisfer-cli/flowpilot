import 'dart:convert';
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/utils/id.dart';
import '../../../data/local/database.dart';
import '../../../shared/widgets.dart';

class RoutinesView extends ConsumerStatefulWidget {
  const RoutinesView({super.key});

  @override
  ConsumerState<RoutinesView> createState() => _RoutinesViewState();
}

class _RoutinesViewState extends ConsumerState<RoutinesView> {
  @override
  Widget build(BuildContext context) {
    final routinesAsync = ref.watch(routinesProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Nueva rutina',
            onPressed: () => _addRoutine(context, ref),
          ),
        ),
        routinesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.error_outline,
            title: 'Error',
            subtitle: '$e',
          ),
          data: (routines) => routines.isEmpty
              ? const EmptyState(
                  icon: Icons.playlist_add_check,
                  title: 'Sin rutinas',
                  subtitle: 'Crea rutinas como "Mañana" o "Noche"',
                )
              : Column(
                  children: [
                    for (final r in routines)
                      _RoutineCard(
                        routine: r,
                        onEdit: () => _addRoutine(context, ref, r),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _addRoutine(
    BuildContext context,
    WidgetRef ref, [
    Routine? routine,
  ]) async {
    final nameCtrl = TextEditingController(text: routine?.name ?? '');
    var timeOfDayMinutes = routine?.timeOfDayMinutes ?? 8 * 60;
    var endTimeMinutes = routine?.endTimeMinutes ?? 9 * 60;
    String? categoryId = routine?.categoryId;
    final days = routine?.daysOfWeekJson == null
        ? <int>{1, 2, 3, 4, 5}
        : (jsonDecode(routine!.daysOfWeekJson!) as List)
              .whereType<num>()
              .map((day) => day.toInt())
              .toSet();
    final categories =
        ref.read(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            routine == null ? 'Nueva rutina programada' : 'Editar rutina',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Ej: Rutina de mañana',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(child: Text('Hora de inicio')),
                  TextButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: timeOfDayMinutes ~/ 60,
                          minute: timeOfDayMinutes % 60,
                        ),
                      );
                      if (picked != null) {
                        setDialogState(
                          () => timeOfDayMinutes =
                              picked.hour * 60 + picked.minute,
                        );
                      }
                    },
                    child: Text(
                      '${(timeOfDayMinutes ~/ 60).toString().padLeft(2, '0')}:${(timeOfDayMinutes % 60).toString().padLeft(2, '0')}',
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Expanded(child: Text('Hora de término')),
                  TextButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: endTimeMinutes ~/ 60,
                          minute: endTimeMinutes % 60,
                        ),
                      );
                      if (picked != null) {
                        setDialogState(
                          () =>
                              endTimeMinutes = picked.hour * 60 + picked.minute,
                        );
                      }
                    },
                    child: Text(
                      '${(endTimeMinutes ~/ 60).toString().padLeft(2, '0')}:${(endTimeMinutes % 60).toString().padLeft(2, '0')}',
                    ),
                  ),
                ],
              ),
              DropdownButtonFormField<String?>(
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Sin categoría'),
                  ),
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: (value) => setDialogState(() => categoryId = value),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Días',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              Wrap(
                spacing: 4,
                children: [
                  for (var day = 1; day <= 7; day++)
                    FilterChip(
                      label: Text(
                        const ['L', 'M', 'X', 'J', 'V', 'S', 'D'][day - 1],
                      ),
                      selected: days.contains(day),
                      onSelected: (selected) => setDialogState(
                        () => selected ? days.add(day) : days.remove(day),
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
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty &&
                    endTimeMinutes > timeOfDayMinutes) {
                  final values = RoutinesCompanion(
                    name: Value(nameCtrl.text.trim()),
                    timeOfDayMinutes: Value(timeOfDayMinutes),
                    endTimeMinutes: Value(endTimeMinutes),
                    daysOfWeekJson: Value(jsonEncode(days.toList())),
                    categoryId: Value(categoryId),
                  );
                  if (routine == null) {
                    ref
                        .read(routineRepositoryProvider)
                        .insert(
                          RoutinesCompanion.insert(
                            id: generateId(),
                            name: nameCtrl.text.trim(),
                            timeOfDayMinutes: Value(timeOfDayMinutes),
                            endTimeMinutes: Value(endTimeMinutes),
                            daysOfWeekJson: Value(jsonEncode(days.toList())),
                            categoryId: Value(categoryId),
                          ),
                        );
                  } else {
                    ref
                        .read(routineRepositoryProvider)
                        .update(routine.id, values);
                  }
                }
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutineCard extends ConsumerStatefulWidget {
  const _RoutineCard({required this.routine, required this.onEdit});

  final Routine routine;
  final VoidCallback onEdit;

  @override
  ConsumerState<_RoutineCard> createState() => _RoutineCardState();
}

class _RoutineCardState extends ConsumerState<_RoutineCard> {
  final _stepCtrl = TextEditingController();
  final _stepMinutesCtrl = TextEditingController();
  bool _expanded = false;
  late List<_RoutineStep> _steps;
  Timer? _stepTimer;
  int? _activeStep;
  int _secondsLeft = 0;
  bool _timerRunning = false;

  @override
  void initState() {
    super.initState();
    _steps = _parseSteps(widget.routine.stepsJson);
  }

  List<_RoutineStep> _parseSteps(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      return (jsonDecode(json) as List).map((item) {
        if (item is Map) {
          return _RoutineStep(
            title: item['title']?.toString() ?? '',
            durationMinutes: (item['durationMinutes'] as num?)?.toInt(),
          );
        }
        // Preserve routines created before steps had optional durations.
        return _RoutineStep(title: item.toString());
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveSteps() async {
    await ref
        .read(routineRepositoryProvider)
        .update(
          widget.routine.id,
          RoutinesCompanion(
            stepsJson: Value(
              jsonEncode(
                _steps
                    .map(
                      (step) => {
                        'title': step.title,
                        'durationMinutes': step.durationMinutes,
                      },
                    )
                    .toList(),
              ),
            ),
          ),
        );
  }

  Future<void> _addStep() async {
    final text = _stepCtrl.text.trim();
    if (text.isEmpty) return;
    final minutes = int.tryParse(_stepMinutesCtrl.text.trim());
    if (_stepMinutesCtrl.text.trim().isNotEmpty &&
        (minutes == null || minutes <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El tiempo debe ser mayor que cero.')),
      );
      return;
    }
    setState(() {
      _steps.add(_RoutineStep(title: text, durationMinutes: minutes));
      _stepCtrl.clear();
      _stepMinutesCtrl.clear();
    });
    await _saveSteps();
  }

  Future<void> _removeStep(int i) async {
    if (_activeStep == i) _stopTimer();
    setState(() => _steps.removeAt(i));
    await _saveSteps();
  }

  Future<void> _editStep(int index) async {
    final current = _steps[index];
    final title = TextEditingController(text: current.title);
    final minutes = TextEditingController(
      text: current.durationMinutes?.toString() ?? '',
    );
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar paso'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Paso'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: minutes,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Tiempo aproximado (minutos)',
                hintText: 'Opcional',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    final updatedTitle = title.text.trim();
    final updatedMinutes = int.tryParse(minutes.text.trim());
    final hasMinutes = minutes.text.trim().isNotEmpty;
    title.dispose();
    minutes.dispose();
    if (save != true || updatedTitle.isEmpty) return;
    if (hasMinutes && (updatedMinutes == null || updatedMinutes <= 0)) {
      return;
    }
    setState(() {
      _steps[index] = _RoutineStep(
        title: updatedTitle,
        durationMinutes: updatedMinutes,
      );
    });
    await _saveSteps();
  }

  void _toggleStepTimer(int index) {
    if (_activeStep == index && _timerRunning) {
      _stepTimer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }
    if (_activeStep != index) {
      _stepTimer?.cancel();
      setState(() {
        _activeStep = index;
        _secondsLeft = (_steps[index].durationMinutes ?? 0) * 60;
        _timerRunning = true;
      });
    } else {
      setState(() => _timerRunning = true);
    }
    _stepTimer?.cancel();
    _stepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _secondsLeft = 0;
          _timerRunning = false;
        });
        return;
      }
      setState(() => _secondsLeft--);
    });
  }

  void _stopTimer() {
    _stepTimer?.cancel();
    _stepTimer = null;
    _activeStep = null;
    _timerRunning = false;
    _secondsLeft = 0;
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _stepCtrl.dispose();
    _stepMinutesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completedToday =
        ref
            .watch(routineCompletedTodayProvider(widget.routine.id))
            .valueOrNull ??
        false;
    final weekAsync = ref.watch(
      routineCompletionWeekProvider(widget.routine.id),
    );
    final streakAsync = ref.watch(routineStreakProvider(widget.routine.id));
    final isScheduled = widget.routine.daysOfWeekJson != null;
    final completionColor = completedToday
        ? theme.colorScheme.primary
        : theme.colorScheme.outlineVariant;
    return Card(
      color: completedToday
          ? theme.colorScheme.primaryContainer.withValues(alpha: .52)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.routine.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      streakAsync.when(
                        loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
                        data: (streak) => _RoutineStreak(
                          days: streak,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (completedToday)
                  Icon(
                    Icons.check_circle_rounded,
                    color: theme.colorScheme.primary,
                    size: 21,
                  ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Editar rutina',
                  onPressed: widget.onEdit,
                ),
                IconButton(
                  icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                  tooltip: _expanded ? 'Contraer rutina' : 'Expandir rutina',
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Eliminar rutina',
                  onPressed: () => ref
                      .read(routineRepositoryProvider)
                      .delete(widget.routine.id),
                ),
              ],
            ),
            if (!_expanded && _steps.isNotEmpty)
              Text(
                '${_steps.length} paso(s) · ${_steps.fold<int>(0, (total, step) => total + (step.durationMinutes ?? 0))} min aprox.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Completada hoy'),
              value: completedToday,
              onChanged: (value) async {
                await ref
                    .read(routineRepositoryProvider)
                    .toggleCompletion(widget.routine.id, DateTime.now());
                ref.invalidate(routineStreakProvider(widget.routine.id));
              },
            ),
            if (!_expanded && isScheduled) ...[
              const SizedBox(height: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: completedToday ? 1 : 0,
                  minHeight: 5,
                  backgroundColor: completionColor.withValues(alpha: .14),
                  valueColor: AlwaysStoppedAnimation(completionColor),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Programada · ${_formatTime(widget.routine.timeOfDayMinutes)}–${_formatTime(widget.routine.endTimeMinutes)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: completedToday
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              weekAsync.when(
                loading: () => const SizedBox(
                  height: 28,
                  child: LinearProgressIndicator(minHeight: 3),
                ),
                error: (_, _) => const SizedBox.shrink(),
                data: (days) => _RoutineWeekStrip(days: days),
              ),
            ],
            if (_expanded) ...[
              const Divider(height: 1),
              const SizedBox(height: 4),
              for (var i = 0; i < _steps.length; i++)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Text('${i + 1}.', style: theme.textTheme.bodyMedium),
                  title: Text(_steps[i].title),
                  subtitle: _activeStep == i
                      ? Text(
                          'Restante: ${(_secondsLeft ~/ 60).toString().padLeft(2, '0')}:${(_secondsLeft % 60).toString().padLeft(2, '0')}',
                        )
                      : _steps[i].durationMinutes == null
                      ? null
                      : Text('Aprox. ${_steps[i].durationMinutes} min'),
                  trailing: Wrap(
                    spacing: 0,
                    children: [
                      if (_steps[i].durationMinutes != null)
                        IconButton(
                          tooltip: _timerRunning && _activeStep == i
                              ? 'Pausar temporizador'
                              : 'Iniciar temporizador',
                          icon: Icon(
                            _timerRunning && _activeStep == i
                                ? Icons.pause_circle_outline
                                : Icons.play_circle_outline,
                          ),
                          onPressed: () => _toggleStepTimer(i),
                        ),
                      IconButton(
                        tooltip: 'Editar paso',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _editStep(i),
                      ),
                      IconButton(
                        tooltip: 'Eliminar paso',
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => _removeStep(i),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _stepCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Añadir paso…',
                        isDense: true,
                      ),
                      onSubmitted: (_) => _addStep(),
                    ),
                  ),
                  SizedBox(
                    width: 90,
                    child: TextField(
                      controller: _stepMinutesCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Min',
                        isDense: true,
                      ),
                      onSubmitted: (_) => _addStep(),
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.add), onPressed: _addStep),
                ],
              ),
              Text(
                'El tiempo es opcional y aproximado.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatTime(int? minutes) {
    final value = minutes ?? 0;
    return '${(value ~/ 60).toString().padLeft(2, '0')}:${(value % 60).toString().padLeft(2, '0')}';
  }
}

class _RoutineStep {
  const _RoutineStep({required this.title, this.durationMinutes});

  final String title;
  final int? durationMinutes;
}

class _RoutineWeekStrip extends StatelessWidget {
  const _RoutineWeekStrip({required this.days});

  final List<bool> days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const labels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < days.length; i++)
          Column(
            children: [
              Text(
                labels[(DateTime.now().weekday - days.length + i + 7) % 7],
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: days[i]
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: days[i]
                    ? Icon(
                        Icons.check,
                        size: 14,
                        color: theme.colorScheme.onPrimary,
                      )
                    : null,
              ),
            ],
          ),
      ],
    );
  }
}

class _RoutineStreak extends StatelessWidget {
  const _RoutineStreak({required this.days, required this.color});

  final int days;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_fire_department_rounded, size: 15, color: color),
          const SizedBox(width: 4),
          Text(
            days == 0 ? 'Sin racha' : 'Racha de $days días',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

final routineCompletedTodayProvider = StreamProvider.family<bool, String>((
  ref,
  routineId,
) {
  return ref
      .watch(routineRepositoryProvider)
      .watchCompletion(routineId, DateTime.now());
});

final routineCompletionWeekProvider = FutureProvider.family<List<bool>, String>(
  (ref, routineId) async {
    final repository = ref.watch(routineRepositoryProvider);
    final today = DateTime.now();
    return [
      for (var offset = 6; offset >= 0; offset--)
        await repository.isCompletedOn(
          routineId,
          DateTime(today.year, today.month, today.day - offset),
        ),
    ];
  },
);

final routineStreakProvider = FutureProvider.family<int, String>((
  ref,
  routineId,
) {
  return ref.watch(routineRepositoryProvider).streak(routineId);
});

final routinesProvider = StreamProvider<List<Routine>>(
  (ref) => ref.watch(routineRepositoryProvider).watchAll(),
);
