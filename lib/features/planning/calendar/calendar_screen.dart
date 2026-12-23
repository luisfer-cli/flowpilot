import 'package:drift/drift.dart' show Value;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/constants.dart';
import '../../../core/utils/id.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/local/database.dart';
import '../../../shared/widgets.dart';
import '../tasks/task_providers.dart';
import '../tasks/widgets/task_card.dart';
import '../../goals/habits/routines_screen.dart';
import 'reminders_controller.dart';
import '../schedules/schedules_screen.dart';
import '../../settings/settings_screen.dart' show appSettingsProvider;

/// Screen showing the calendar: day view (time blocking grid), week agenda
/// and month view.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

enum _CalView { day, week, month }

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _selectedDate = DateTime.now();
  _CalView _view = _CalView.day;
  DateTime _focusedMonth = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(formatFullDate(_selectedDate)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_task),
            tooltip: 'Nueva tarea',
            onPressed: () => goToTaskEdit(context),
          ),
          IconButton(
            icon: const Icon(Icons.event_available_outlined),
            tooltip: 'Nuevo evento',
            onPressed: () => _addEvent(context),
          ),
          IconButton(
            icon: const Icon(Icons.today_outlined),
            tooltip: 'Ir a hoy',
            onPressed: () => setState(() {
              _selectedDate = DateTime.now();
              _focusedMonth = DateTime.now();
            }),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: _previous,
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Anterior',
                ),
                Expanded(
                  child: Center(
                    child: SegmentedButton<_CalView>(
                      segments: const [
                        ButtonSegment(value: _CalView.day, label: Text('Día')),
                        ButtonSegment(
                          value: _CalView.week,
                          label: Text('Semana'),
                        ),
                        ButtonSegment(
                          value: _CalView.month,
                          label: Text('Mes'),
                        ),
                      ],
                      selected: {_view},
                      onSelectionChanged: (s) =>
                          setState(() => _view = s.first),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _next,
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Siguiente',
                ),
              ],
            ),
          ),
        ),
      ),
      body: switch (_view) {
        _CalView.day => DayView(
          date: _selectedDate,
          onDateChanged: (d) => setState(() => _selectedDate = d),
        ),
        _CalView.week => _WeekView(
          start: startOfWeek(_selectedDate),
          onSelectDay: (d) {
            setState(() {
              _selectedDate = d;
              _view = _CalView.day;
            });
          },
        ),
        _CalView.month => _MonthView(
          selectedDate: _selectedDate,
          onSelectDay: (d) {
            setState(() {
              _selectedDate = d;
              _view = _CalView.day;
            });
          },
        ),
      },
    );
  }

  Future<void> _addEvent(BuildContext context) async {
    final title = TextEditingController();
    var date = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    var startTime = TimeOfDay.fromDateTime(DateTime.now());
    var durationMinutes = 60;
    int? reminderMinutes;
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nuevo evento'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Título'),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text(formatDate(date)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setDialogState(() => date = picked);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: Text(
                  '${startTime.format(context)} · $durationMinutes min',
                ),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: startTime,
                  );
                  if (picked != null) setDialogState(() => startTime = picked);
                },
              ),
              DropdownButtonFormField<int>(
                initialValue: durationMinutes,
                decoration: const InputDecoration(labelText: 'Duración'),
                items: const [
                  DropdownMenuItem(value: 15, child: Text('15 minutos')),
                  DropdownMenuItem(value: 30, child: Text('30 minutos')),
                  DropdownMenuItem(value: 60, child: Text('1 hora')),
                  DropdownMenuItem(value: 120, child: Text('2 horas')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => durationMinutes = value);
                  }
                },
              ),
              DropdownButtonFormField<int?>(
                initialValue: reminderMinutes,
                decoration: const InputDecoration(labelText: 'Recordatorio'),
                items: const [
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Sin recordatorio'),
                  ),
                  DropdownMenuItem(
                    value: 0,
                    child: Text('A la hora del evento'),
                  ),
                  DropdownMenuItem(value: 15, child: Text('15 minutos antes')),
                  DropdownMenuItem(value: 60, child: Text('1 hora antes')),
                  DropdownMenuItem(value: 1440, child: Text('1 día antes')),
                ],
                onChanged: (value) =>
                    setDialogState(() => reminderMinutes = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    final eventTitle = title.text.trim();
    title.dispose();
    if (created != true || eventTitle.isEmpty || !mounted) return;
    final start = DateTime(
      date.year,
      date.month,
      date.day,
      startTime.hour,
      startTime.minute,
    );
    final eventId = generateId();
    await ref
        .read(calendarRepositoryProvider)
        .insertEvent(
          CalendarEventsCompanion.insert(
            id: eventId,
            title: eventTitle,
            start: start,
            end: start.add(Duration(minutes: durationMinutes)),
          ),
        );
    if (reminderMinutes != null) {
      await ref
          .read(remindersControllerProvider)
          .addReminder(
            targetType: 'event',
            targetId: eventId,
            triggerAt: start.subtract(Duration(minutes: reminderMinutes!)),
            message: eventTitle,
          );
    }
    ref.invalidate(agendaItemsProvider);
  }

  void _previous() {
    setState(() {
      switch (_view) {
        case _CalView.day:
          _selectedDate = _selectedDate.subtract(const Duration(days: 1));
        case _CalView.week:
          _selectedDate = _selectedDate.subtract(const Duration(days: 7));
        case _CalView.month:
          _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
          _selectedDate = DateTime(
            _focusedMonth.year,
            _focusedMonth.month,
            _selectedDate.day,
          );
      }
    });
  }

  void _next() {
    setState(() {
      switch (_view) {
        case _CalView.day:
          _selectedDate = _selectedDate.add(const Duration(days: 1));
        case _CalView.week:
          _selectedDate = _selectedDate.add(const Duration(days: 7));
        case _CalView.month:
          _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
          _selectedDate = DateTime(
            _focusedMonth.year,
            _focusedMonth.month,
            _selectedDate.day,
          );
      }
    });
  }
}

