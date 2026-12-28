import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/wakelock.dart';

import '../../../app/providers.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/local/database.dart';
import '../../../shared/widgets.dart';
import '../../../shared/module_tabs.dart';
import '../../planning/tasks/task_providers.dart';
import '../focus_entry_fields.dart';
import '../tracking/tracking_screen.dart';
import 'pomodoro_timer.dart';

class PomodoroModuleScreen extends StatelessWidget {
  const PomodoroModuleScreen({super.key});

  @override
  Widget build(BuildContext context) => const ModuleTabHost(
    title: 'Foco',
    tabs: [
      (label: 'Foco', icon: Icons.center_focus_strong, body: PomodoroView()),
      (label: 'Registros', icon: Icons.timelapse, body: TrackingView()),
    ],
  );
}

class PomodoroView extends ConsumerStatefulWidget {
  const PomodoroView({super.key});

  @override
  ConsumerState<PomodoroView> createState() => _PomodoroViewState();
}

class _PomodoroViewState extends ConsumerState<PomodoroView> {
  final _sessionNote = TextEditingController();
  List<_SavedComment> _savedComments = [];

  @override
  void initState() {
    super.initState();
    setWakelock(true);
    _loadSavedComments();
  }

  @override
  void dispose() {
    _sessionNote.dispose();
    setWakelock(false);
    super.dispose();
  }

  Future<void> _loadSavedComments() async {
    final raw = await ref
        .read(databaseProvider)
        .getSetting('pomodoro_saved_comments');
    if (!mounted || raw == null) return;
    try {
      final values = (jsonDecode(raw) as List).map((value) {
        if (value is String) return (text: value, categoryId: null);
        if (value is Map) {
          final text = value['text'];
          if (text is String) {
            return (text: text, categoryId: value['categoryId'] as String?);
          }
        }
        return null;
      }).whereType<_SavedComment>();
      setState(() {
        _savedComments = [
          for (final comment in values)
            if (comment.text.trim().isNotEmpty) comment,
        ];
      });
    } on Object {
      // Ignore malformed comment preferences.
    }
  }

  Future<void> _saveComments() async {
    await ref
        .read(databaseProvider)
        .setSetting(
          'pomodoro_saved_comments',
          jsonEncode([
            for (final comment in _savedComments)
              {'text': comment.text, 'categoryId': comment.categoryId},
          ]),
        );
  }

  Future<void> _saveCurrentComment(String? categoryId) async {
    final comment = _sessionNote.text.trim();
    if (comment.isEmpty) return;
    setState(() {
      _savedComments = [
        (text: comment, categoryId: categoryId),
        ..._savedComments.where(
          (saved) => saved.text != comment || saved.categoryId != categoryId,
        ),
      ];
    });
    await _saveComments();
  }

  Future<void> _deleteComment(_SavedComment comment) async {
    setState(() => _savedComments.remove(comment));
    await _saveComments();
  }

