import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/utils/id.dart';
import '../../../data/local/database.dart';
import '../../../shared/widgets.dart';

class SchedulesView extends ConsumerWidget {
  const SchedulesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedules = ref.watch(scheduleTemplatesProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ModuleHeader(
          title: 'Horarios',
          action: IconButton(
            tooltip: 'Nuevo horario',
            icon: const Icon(Icons.add),
            onPressed: () => _createSchedule(context, ref),
          ),
        ),
        const SizedBox(height: 12),
        schedules.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text('$error'),
          data: (items) => items.isEmpty
              ? const EmptyState(
                  icon: Icons.calendar_view_week,
                  title: 'Sin horarios',
                  subtitle: 'Crea uno para organizar tus cursos o actividades',
                )
              : Column(
                  children: [
                    for (final item in items) _ScheduleCard(template: item),
                  ],
                ),
        ),
        const SizedBox(height: 96),
      ],
    );
  }

  Future<void> _createSchedule(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    String? categoryId;
    final categories =
        ref.read(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Nuevo horario'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Ej: Universidad'),
              ),
              const SizedBox(height: 12),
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
                onChanged: (value) => setState(() => categoryId = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isNotEmpty) {
                  await ref
                      .read(scheduleRepositoryProvider)
                      .insertTemplate(
                        ScheduleTemplatesCompanion.insert(
                          id: generateId(),
                          name: name.text.trim(),
                          categoryId: Value(categoryId),
                          active: const Value(true),
                        ),
                      );
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
  }
}