/// Day view: time blocking grid plus unscheduled tasks for that day.
class DayView extends ConsumerStatefulWidget {
  const DayView({super.key, required this.date, this.onDateChanged});

  final DateTime date;
  final ValueChanged<DateTime>? onDateChanged;

  @override
  ConsumerState<DayView> createState() => _DayViewState();
}

class _DayViewState extends ConsumerState<DayView> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(flex: 2, child: TimeBlockGrid(date: widget.date)),
        Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
        Expanded(child: _UnscheduledPanel(date: widget.date)),
      ],
    );
  }
}

// Legacy summary widgets kept for compatibility with older deep links.
// ignore: unused_element
class _ScheduledRoutines extends ConsumerWidget {
  const _ScheduledRoutines({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines =
        ref.watch(routinesProvider).valueOrNull ?? const <Routine>[];
    final scheduled = routines.where((routine) {
      if (routine.daysOfWeekJson == null || routine.daysOfWeekJson!.isEmpty) {
        return false;
      }
      try {
        final days = (jsonDecode(routine.daysOfWeekJson!) as List).cast<int>();
        return days.contains(date.weekday) && routine.active;
      } catch (_) {
        return false;
      }
    }).toList();
    if (scheduled.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        children: [
          for (final routine in scheduled)
            ListTile(
              dense: true,
              leading: const Icon(Icons.repeat),
              title: Text(routine.name),
              subtitle: Text(
                '${_formatMinutes(routine.timeOfDayMinutes)}–${_formatMinutes(routine.endTimeMinutes)}',
              ),
            ),
        ],
      ),
    );
  }

  String _formatMinutes(int? minutes) {
    final value = minutes ?? 0;
    return '${(value ~/ 60).toString().padLeft(2, '0')}:${(value % 60).toString().padLeft(2, '0')}';
  }
}

