import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/constants.dart';
import '../../../core/services/notifications_service.dart';
import '../../../core/utils/id.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/local/database.dart';
import '../../../shared/widgets.dart';

class TaskEditScreen extends ConsumerStatefulWidget {
  const TaskEditScreen({super.key, this.taskId, this.startToday = false});

  final String? taskId;
  final bool startToday;

  @override
  ConsumerState<TaskEditScreen> createState() => _TaskEditScreenState();
}

class _TaskEditScreenState extends ConsumerState<TaskEditScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _dueDate = TextEditingController();
  final _startDate = TextEditingController();
  final _estimate = TextEditingController();

  String? _status;
  int _priority = kPriorityNone;
  String? _categoryId;
  int? _energy;
  DateTime? _due;
  DateTime? _start;

  bool _loading = true;
  Task? _currentTask;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.taskId;
    if (id == null) {
      setState(() {
        _status = kStatusPending;
        if (widget.startToday) {
          _start = DateUtils.dateOnly(DateTime.now());
          _startDate.text = formatDate(_start!);
        }
        _loading = false;
      });
      return;
    }
    final task = await ref.read(taskRepositoryProvider).getById(id);
    if (task == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _currentTask = task;
      _title.text = task.title;
      _description.text = task.description ?? '';
      _dueDate.text = task.dueDate == null ? '' : formatDate(task.dueDate!);
      _startDate.text = task.startDate == null
          ? ''
          : formatDate(task.startDate!);
      _estimate.text = task.estimatedMinutes?.toString() ?? '';
      _status = kDefaultStatuses.contains(task.status)
          ? task.status
          : kStatusPending;
      _priority = task.priority;
      _categoryId = task.categoryId;
      _energy = task.energyRequired;
      _due = task.dueDate;
      _start = task.startDate;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _dueDate.dispose();
    _startDate.dispose();
    _estimate.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    TextEditingController ctrl,
    void Function(DateTime?) set,
    DateTime? current,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      set(picked);
      ctrl.text = formatDate(picked);
    });
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('El título es obligatorio')));
      return;
    }
    final estimateText = _estimate.text.trim();
    final estimatedMinutes = estimateText.isEmpty
        ? null
        : int.tryParse(estimateText);
    if (estimateText.isNotEmpty &&
        (estimatedMinutes == null || estimatedMinutes <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El tiempo estimado debe ser mayor que cero.'),
        ),
      );
      return;
    }
    final taskRepo = ref.read(taskRepositoryProvider);

    final companion = TasksCompanion(
      title: Value(_title.text.trim()),
      description: Value(
        _description.text.trim().isEmpty ? null : _description.text.trim(),
      ),
      status: Value(_status ?? _currentTask?.status ?? kStatusPending),
      priority: Value(_priority),
      categoryId: Value(_categoryId),
      dueDate: Value(_due),
      startDate: Value(_start),
      estimatedMinutes: Value(estimatedMinutes),
      energyRequired: Value(_energy),
      completedAt: Value(_currentTask?.completedAt),
    );

    final String taskId;
    if (widget.taskId == null) {
      taskId = generateId();
      await taskRepo.insert(companion.copyWith(id: Value(taskId)));
    } else {
      taskId = widget.taskId!;
      await taskRepo.update(taskId, companion);
    }
    final due = _due;
    if (due != null && due.isAfter(DateTime.now())) {
      await NotificationsService.instance.scheduleTaskReminder(
        taskId: taskId,
        title: _title.text.trim(),
        dueDate: due,
      );
    }
    if (mounted) context.pop();
  }

  Future<void> _handleAction(String action) async {
    final task = _currentTask;
    if (task == null) return;
    final taskRepo = ref.read(taskRepositoryProvider);
    switch (action) {
      case 'duplicate':
        await taskRepo.duplicate(task.id);
        if (mounted) context.pop();
      case 'snooze':
        final tomorrow = DateTime.now().add(const Duration(days: 1));
        await taskRepo.update(
          task.id,
          TasksCompanion(
            dueDate: Value(tomorrow),
            status: const Value(kStatusInProgress),
          ),
        );
        if (mounted) context.pop();
      case 'reschedule':
        await _reschedule(task);
      case 'to_event':
        await taskRepo.update(
          task.id,
          const TasksCompanion(isEvent: Value(true)),
        );
        if (mounted) context.pop();
    }
  }

  Future<void> _reschedule(Task task) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: task.dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: task.dueDate == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay.fromDateTime(task.dueDate!),
    );
    if (time == null || !mounted) return;
    final when = DateTime(
      picked.year,
      picked.month,
      picked.day,
      time.hour,
      time.minute,
    );
    await ref
        .read(taskRepositoryProvider)
        .update(
          task.id,
          TasksCompanion(
            dueDate: Value(when),
            status: const Value(kStatusInProgress),
          ),
        );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.taskId == null ? 'Nueva tarea' : 'Editar tarea'),
        actions: [
          if (widget.taskId != null)
            PopupMenuButton<String>(
              onSelected: (v) => _handleAction(v),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'duplicate', child: Text('Duplicar')),
                PopupMenuItem(value: 'snooze', child: Text('Posponer')),
                PopupMenuItem(value: 'reschedule', child: Text('Reprogramar')),
                PopupMenuItem(
                  value: 'to_event',
                  child: Text('Convertir en evento'),
                ),
              ],
            ),
          IconButton(
            onPressed: _save,
            icon: const Icon(Icons.check),
            tooltip: 'Guardar',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _title,
                  autofocus: widget.taskId == null,
                  decoration: const InputDecoration(
                    hintText: '¿Qué hay que hacer?',
                    prefixIcon: Icon(Icons.task_alt),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _description,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    hintText: 'Añade contexto o el siguiente paso',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 20),
                _categoryDropdown(),
                const SizedBox(height: 20),
                _prioritySelector(),
                const SizedBox(height: 20),
                _datePickerField(
                  label: 'Fecha de inicio',
                  value: _startDate.text,
                  onTap: () =>
                      _pickDate(_startDate, (date) => _start = date, _start),
                  onClear: _start == null
                      ? null
                      : () => setState(() {
                          _start = null;
                          _startDate.clear();
                        }),
                ),
                const SizedBox(height: 16),
                _datePickerField(
                  label: 'Fecha límite',
                  value: _dueDate.text,
                  onTap: () => _pickDate(_dueDate, (date) => _due = date, _due),
                  onClear: _due == null
                      ? null
                      : () => setState(() {
                          _due = null;
                          _dueDate.clear();
                        }),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _estimate,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Tiempo estimado (minutos)',
                    hintText: 'Opcional',
                    prefixIcon: Icon(Icons.schedule),
                  ),
                ),
                const SizedBox(height: 20),
                _energySelector(),
                const SizedBox(height: 96),
              ],
            ),
    );
  }

  Widget _energySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Energía', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Wrap(
          spacing: 2,
          runSpacing: 2,
          children: [
            for (var e = 1; e <= 5; e++)
              IconButton(
                tooltip: 'Energía $e de 5',
                constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
                padding: EdgeInsets.zero,
                icon: Icon(
                  e <= (_energy ?? 0) ? Icons.bolt : Icons.bolt_outlined,
                  color: e <= (_energy ?? 0) ? Colors.amber.shade700 : null,
                ),
                onPressed: () =>
                    setState(() => _energy = _energy == e ? null : e),
              ),
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 14),
              child: Text(
                _energy == null ? 'Sin especificar' : '$_energy de 5',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _prioritySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Prioridad', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          children: [
            for (final entry in kPriorityLabels.entries)
              ChoiceChip(
                selected: _priority == entry.key,
                label: Text(entry.value),
                avatar: Icon(
                  entry.key == 0 ? Icons.flag_outlined : Icons.flag,
                  size: 16,
                  color: kPriorityColors[entry.key],
                ),
                selectedColor: kPriorityColors[entry.key]!.withValues(
                  alpha: 0.16,
                ),
                onSelected: (_) => setState(() => _priority = entry.key),
              ),
          ],
        ),
      ],
    );
  }

  Widget _datePickerField({
    required String label,
    required String value,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onTap,
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: label,
                suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
              ),
              child: Text(value.isEmpty ? 'Sin fecha' : value),
            ),
          ),
        ),
        if (onClear != null)
          IconButton(
            tooltip: 'Quitar fecha límite',
            icon: const Icon(Icons.close),
            onPressed: onClear,
          ),
      ],
    );
  }

  Widget _categoryDropdown() {
    final categories =
        ref.watch(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    return DropdownButtonFormField<String?>(
      initialValue: _categoryId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Categoría'),
      items: [
        const DropdownMenuItem(value: null, child: Text('Sin categoría')),
        for (final category in categories)
          DropdownMenuItem(
            value: category.id,
            child: Text(category.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) => setState(() => _categoryId = value),
    );
  }
}