class _ScheduleCard extends ConsumerWidget {
  const _ScheduleCard({required this.template});
  final ScheduleTemplate template;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocks = ref.watch(scheduleBlocksProvider(template.id));
    final category = ref
        .watch(globalCategoriesProvider)
        .valueOrNull
        ?.where((c) => c.id == template.categoryId)
        .firstOrNull;
    final accent = category == null
        ? Theme.of(context).colorScheme.primary
        : Color(category.color);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _editSchedule(context, ref),
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 7, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              template.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (category != null)
                            Text(
                              category.name,
                              style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          Semantics(
                            button: true,
                            toggled: template.active,
                            label: 'Activar horario ${template.name}',
                            child: Switch(
                              value: template.active,
                              onChanged: (value) => ref
                                  .read(scheduleRepositoryProvider)
                                  .updateTemplate(
                                    template.id,
                                    ScheduleTemplatesCompanion(
                                      active: Value(value),
                                    ),
                                  ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Más opciones',
                            onSelected: (action) async {
                              if (action == 'view') {
                                _viewSchedule(context);
                              } else if (action == 'delete') {
                                await ref
                                    .read(scheduleRepositoryProvider)
                                    .deleteTemplate(template.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'view',
                                child: Text('Ver horario'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Eliminar horario'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      blocks.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('$e'),
                        data: (items) => items.isEmpty
                            ? const Text('Toca para agregar cursos o bloques.')
                            : _BlockPreview(items: items, accent: accent),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editSchedule(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ScheduleEditor(template: template),
    );
  }

  void _viewSchedule(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _SchedulePreviewDialog(template: template),
    );
  }

  static String _day(int day) =>
      const ['L', 'M', 'X', 'J', 'V', 'S', 'D'][day - 1];
  static String _time(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
}

class _SchedulePreviewDialog extends ConsumerWidget {
  const _SchedulePreviewDialog({required this.template});
  final ScheduleTemplate template;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocks = ref.watch(scheduleBlocksProvider(template.id));
    final category = ref
        .watch(globalCategoriesProvider)
        .valueOrNull
        ?.where((item) => item.id == template.categoryId)
        .firstOrNull;
    final accent = category == null
        ? Theme.of(context).colorScheme.primary
        : Color(category.color);
    return Dialog(
      child: SizedBox(
        width: 980,
        height: MediaQuery.sizeOf(context).height * .82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      template.name,
                      style: Theme.of(context).textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar vista previa',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: blocks.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Center(child: Text('$error')),
                  data: (items) => items.isEmpty
                      ? const Center(
                          child: Text('Este horario no tiene bloques.'),
                        )
                      : _WeeklyScheduleGrid(items: items, accent: accent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyScheduleGrid extends StatelessWidget {
  const _WeeklyScheduleGrid({required this.items, required this.accent});

  final List<ScheduleTemplateBlock> items;
  final Color accent;

  static const _hourHeight = 56.0;
  static const _timeWidth = 58.0;
  static const _dayWidth = 112.0;
  static const _headerHeight = 42.0;
  static const _days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  Widget build(BuildContext context) {
    final earliest = items
        .map((item) => item.startMinutes)
        .reduce((a, b) => a < b ? a : b);
    final latest = items
        .map((item) => item.endMinutes)
        .reduce((a, b) => a > b ? a : b);
    final earliestHour = earliest ~/ 60;
    final latestHour = (latest + 59) ~/ 60;
    final firstHour = earliestHour < 7 ? earliestHour : 7;
    final lastHour = (latestHour > 22 ? latestHour : 22).clamp(
      firstHour + 1,
      24,
    );
    final hours = lastHour - firstHour;
    final width = _timeWidth + _dayWidth * 7;
    final height = _headerHeight + _hourHeight * hours;
    final scheme = Theme.of(context).colorScheme;

    return Scrollbar(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                Positioned(
                  left: _timeWidth,
                  right: 0,
                  top: 0,
                  height: _headerHeight,
                  child: Row(
                    children: [
                      for (final day in _days)
                        SizedBox(
                          width: _dayWidth,
                          child: Center(
                            child: Text(
                              day,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                for (var hour = firstHour; hour <= lastHour; hour++)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: _headerHeight + (hour - firstHour) * _hourHeight,
                    child: Row(
                      children: [
                        SizedBox(
                          width: _timeWidth - 6,
                          child: Text(
                            '${hour.toString().padLeft(2, '0')}:00',
                            textAlign: TextAlign.end,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Divider(
                            height: 1,
                            color: scheme.outlineVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final item in items)
                  Positioned(
                    left: _timeWidth + (item.weekday - 1) * _dayWidth + 3,
                    top:
                        _headerHeight +
                        (item.startMinutes / 60 - firstHour) * _hourHeight,
                    width: _dayWidth - 6,
                    height:
                        ((item.endMinutes - item.startMinutes) /
                                60 *
                                _hourHeight)
                            .clamp(28, height)
                            .toDouble(),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .14),
                        border: Border(
                          left: BorderSide(color: accent, width: 3),
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          Text(
                            '${_ScheduleCard._time(item.startMinutes)}–${_ScheduleCard._time(item.endMinutes)}',
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BlockPreview extends StatelessWidget {
  const _BlockPreview({required this.items, required this.accent});

  final List<ScheduleTemplateBlock> items;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final grouped = <int, List<ScheduleTemplateBlock>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.weekday, () => []).add(item);
    }
    return Column(
      children: [
        for (final entry in grouped.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    _ScheduleCard._day(entry.key),
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final item in entry.value)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            '${_ScheduleCard._time(item.startMinutes)}–${_ScheduleCard._time(item.endMinutes)}  ${item.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ScheduleEditor extends ConsumerWidget {
  const _ScheduleEditor({required this.template});
  final ScheduleTemplate template;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocks = ref.watch(scheduleBlocksProvider(template.id));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    template.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => _addBlock(context, ref),
                  icon: const Icon(Icons.add),
                  tooltip: 'Agregar curso',
                ),
              ],
            ),
            const Text('Agrega cada curso o bloque con sus días y horas.'),
            const SizedBox(height: 12),
            blocks.when(
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('$e'),
              data: (items) => items.isEmpty
                  ? const Text('Todavía no hay bloques.')
                  : ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 360),
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final block in items)
                            ListTile(
                              leading: Text(_ScheduleCard._day(block.weekday)),
                              title: Text(block.title),
                              subtitle: Text(
                                '${_ScheduleCard._time(block.startMinutes)}–${_ScheduleCard._time(block.endMinutes)}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => ref
                                    .read(scheduleRepositoryProvider)
                                    .deleteBlock(block.id),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addBlock(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController();
    final weekdays = <int>{1};
    var start = 9 * 60;
    var end = 10 * 60;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Nuevo curso o bloque'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Nombre'),
                autofocus: true,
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
                  for (var i = 1; i <= 7; i++)
                    FilterChip(
                      label: Text(_ScheduleCard._day(i)),
                      selected: weekdays.contains(i),
                      onSelected: (selected) => setState(
                        () => selected ? weekdays.add(i) : weekdays.remove(i),
                      ),
                    ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _timeButton(
                      context,
                      'Inicio',
                      start,
                      (v) => setState(() => start = v),
                    ),
                  ),
                  Expanded(
                    child: _timeButton(
                      context,
                      'Fin',
                      end,
                      (v) => setState(() => end = v),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (title.text.trim().isNotEmpty &&
                    end > start &&
                    weekdays.isNotEmpty) {
                  for (final weekday in weekdays) {
                    await ref
                        .read(scheduleRepositoryProvider)
                        .insertBlock(
                          ScheduleTemplateBlocksCompanion.insert(
                            id: generateId(),
                            templateId: template.id,
                            weekday: weekday,
                            startMinutes: start,
                            endMinutes: end,
                            title: title.text.trim(),
                          ),
                        );
                  }
                }
                if (dialog.mounted) Navigator.pop(dialog);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
  }

  Widget _timeButton(
    BuildContext context,
    String label,
    int value,
    ValueChanged<int> onChanged,
  ) => TextButton(
    onPressed: () async {
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
      );
      if (picked != null) onChanged(picked.hour * 60 + picked.minute);
    },
    child: Text('$label ${_ScheduleCard._time(value)}'),
  );
}

final scheduleTemplatesProvider = StreamProvider<List<ScheduleTemplate>>(
  (ref) => ref.watch(scheduleRepositoryProvider).watchTemplates(),
);
final scheduleBlocksProvider =
    StreamProvider.family<List<ScheduleTemplateBlock>, String>(
      (ref, id) => ref.watch(scheduleRepositoryProvider).watchBlocks(id),
    );

final scheduleBlocksForDayProvider =
    FutureProvider.family<List<ScheduleAgendaBlock>, int>((ref, weekday) async {
      final templates = await ref.watch(scheduleTemplatesProvider.future);
      final repository = ref.watch(scheduleRepositoryProvider);
      final blocks = <ScheduleAgendaBlock>[];
      for (final template in templates.where((item) => item.active)) {
        blocks.addAll(
          (await repository.blocksFor(template.id))
              .where((block) => block.weekday == weekday)
              .map(
                (block) => ScheduleAgendaBlock(
                  startMinutes: block.startMinutes,
                  endMinutes: block.endMinutes,
                  title: block.title,
                  categoryId: template.categoryId,
                ),
              ),
        );
      }
      blocks.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
      return blocks;
    });

class ScheduleAgendaBlock {
  const ScheduleAgendaBlock({
    required this.startMinutes,
    required this.endMinutes,
    required this.title,
    this.categoryId,
  });

  final int startMinutes;
  final int endMinutes;
  final String title;
  final String? categoryId;
}