// ignore: unused_element
class _ScheduledCourses extends ConsumerWidget {
  const _ScheduledCourses({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocks = ref.watch(scheduleBlocksForDayProvider(date.weekday));
    return blocks.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (items) => items.isEmpty
          ? const SizedBox.shrink()
          : Card(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Column(
                children: [
                  for (final block in items)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.school_outlined),
                      title: Text(block.title),
                      subtitle: Text(
                        '${_time(block.startMinutes)}–${_time(block.endMinutes)}',
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  String _time(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
}

class _UnscheduledPanel extends ConsumerWidget {
  const _UnscheduledPanel({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(tasksForDayProvider(date));
    final theme = Theme.of(context);

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          EmptyState(icon: Icons.error_outline, title: 'Error', subtitle: '$e'),
      data: (tasks) {
        final active = tasks
            .where((t) => t.status != kStatusCompleted)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: SectionHeader(
                'Tareas del día',
                trailing: Text(
                  '${active.length}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
            Expanded(
              child: active.isEmpty
                  ? const EmptyState(
                      icon: Icons.event_available,
                      title: 'Sin tareas para hoy',
                      subtitle: 'Usa + para añadir',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      itemCount: active.length,
                      itemBuilder: (_, i) => TaskCard(task: active[i]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// The time blocking grid. Blocks can be dragged vertically and resized from
/// the bottom handle. Long-press an empty area to create a block.
class TimeBlockGrid extends ConsumerStatefulWidget {
  const TimeBlockGrid({super.key, required this.date});

  final DateTime date;

  @override
  ConsumerState<TimeBlockGrid> createState() => _TimeBlockGridState();
}

const double _pxPerMinute = 1;
const int _snapMinutes = 15;
const double _gridHourInset = 8;
const double _gridBlockInset = 7;

class _TimeBlockGridState extends ConsumerState<TimeBlockGrid> {
  final ScrollController _scroll = ScrollController(
    initialScrollOffset: 6 * 60 * _pxPerMinute,
  );
  bool _shouldCenterToday = true;

  @override
  void didUpdateWidget(covariant TimeBlockGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!isSameDay(oldWidget.date, widget.date)) {
      _shouldCenterToday = true;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blocksAsync = ref.watch(agendaItemsProvider(widget.date));

    return blocksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          EmptyState(icon: Icons.error_outline, title: 'Error', subtitle: '$e'),
      data: (items) {
        if (_shouldCenterToday) {
          _shouldCenterToday = false;
          if (isSameDay(widget.date, DateTime.now())) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || !_scroll.hasClients) return;
              final now = DateTime.now();
              final currentOffset =
                  _gridHourInset + (now.hour * 60 + now.minute) * _pxPerMinute;
              final target =
                  currentOffset - _scroll.position.viewportDimension / 2;
              _scroll.jumpTo(
                target.clamp(
                  _scroll.position.minScrollExtent,
                  _scroll.position.maxScrollExtent,
                ),
              );
            });
          }
        }
        final manualBlocks = [
          for (final item in items)
            if (item.manualBlock != null) item.manualBlock!,
        ];
        return Scrollbar(
          controller: _scroll,
          child: SingleChildScrollView(
            controller: _scroll,
            child: SizedBox(
              height: _gridHourInset + 24 * 60 * _pxPerMinute,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onLongPressStart: (details) =>
                        _createBlockAt(details.localPosition.dy, manualBlocks),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _hourLines(constraints.maxWidth),
                        for (final item in items)
                          Positioned(
                            left: _blockLeft(item, items, constraints.maxWidth),
                            width: _blockWidth(
                              item,
                              items,
                              constraints.maxWidth,
                            ),
                            top:
                                _gridHourInset +
                                _gridBlockInset +
                                item.startMinutes * _pxPerMinute,
                            height:
                                (item.endMinutes - item.startMinutes) *
                                _pxPerMinute,
                            child: item.manualBlock == null
                                ? _AgendaBlock(item: item)
                                : _DraggableBlock(
                                    block: item.manualBlock!,
                                    onMove: (deltaMin) =>
                                        _moveBlock(item.manualBlock!, deltaMin),
                                    onResize: (deltaMin) => _resizeBlock(
                                      item.manualBlock!,
                                      deltaMin,
                                    ),
                                    onTap: () => _editBlock(item.manualBlock!),
                                    onDelete: () =>
                                        _deleteBlock(item.manualBlock!),
                                  ),
                          ),
                        if (items.isEmpty)
                          const Center(
                            child: Text(
                              'Mantén pulsado para crear un bloque de tiempo',
                            ),
                          ),
                        if (isSameDay(widget.date, DateTime.now()))
                          Positioned(
                            top:
                                _gridHourInset +
                                (DateTime.now().hour * 60 +
                                        DateTime.now().minute) *
                                    _pxPerMinute,
                            left: 46,
                            right: 0,
                            child: IgnorePointer(
                              child: Container(
                                height: 2,
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  double _blockLeft(AgendaItem item, List<AgendaItem> items, double width) {
    final overlaps = items
        .where(
          (other) =>
              other.startMinutes < item.endMinutes &&
              other.endMinutes > item.startMinutes,
        )
        .toList();
    final index = overlaps.indexOf(item);
    final columnWidth = (width - 54) / overlaps.length;
    return 46 + (index * columnWidth);
  }

  double _blockWidth(AgendaItem item, List<AgendaItem> items, double width) {
    final overlaps = items
        .where(
          (other) =>
              other.startMinutes < item.endMinutes &&
              other.endMinutes > item.startMinutes,
        )
        .length;
    return (width - 54) / overlaps - 8;
  }

  Widget _hourLines(double width) {
    final theme = Theme.of(context);
    final children = <Widget>[];
    for (var h = 0; h < 24; h++) {
      final top = _gridHourInset + h * 60 * _pxPerMinute;
      children.add(
        Positioned(
          left: 0,
          right: 0,
          top: top,
          child: Row(
            children: [
              SizedBox(
                width: 46,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    '${h.toString().padLeft(2, '0')}:00',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  height: 1,
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Stack(children: children);
  }

  Future<void> _createBlockAt(double dy, List<TimeBlock> blocks) async {
    final minutes = ((dy - _gridHourInset) / _pxPerMinute).round().clamp(
      0,
      24 * 60,
    );
    final start = _snapDown(minutes);
    var end = start + 30;
    // Avoid overlapping: if a block occupies this slot, place after it.
    for (final b in blocks) {
      if (start < b.endMinutes && end > b.startMinutes) {
        end = b.endMinutes + 30;
        break;
      }
    }
    if (end > 24 * 60) end = 24 * 60;
    final type = await _chooseType();
    if (type == null || !mounted) return;
    await ref
        .read(timeBlockRepositoryProvider)
        .insert(
          TimeBlocksCompanion.insert(
            id: generateId(),
            dayKey: dayKey(widget.date),
            startMinutes: start,
            endMinutes: end,
            type: Value(type),
          ),
        );
  }

  Future<String?> _chooseType() {
    return showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Tipo de bloque'),
              subtitle: Text('Puedes vincular una tarea después'),
            ),
            for (final (type, label) in const [
              (kBlockTypeFlexible, 'Flexible'),
              (kBlockTypeFixed, 'Fijo'),
              (kBlockTypeBuffer, 'Buffer'),
              (kBlockTypeTransition, 'Transición'),
            ])
              ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(label),
                onTap: () => Navigator.of(context).pop(type),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _moveBlock(TimeBlock block, int deltaMin) async {
    final duration = block.endMinutes - block.startMinutes;
    final newStart = (block.startMinutes + deltaMin)
        .clamp(0, 24 * 60 - duration)
        .toInt();
    final newEnd = newStart + duration;
    await ref
        .read(timeBlockRepositoryProvider)
        .move(block.id, block.dayKey, newStart, newEnd);
  }

  Future<void> _resizeBlock(TimeBlock block, int deltaMin) async {
    final newEnd = (block.endMinutes + deltaMin)
        .clamp(block.startMinutes + 10, 24 * 60)
        .toInt();
    await ref
        .read(timeBlockRepositoryProvider)
        .move(block.id, block.dayKey, block.startMinutes, newEnd);
  }

  Future<void> _deleteBlock(TimeBlock block) async {
    await ref.read(timeBlockRepositoryProvider).delete(block.id);
  }

  Future<void> _editBlock(TimeBlock block) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => _BlockEditor(block: block),
    );
  }

  int _snapDown(int minutes) => minutes - (minutes % _snapMinutes);
}

class _AgendaBlock extends ConsumerWidget {
  const _AgendaBlock({required this.item});
  final AgendaItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = item.color ?? Theme.of(context).colorScheme.primary;
    final completed = item.routineId == null
        ? false
        : ref
                  .watch(
                    routineCompletionProvider((
                      routineId: item.routineId!,
                      date: item.routineDate!,
                    )),
                  )
                  .valueOrNull ??
              false;
    return Material(
      color: color.withValues(alpha: completed ? 0.25 : 0.14),
      child: InkWell(
        onTap: item.calendarEvent != null
            ? () async {
                final remove = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(item.calendarEvent!.title),
                    content: Text(item.subtitle ?? 'Evento de agenda'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cerrar'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Eliminar'),
                      ),
                    ],
                  ),
                );
                if (remove == true) {
                  await ref
                      .read(calendarRepositoryProvider)
                      .deleteEvent(item.calendarEvent!.id);
                  ref.invalidate(agendaItemsProvider);
                }
              }
            : item.routineId != null
            ? () async {
                await ref
                    .read(routineRepositoryProvider)
                    .toggleCompletion(item.routineId!, item.routineDate!);
                ref.invalidate(
                  routineCompletionProvider((
                    routineId: item.routineId!,
                    date: item.routineDate!,
                  )),
                );
              }
            : item.taskId == null
            ? null
            : () => goToTaskEdit(context, id: item.taskId),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: color, width: 4),
              top: BorderSide(color: color, width: 1.2),
              bottom: BorderSide(
                color: color.withValues(alpha: 0.55),
                width: 1,
              ),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 48;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.title,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: compact ? 11 : 13,
                    ),
                  ),
                  if (!compact && item.subtitle != null)
                    Text(
                      item.subtitle!,
                      style: TextStyle(
                        color: color.withValues(alpha: 0.85),
                        fontSize: 11,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DraggableBlock extends StatelessWidget {
  const _DraggableBlock({
    required this.block,
    required this.onMove,
    required this.onResize,
    required this.onTap,
    required this.onDelete,
  });

  final TimeBlock block;
  final ValueChanged<int> onMove;
  final ValueChanged<int> onResize;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final color = _colorForType(context, block.type);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onDelete,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: GestureDetector(
              onPanUpdate: (d) => onMove((d.delta.dy / _pxPerMinute).round()),
              child: Container(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  border: Border.all(color: color, width: 1.4),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(10),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          block.type == kBlockTypeBuffer
                              ? Icons.hourglass_empty
                              : Icons.bolt,
                          size: 12,
                          color: color,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            block.title?.isNotEmpty == true
                                ? block.title!
                                : _typeLabel(block.type),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_fmtMinutes(block.startMinutes)}–${_fmtMinutes(block.endMinutes)}',
                      style: TextStyle(
                        fontSize: 10,
                        color: color.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          GestureDetector(
            onPanUpdate: (d) => onResize((d.delta.dy / _pxPerMinute).round()),
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.35),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(10),
                ),
              ),
              child: const Center(
                child: Icon(Icons.drag_handle, size: 12, color: Colors.white70),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _colorForType(BuildContext context, String type) {
    final scheme = Theme.of(context).colorScheme;
    switch (type) {
      case kBlockTypeFixed:
        return scheme.primary;
      case kBlockTypeBuffer:
        return scheme.outline;
      case kBlockTypeTransition:
        return Colors.teal;
      default:
        return scheme.tertiary;
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case kBlockTypeFixed:
        return 'Fijo';
      case kBlockTypeBuffer:
        return 'Buffer';
      case kBlockTypeTransition:
        return 'Transición';
      default:
        return 'Flexible';
    }
  }

  String _fmtMinutes(int m) {
    final h = m ~/ 60;
    final min = m % 60;
    return '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
  }
}

class _BlockEditor extends ConsumerStatefulWidget {
  const _BlockEditor({required this.block});

  final TimeBlock block;

  @override
  ConsumerState<_BlockEditor> createState() => _BlockEditorState();
}

class _BlockEditorState extends ConsumerState<_BlockEditor> {
  late TextEditingController _title;
  late String _type;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.block.title ?? '');
    _type = widget.block.type;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(activeTasksProvider);
    final tasks = tasksAsync.valueOrNull ?? const <Task>[];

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
                  child: TextField(
                    controller: _title,
                    decoration: const InputDecoration(
                      hintText: 'Título del bloque',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    ref
                        .read(timeBlockRepositoryProvider)
                        .delete(widget.block.id);
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Tipo'),
              items: const [
                DropdownMenuItem(
                  value: kBlockTypeFlexible,
                  child: Text('Flexible'),
                ),
                DropdownMenuItem(value: kBlockTypeFixed, child: Text('Fijo')),
                DropdownMenuItem(
                  value: kBlockTypeBuffer,
                  child: Text('Buffer'),
                ),
                DropdownMenuItem(
                  value: kBlockTypeTransition,
                  child: Text('Transición'),
                ),
              ],
              onChanged: (v) => setState(() => _type = v ?? kBlockTypeFlexible),
            ),
            const SizedBox(height: 12),
            Text(
              'Vincular tarea',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            if (tasks.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('Sin tareas activas'),
              )
            else
              SizedBox(
                height: 150,
                child: ListView(
                  children: [
                    for (final t in tasks)
                      ListTile(
                        dense: true,
                        leading: Icon(
                          widget.block.taskId == t.id
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: widget.block.taskId == t.id
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        title: Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _linkTask(t.id),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _linkTask(String taskId) {
    ref
        .read(timeBlockRepositoryProvider)
        .update(widget.block.id, TimeBlocksCompanion(taskId: Value(taskId)));
  }

  void _save() {
    ref
        .read(timeBlockRepositoryProvider)
        .update(
          widget.block.id,
          TimeBlocksCompanion(
            title: Value(
              _title.text.trim().isEmpty ? null : _title.text.trim(),
            ),
            type: Value(_type),
          ),
        );
    Navigator.of(context).pop();
  }
}

class _WeekView extends ConsumerWidget {
  const _WeekView({required this.start, required this.onSelectDay});

  final DateTime start;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final days = [for (var i = 0; i < 7; i++) start.add(Duration(days: i))];
    final tasksAsync = ref.watch(
      tasksForRangeProvider((
        start: start,
        end: start.add(const Duration(days: 6)),
      )),
    );
    final weekTasks = tasksAsync.valueOrNull ?? const <Task>[];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: days.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Semana del ${formatDate(start)}',
              style: theme.textTheme.titleMedium,
            ),
          );
        }
        final day = days[i - 1];
        final events =
            ref.watch(calendarEventsForDayProvider(day)).valueOrNull ??
            const <CalendarEvent>[];
        final tasks = weekTasks
            .where((task) => _taskMatchesDay(task, day))
            .toList();
        final openTasks = tasks
            .where((task) => task.status != kStatusCompleted)
            .length;
        final isToday = isSameDay(day, DateTime.now());
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isToday
                  ? theme.colorScheme.primary
                  : theme.colorScheme.primaryContainer,
              foregroundColor: isToday
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onPrimaryContainer,
              child: Text('${day.day}', style: const TextStyle(fontSize: 14)),
            ),
            title: Text(_weekdayName(day)),
            subtitle: events.isEmpty && tasks.isEmpty
                ? const Text('Sin actividad planificada')
                : Text(
                    [
                      if (openTasks > 0)
                        '$openTasks ${openTasks == 1 ? 'tarea' : 'tareas'}',
                      if (tasks.isNotEmpty)
                        tasks.map((task) => task.title).join(' · '),
                      if (events.isNotEmpty)
                        events.map((event) => event.title).join(' · '),
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
            trailing: events.isEmpty && tasks.isEmpty
                ? const Icon(Icons.chevron_right)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (tasks.isNotEmpty)
                        const Icon(Icons.task_alt, size: 16),
                      if (tasks.isNotEmpty && events.isNotEmpty)
                        const SizedBox(width: 4),
                      if (events.isNotEmpty) const Icon(Icons.event, size: 16),
                      if (events.isNotEmpty) const SizedBox(width: 4),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
            onTap: () => onSelectDay(day),
          ),
        );
      },
    );
  }

  String _weekdayName(DateTime d) {
    const names = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    return names[d.weekday - 1];
  }

  bool _taskMatchesDay(Task task, DateTime day) {
    final current = DateTime(day.year, day.month, day.day);
    final start = task.startDate == null
        ? null
        : DateTime(
            task.startDate!.year,
            task.startDate!.month,
            task.startDate!.day,
          );
    final due = task.dueDate == null
        ? null
        : DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day);
    if (start != null && due != null) {
      return !current.isBefore(start) && !current.isAfter(due);
    }
    return (start != null && isSameDay(start, current)) ||
        (due != null && isSameDay(due, current));
  }
}

class _MonthView extends ConsumerWidget {
  const _MonthView({required this.selectedDate, required this.onSelectDay});

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(allTasksProvider);
    final settings = ref.watch(appSettingsProvider);
    final eventsAsync = ref.watch(calendarEventsForMonthProvider(selectedDate));

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          EmptyState(icon: Icons.error_outline, title: 'Error', subtitle: '$e'),
      data: (tasks) {
        final monthStart = DateTime(selectedDate.year, selectedDate.month);
        final monthEnd = DateTime(
          selectedDate.year,
          selectedDate.month + 1,
        ).subtract(const Duration(microseconds: 1));
        final monthTasks = tasks.where((task) {
          final start = task.startDate;
          final due = task.dueDate;
          return !task.isArchived &&
              ((start != null &&
                      !start.isBefore(monthStart) &&
                      !start.isAfter(monthEnd)) ||
                  (due != null &&
                      !due.isBefore(monthStart) &&
                      !due.isAfter(monthEnd)) ||
                  (start != null &&
                      due != null &&
                      start.isBefore(monthStart) &&
                      !due.isBefore(monthStart)));
        }).toList();
        final daysWithTasks = <int>{};
        final daysWithEvents = <int>{
          for (final event
              in eventsAsync.valueOrNull ?? const <CalendarEvent>[])
            dayKey(event.start),
        };
        for (final t in tasks) {
          if (t.dueDate != null) daysWithTasks.add(dayKey(t.dueDate!));
          if (t.startDate != null) daysWithTasks.add(dayKey(t.startDate!));
        }
        final groupedTasks = <DateTime, List<Task>>{};
        for (final task in monthTasks) {
          final taskDay = task.dueDate ?? task.startDate;
          if (taskDay == null) continue;
          final day = DateTime(taskDay.year, taskDay.month, taskDay.day);
          groupedTasks.putIfAbsent(day, () => []).add(task);
        }
        final sortedDays = groupedTasks.keys.toList()..sort();
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 96),
          child: Column(
            children: [
              TableCalendar(
                locale: settings.languageCode,
                firstDay: DateTime(2020),
                lastDay: DateTime(2035),
                focusedDay: selectedDate,
                selectedDayPredicate: (d) => isSameDay(d, selectedDate),
                calendarFormat: CalendarFormat.month,
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                ),
                eventLoader: (d) => [
                  if (daysWithTasks.contains(dayKey(d))) 'task',
                  if (daysWithEvents.contains(dayKey(d))) 'event',
                ],
                calendarBuilders: CalendarBuilders<String>(
                  markerBuilder: (context, day, markers) {
                    if (markers.isEmpty) return null;
                    return Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (markers.contains('event'))
                            _CalendarSignal(
                              color: Theme.of(context).colorScheme.primary,
                              icon: Icons.event,
                            ),
                          if (markers.contains('task')) ...[
                            if (markers.contains('event'))
                              const SizedBox(width: 3),
                            _CalendarSignal(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              icon: Icons.flag,
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                onDaySelected: (selected, focused) => onSelectDay(selected),
              ),
              if (sortedDays.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: SectionHeader(
                    'Tareas del mes',
                    icon: Icons.task_alt_rounded,
                    trailing: Text('${monthTasks.length}'),
                  ),
                ),
                for (final day in sortedDays)
                  Card(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        radius: 18,
                        child: Text('${day.day}'),
                      ),
                      title: Text(formatDate(day)),
                      subtitle: Text(
                        groupedTasks[day]!
                            .map((task) => task.title)
                            .join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => onSelectDay(day),
                    ),
                  ),
              ] else
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No hay tareas planificadas este mes'),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CalendarSignal extends StatelessWidget {
  const _CalendarSignal({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Icon(icon, size: 10, color: color);
}

final blocksForDayProvider = StreamProvider.family<List<TimeBlock>, int>(
  (ref, day) => ref.watch(timeBlockRepositoryProvider).watchByDay(day),
);

final calendarEventsForDayProvider =
    StreamProvider.family<List<CalendarEvent>, DateTime>(
      (ref, day) => ref.watch(calendarRepositoryProvider).watchByDay(day),
    );

final calendarEventsForMonthProvider =
    StreamProvider.family<List<CalendarEvent>, DateTime>((ref, date) {
      final start = DateTime(date.year, date.month);
      final end = DateTime(date.year, date.month + 1);
      return ref.watch(calendarRepositoryProvider).watchBetween(start, end);
    });

class AgendaItem {
  const AgendaItem({
    required this.startMinutes,
    required this.endMinutes,
    required this.title,
    required this.source,
    this.subtitle,
    this.manualBlock,
    this.taskId,
    this.color,
    this.categoryId,
    this.routineId,
    this.routineDate,
    this.calendarEvent,
  });

  final int startMinutes;
  final int endMinutes;
  final String title;
  final String source;
  final String? subtitle;
  final TimeBlock? manualBlock;
  final String? taskId;
  final Color? color;
  final String? categoryId;
  final String? routineId;
  final DateTime? routineDate;
  final CalendarEvent? calendarEvent;
}

final agendaItemsProvider = FutureProvider.family<List<AgendaItem>, DateTime>((
  ref,
  date,
) async {
  final items = <AgendaItem>[];
  final events = await ref.watch(calendarRepositoryProvider).getByDay(date);
  items.addAll(
    events.map((event) {
      final startsToday = isSameDay(event.start, date);
      final endsToday = isSameDay(event.end, date);
      final start = startsToday
          ? event.start.hour * 60 + event.start.minute
          : 0;
      final end = endsToday ? event.end.hour * 60 + event.end.minute : 24 * 60;
      return AgendaItem(
        startMinutes: start,
        endMinutes: end > start ? end : (start + 30).clamp(0, 24 * 60),
        title: event.title,
        source: 'event',
        subtitle: event.location?.isNotEmpty == true
            ? event.location
            : 'Evento',
        color: Color(event.color),
        calendarEvent: event,
      );
    }),
  );
  final categories = await ref.watch(globalCategoriesProvider.future);
  Color? categoryColor(String? id) {
    if (id == null) return null;
    final category = categories.where((c) => c.id == id).firstOrNull;
    return category == null ? null : Color(category.color);
  }

  final manual = await ref
      .watch(timeBlockRepositoryProvider)
      .getByDay(dayKey(date));
  items.addAll(
    manual.map(
      (block) => AgendaItem(
        startMinutes: block.startMinutes,
        endMinutes: block.endMinutes,
        title: block.title?.isNotEmpty == true ? block.title! : 'Bloque',
        source: 'manual',
        subtitle: _agendaTime(block.startMinutes, block.endMinutes),
        manualBlock: block,
      ),
    ),
  );

  final scheduled = await ref.watch(
    scheduleBlocksForDayProvider(date.weekday).future,
  );
  items.addAll(
    scheduled.map(
      (block) => AgendaItem(
        startMinutes: block.startMinutes,
        endMinutes: block.endMinutes,
        title: block.title,
        source: 'schedule',
        subtitle: 'Horario semanal',
        categoryId: block.categoryId,
        color: categoryColor(block.categoryId),
      ),
    ),
  );

  final routines = await ref.watch(routinesProvider.future);
  for (final routine in routines) {
    if (!routine.active ||
        routine.timeOfDayMinutes == null ||
        routine.endTimeMinutes == null) {
      continue;
    }
    final days = _routineDays(routine.daysOfWeekJson);
    if (!days.contains(date.weekday)) continue;
    items.add(
      AgendaItem(
        startMinutes: routine.timeOfDayMinutes!,
        endMinutes: routine.endTimeMinutes!,
        title: routine.name,
        source: 'routine',
        subtitle: 'Rutina',
        categoryId: routine.categoryId,
        routineId: routine.id,
        routineDate: date,
        color: categoryColor(routine.categoryId),
      ),
    );
  }

  final tasks = await ref.watch(tasksForDayProvider(date).future);
  for (final task in tasks) {
    final due = task.dueDate;
    if (due == null || (due.hour == 0 && due.minute == 0)) continue;
    final start = due.hour * 60 + due.minute;
    items.add(
      AgendaItem(
        startMinutes: start,
        endMinutes: (start + (task.estimatedMinutes ?? 30)).clamp(
          start + 15,
          24 * 60,
        ),
        title: task.title,
        source: 'task',
        subtitle: 'Tarea',
        taskId: task.id,
        categoryId: task.categoryId,
        color: categoryColor(task.categoryId) ?? Colors.orange,
      ),
    );
  }
  items.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
  return items;
});

List<int> _routineDays(String? json) {
  if (json == null || json.isEmpty) return const [];
  try {
    return (jsonDecode(json) as List).cast<int>();
  } catch (_) {
    return const [];
  }
}

String _agendaTime(int start, int end) =>
    '${_agendaClock(start)}–${_agendaClock(end)}';

String _agendaClock(int value) =>
    '${(value ~/ 60).toString().padLeft(2, '0')}:${(value % 60).toString().padLeft(2, '0')}';

final routineCompletionProvider =
    FutureProvider.family<bool, ({String routineId, DateTime date})>((
      ref,
      key,
    ) {
      return ref
          .watch(routineRepositoryProvider)
          .isCompletedOn(key.routineId, key.date);
    });