  void _selectComment(_SavedComment comment, PomodoroController controller) {
    final categories =
        ref.read(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    final categoryId = categories.any((item) => item.id == comment.categoryId)
        ? comment.categoryId
        : null;
    _sessionNote.text = comment.text;
    controller.setCategory(categoryId);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(pomodoroControllerProvider.notifier);
    final state = ref.watch(pomodoroControllerProvider);
    ref.listen(preferredFocusModeProvider, (_, mode) {
      if (!ref.read(pomodoroControllerProvider).isRunning) {
        controller.setMode(mode);
      }
    });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              icon: const Icon(Icons.fullscreen),
              tooltip: 'Pantalla de foco',
              onPressed: () => _openFullscreen(context),
            ),
            IconButton(
              icon: const Icon(Icons.tune),
              tooltip: 'Configuración',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (context) => SafeArea(
                  child: SizedBox(
                    height: MediaQuery.sizeOf(context).height * .8,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: _ConfigCard(controller: controller),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Explicación de los modos',
              icon: const Icon(Icons.help_outline),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Modos de trabajo'),
                  content: const Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ModeExplanation(
                        title: 'Libre',
                        description:
                            'Inicia y detén el temporizador cuando quieras, sin ciclos ni cuenta regresiva.',
                      ),
                      _ModeExplanation(
                        title: 'Pomodoro',
                        description:
                            'Alterna periodos de foco con descansos cortos y largos.',
                      ),
                      _ModeExplanation(
                        title: 'Deep Work',
                        description:
                            'Mantén una sesión de foco con cuenta regresiva, sin descansos automáticos.',
                      ),
                      _ModeExplanation(
                        title: 'Flow',
                        description:
                            'Trabaja a tu ritmo y toma un descanso proporcional al tiempo de foco.',
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Entendido'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                      ),
                      child: Center(
                        child: SegmentedButton<FocusMode>(
                          segments: const [
                            ButtonSegment(
                              value: FocusMode.free,
                              icon: Icon(Icons.timer_outlined),
                              label: Text('Libre'),
                            ),
                            ButtonSegment(
                              value: FocusMode.pomodoro,
                              icon: Icon(Icons.hourglass_top),
                              label: Text('Pomodoro'),
                            ),
                            ButtonSegment(
                              value: FocusMode.deepWork,
                              icon: Icon(Icons.do_not_disturb_on_outlined),
                              label: Text('Deep Work'),
                            ),
                            ButtonSegment(
                              value: FocusMode.flowmodoro,
                              icon: Icon(Icons.waves),
                              label: Text('Flow'),
                            ),
                          ],
                          selected: {state.mode},
                          onSelectionChanged: state.isRunning
                              ? null
                              : (selection) {
                                  final mode = selection.first;
                                  controller.setMode(mode);
                                  ref
                                      .read(preferredFocusModeProvider.notifier)
                                      .set(mode);
                                },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _TimerCard(
          state: state,
          controller: controller,
          readNote: () {
            final note = _sessionNote.text.trim();
            return note.isEmpty ? null : note;
          },
        ),
        const SizedBox(height: 16),
        _CategorySelector(state: state, controller: controller),
        const SizedBox(height: 16),
        _SessionComments(
          note: _sessionNote,
          saved: _savedComments,
          isRunning: state.isRunning,
          onSave: () => _saveCurrentComment(state.categoryId),
          onSelect: (comment) => _selectComment(comment, controller),
          onDelete: _deleteComment,
        ),
        const SizedBox(height: 8),
        _TaskSelector(state: state, controller: controller),
        const SizedBox(height: 16),
        _StatsToday(),
        const SizedBox(height: 96),
      ],
    );
  }

  void _openFullscreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const _FocusFullscreen(),
      ),
    );
  }
}

class _ModeExplanation extends StatelessWidget {
  const _ModeExplanation({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        Text(description),
      ],
    ),
  );
}

class _TimerCard extends StatelessWidget {
  const _TimerCard({
    required this.state,
    required this.controller,
    required this.readNote,
  });

  final PomodoroState state;
  final PomodoroController controller;
  final String? Function() readNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phase = state.phase;
    final phaseLabel = state.mode == FocusMode.free
        ? 'Tiempo libre'
        : state.mode == FocusMode.flowmodoro
        ? phase == PomodoroPhase.focus
              ? 'En flujo'
              : 'Descanso'
        : switch (phase) {
            PomodoroPhase.focus => 'Foco',
            PomodoroPhase.shortBreak => 'Descanso corto',
            PomodoroPhase.longBreak => 'Descanso largo',
          };
    final color = phase == PomodoroPhase.focus
        ? theme.colorScheme.primary
        : Colors.teal;
    final total = state.totalSeconds;
    final progress = total == 0 ? 0.0 : (total - state.timeLeftSeconds) / total;
    final clockText = state.mode.isTimed || phase != PomodoroPhase.focus
        ? _formatSeconds(state.timeLeftSeconds)
        : _formatSeconds(state.elapsedSeconds);

    return Card(
      color: color.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              phaseLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 200,
                    height: 200,
                    child: CircularProgressIndicator(
                      value: total == 0 ? 0 : progress,
                      strokeWidth: 10,
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.15),
                    ),
                  ),
                  Text(
                    clockText,
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (
                  var i = 0;
                  i < controller.config.cyclesBeforeLongBreak;
                  i++
                )
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(
                      i <
                              state.cycleCount %
                                  controller.config.cyclesBeforeLongBreak
                          ? Icons.circle
                          : Icons.circle_outlined,
                      size: 12,
                      color:
                          i <
                              state.cycleCount %
                                  controller.config.cyclesBeforeLongBreak
                          ? color
                          : theme.colorScheme.outline,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                if (!state.isRunning &&
                    state.timeLeftSeconds < state.totalSeconds) ...[
                  FilledButton.icon(
                    onPressed: () {
                      controller.setEntryNote(readNote());
                      controller.resume();
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Continuar'),
                  ),
                ] else if (state.isRunning) ...[
                  FilledButton.icon(
                    onPressed: controller.pause,
                    icon: const Icon(Icons.pause),
                    label: const Text('Pausar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: controller.stop,
                    icon: const Icon(Icons.stop),
                    label: Text(
                      state.mode == FocusMode.flowmodoro &&
                              phase == PomodoroPhase.focus
                          ? 'Terminar foco'
                          : 'Detener',
                    ),
                  ),
                ] else ...[
                  FilledButton.icon(
                    onPressed: () async {
                      final note = readNote();
                      if (state.categoryId == null && note == null) {
                        final shouldStart = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Sesión sin detalles'),
                            content: const Text(
                              'No seleccionaste una categoría ni escribiste un comentario. Puedes iniciar así, pero luego será más difícil identificar esta sesión en Registros.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Volver'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Iniciar de todos modos'),
                              ),
                            ],
                          ),
                        );
                        if (shouldStart != true) return;
                      }
                      controller.setEntryNote(note);
                      controller.start();
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Iniciar'),
                  ),
                ],
                OutlinedButton.icon(
                  onPressed: controller.skip,
                  icon: const Icon(Icons.skip_next),
                  label: const Text('Saltar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatSeconds(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }
}

class _TaskSelector extends ConsumerWidget {
  const _TaskSelector({required this.state, required this.controller});

  final PomodoroState state;
  final PomodoroController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(activeTasksProvider).valueOrNull ?? const <Task>[];

    return DropdownButtonFormField<String?>(
      initialValue: state.taskId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Tarea de foco'),
      items: [
        const DropdownMenuItem(value: null, child: Text('Sin tarea')),
        for (final t in tasks)
          DropdownMenuItem(
            value: t.id,
            child: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => controller.setTask(v),
    );
  }
}

class _ConfigCard extends ConsumerWidget {
  const _ConfigCard({required this.controller});

  final PomodoroController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = controller.config;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader('Configuración'),
            const SizedBox(height: 8),
            Text(
              'Presets rápidos',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PresetChip(
                  label: '25 / 5',
                  selected:
                      config.focusMinutes == 25 &&
                      config.shortBreakMinutes == 5,
                  onTap: () => _setPreset(
                    controller,
                    config,
                    focus: 25,
                    shortBreak: 5,
                    longBreak: 15,
                  ),
                ),
                _PresetChip(
                  label: '50 / 10',
                  selected:
                      config.focusMinutes == 50 &&
                      config.shortBreakMinutes == 10,
                  onTap: () => _setPreset(
                    controller,
                    config,
                    focus: 50,
                    shortBreak: 10,
                    longBreak: 20,
                  ),
                ),
                _PresetChip(
                  label: '90 / 20',
                  selected:
                      config.focusMinutes == 90 &&
                      config.shortBreakMinutes == 20,
                  onTap: () => _setPreset(
                    controller,
                    config,
                    focus: 90,
                    shortBreak: 20,
                    longBreak: 30,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _StepperRow(
              label: 'Foco (min)',
              value: config.focusMinutes,
              min: 5,
              max: 120,
              step: 5,
              onChange: (v) => controller.updateConfig(
                PomodoroConfig(
                  focusMinutes: v,
                  shortBreakMinutes: config.shortBreakMinutes,
                  longBreakMinutes: config.longBreakMinutes,
                  cyclesBeforeLongBreak: config.cyclesBeforeLongBreak,
                ),
              ),
            ),
            _StepperRow(
              label: 'Descanso corto (min)',
              value: config.shortBreakMinutes,
              min: 1,
              max: 30,
              step: 1,
              onChange: (v) => controller.updateConfig(
                PomodoroConfig(
                  focusMinutes: config.focusMinutes,
                  shortBreakMinutes: v,
                  longBreakMinutes: config.longBreakMinutes,
                  cyclesBeforeLongBreak: config.cyclesBeforeLongBreak,
                ),
              ),
            ),
            _StepperRow(
              label: 'Descanso largo (min)',
              value: config.longBreakMinutes,
              min: 5,
              max: 60,
              step: 5,
              onChange: (v) => controller.updateConfig(
                PomodoroConfig(
                  focusMinutes: config.focusMinutes,
                  shortBreakMinutes: config.shortBreakMinutes,
                  longBreakMinutes: v,
                  cyclesBeforeLongBreak: config.cyclesBeforeLongBreak,
                ),
              ),
            ),
            _StepperRow(
              label: 'Ciclos antes de descanso largo',
              value: config.cyclesBeforeLongBreak,
              min: 2,
              max: 8,
              step: 1,
              onChange: (v) => controller.updateConfig(
                PomodoroConfig(
                  focusMinutes: config.focusMinutes,
                  shortBreakMinutes: config.shortBreakMinutes,
                  longBreakMinutes: config.longBreakMinutes,
                  cyclesBeforeLongBreak: v,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _setPreset(
    PomodoroController controller,
    PomodoroConfig config, {
    required int focus,
    required int shortBreak,
    required int longBreak,
  }) {
    controller.updateConfig(
      PomodoroConfig(
        focusMinutes: focus,
        shortBreakMinutes: shortBreak,
        longBreakMinutes: longBreak,
        cyclesBeforeLongBreak: config.cyclesBeforeLongBreak,
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _CategorySelector extends ConsumerWidget {
  const _CategorySelector({required this.state, required this.controller});
  final PomodoroState state;
  final PomodoroController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    return FocusCategoryPicker(
      label: 'Actividad',
      categories: categories,
      value: state.categoryId,
      onChanged: controller.setCategory,
    );
  }
}

typedef _SavedComment = ({String text, String? categoryId});

class _SessionComments extends ConsumerWidget {
  const _SessionComments({
    required this.note,
    required this.saved,
    required this.isRunning,
    required this.onSave,
    required this.onSelect,
    required this.onDelete,
  });

  final TextEditingController note;
  final List<_SavedComment> saved;
  final bool isRunning;
  final VoidCallback onSave;
  final ValueChanged<_SavedComment> onSelect;
  final ValueChanged<_SavedComment> onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categories =
        ref.watch(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FocusCommentField(
          controller: note,
          label: 'Comentario de la sesión',
          hint: '¿En qué vas a trabajar?',
          enabled: !isRunning,
        ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: note,
            builder: (context, value, _) => TextButton.icon(
              onPressed: isRunning || value.text.trim().isEmpty ? null : onSave,
              icon: const ExcludeSemantics(
                child: Icon(Icons.bookmark_add_outlined),
              ),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              label: const Text('Guardar para reutilizar'),
            ),
          ),
        ),
        const Divider(),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(
            'Comentarios guardados',
            style: theme.textTheme.titleSmall,
          ),
          subtitle: Text(switch (saved.length) {
            0 => 'Reutiliza un comentario y su categoría',
            1 => '1 comentario',
            final count => '$count comentarios',
          }),
          children: [
            if (saved.isEmpty)
              const Padding(
                padding: EdgeInsetsDirectional.only(bottom: 12),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('Aún no hay comentarios guardados.'),
                ),
              ),
            for (final comment in saved)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(comment.text),
                subtitle: Text(
                  categories
                          .where(
                            (category) => category.id == comment.categoryId,
                          )
                          .firstOrNull
                          ?.name ??
                      'Sin categoría',
                ),
                onTap: isRunning ? null : () => onSelect(comment),
                trailing: IconButton(
                  tooltip: 'Eliminar comentario guardado',
                  icon: ExcludeSemantics(
                    child: Icon(
                      Icons.delete_outline,
                      color: theme.colorScheme.error,
                    ),
                  ),
                  onPressed: () => onDelete(comment),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChange,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value > min ? () => onChange(value - step) : null,
        ),
        SizedBox(width: 36, child: Text('$value', textAlign: TextAlign.center)),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value < max ? () => onChange(value + step) : null,
        ),
      ],
    );
  }
}

class _StatsToday extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final bounds = (start: startOfDay(now), end: endOfDay(now));
    final doneAsync = ref.watch(pomodorosDoneBetweenProvider(bounds));
    final minutesAsync = ref.watch(pomodoroFocusMinutesProvider(bounds));

    return Row(
      children: [
        Expanded(
          child: StatTile(
            label: 'Pomodoros hoy',
            value: '${doneAsync.valueOrNull ?? 0}',
            icon: Icons.timer,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile(
            label: 'Focus hoy',
            value: formatMinutes(minutesAsync.valueOrNull ?? 0),
            icon: Icons.center_focus_strong,
          ),
        ),
      ],
    );
  }
}

class _FocusFullscreen extends ConsumerStatefulWidget {
  const _FocusFullscreen();

  @override
  ConsumerState<_FocusFullscreen> createState() => _FocusFullscreenState();
}

class _FocusFullscreenState extends ConsumerState<_FocusFullscreen> {
  @override
  void initState() {
    super.initState();
    setWakelock(true);
  }

  @override
  void dispose() {
    setWakelock(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pomodoroControllerProvider);
    final controller = ref.watch(pomodoroControllerProvider.notifier);
    final theme = Theme.of(context);
    final isFocus = state.phase == PomodoroPhase.focus;
    final color = isFocus ? theme.colorScheme.primary : Colors.teal;

    return Scaffold(
      backgroundColor: color.withValues(alpha: 0.06),
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.close_fullscreen),
                tooltip: 'Salir',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isFocus ? 'FOCUS' : 'DESCANSO',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _fmt(state.timeLeftSeconds),
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      state.taskId == null
                          ? ''
                          : ref
                                    .watch(taskByIdProvider(state.taskId!))
                                    .valueOrNull
                                    ?.title ??
                                '',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (state.isRunning)
                    FilledButton.icon(
                      onPressed: controller.pause,
                      icon: const Icon(Icons.pause),
                      label: const Text('Pausar'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: controller.resume,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Continuar'),
                    ),
                  OutlinedButton.icon(
                    onPressed: controller.stop,
                    icon: const Icon(Icons.stop),
                    label: const Text('Detener'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }
}
