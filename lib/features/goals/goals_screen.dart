import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/utils/id.dart';
import '../../data/local/database.dart';
import '../../shared/widgets.dart';

const _goalPeriods = [
  (id: 'daily', label: 'Diaria', range: 'Cada día'),
  (id: 'weekly', label: 'Semanal', range: 'De lunes a domingo'),
  (id: 'monthly', label: 'Mensual', range: 'Cada mes'),
  (id: 'quarterly', label: 'Trimestral', range: 'Cada 3 meses'),
  (id: 'yearly', label: 'Anual', range: 'Cada año'),
];

String _periodLabel(String id) =>
    _goalPeriods.where((period) => period.id == id).firstOrNull?.label ??
    'Mensual';

class GoalsView extends ConsumerWidget {
  const GoalsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsModuleProvider);
    final categories = ref.watch(globalCategoriesProvider).valueOrNull ?? [];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Metas',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            FilledButton.icon(
              onPressed: () => _showGoalEditor(context, ref, categories),
              icon: const Icon(Icons.add),
              label: const Text('Nueva meta'),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          'Elige en qué categoría quieres invertir tu tiempo y marca un ritmo que puedas sostener.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpace.lg),
        goalsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const EmptyState(
            icon: Icons.cloud_off_outlined,
            title: 'No se pudieron cargar las metas',
            subtitle: 'Vuelve a intentarlo en un momento.',
          ),
          data: (goals) => goals.isEmpty
              ? EmptyState(
                  icon: Icons.flag_outlined,
                  title: 'Define tu próximo objetivo',
                  subtitle: 'Asigna horas a una categoría y revisa tu avance durante el periodo.',
                  action: FilledButton.icon(
                    onPressed: () => _showGoalEditor(context, ref, categories),
                    icon: const Icon(Icons.add),
                    label: const Text('Crear primera meta'),
                  ),
                )
              : Column(
                  children: [
                    for (final goal in goals) ...[
                      _GoalCard(goal: goal, categories: categories),
                      const SizedBox(height: AppSpace.sm),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _showGoalEditor(
    BuildContext context,
    WidgetRef ref,
    List<Category> categories,
  ) async {
    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Primero crea una categoría.')),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) => _GoalEditorDialog(
        categories: categories,
        onSave: (category, hours, period, customTitle) {
          final periodName = _periodLabel(period).toLowerCase();
          return ref
              .read(goalRepositoryProvider)
              .insertGoal(
                GoalsCompanion.insert(
                  id: generateId(),
                  title: customTitle.isEmpty
                      ? '${category.name} · $periodName'
                      : customTitle,
                  categoryId: Value(category.id),
                  targetMinutes: Value((hours * 60).round()),
                  period: Value(period),
                ),
              );
        },
      ),
    );
  }
}

class _GoalEditorDialog extends StatefulWidget {
  const _GoalEditorDialog({required this.categories, required this.onSave});

  final List<Category> categories;
  final Future<void> Function(
    Category category,
    double hours,
    String period,
    String title,
  )
  onSave;

  @override
  State<_GoalEditorDialog> createState() => _GoalEditorDialogState();
}

class _GoalEditorDialogState extends State<_GoalEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _targetHours = TextEditingController();
  late String _categoryId = widget.categories.first.id;
  String _period = 'weekly';
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _targetHours.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final category = widget.categories.firstWhere(
      (item) => item.id == _categoryId,
    );
    final hours = double.parse(_targetHours.text.trim().replaceAll(',', '.'));
    try {
      await widget.onSave(category, hours, _period, _title.text.trim());
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva meta de tiempo'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Define un objetivo de horas para una categoría y periodo.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  prefixIcon: Icon(Icons.sell_outlined),
                ),
                items: [
                  for (final category in widget.categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _categoryId = value);
                },
              ),
              const SizedBox(height: AppSpace.sm),
              TextFormField(
                controller: _targetHours,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Objetivo de horas',
                  hintText: 'Ej. 5',
                  suffixText: 'h',
                  prefixIcon: Icon(Icons.schedule_rounded),
                ),
                validator: (value) {
                  final hours = double.tryParse(
                    (value ?? '').trim().replaceAll(',', '.'),
                  );
                  if (hours == null || !hours.isFinite || hours <= 0) {
                    return 'Introduce una cantidad de horas mayor que 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpace.sm),
              DropdownButtonFormField<String>(
                initialValue: _period,
                decoration: const InputDecoration(
                  labelText: 'Frecuencia',
                  prefixIcon: Icon(Icons.repeat_rounded),
                ),
                items: [
                  for (final item in _goalPeriods)
                    DropdownMenuItem(value: item.id, child: Text(item.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _period = value);
                },
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                _goalPeriods.firstWhere((item) => item.id == _period).range,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpace.sm),
              TextField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Nombre (opcional)',
                  hintText: 'Se completa con categoría y frecuencia',
                  prefixIcon: Icon(Icons.edit_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar meta'),
        ),
      ],
    );
  }
}

class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal, required this.categories});

  final Goal goal;
  final List<Category> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(goalProgressProvider(goal));
    final invested = ref.watch(goalInvestedProvider(goal));
    final category = categories
        .where((item) => item.id == goal.categoryId)
        .firstOrNull;
    final target = goal.targetMinutes;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    goal.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Eliminar meta',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () =>
                      ref.read(goalRepositoryProvider).deleteGoal(goal.id),
                ),
              ],
            ),
            Wrap(
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              children: [
                _GoalTag(
                  icon: Icons.sell_outlined,
                  label: category?.name ?? 'Categoría eliminada',
                ),
                _GoalTag(
                  icon: Icons.repeat_rounded,
                  label: _periodLabel(goal.period),
                ),
                if (target != null)
                  _GoalTag(
                    icon: Icons.flag_outlined,
                    label: '${_formatMinutes(target)} objetivo',
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            progress.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const Text('No se pudo calcular el progreso'),
              data: (value) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(value: value.clamp(0.0, 1.0)),
                  const SizedBox(height: AppSpace.xs),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          target == null
                              ? '${(value * 100).round()}% completado'
                              : '${_formatMinutes(invested.valueOrNull ?? 0)} de ${_formatMinutes(target)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      if (target != null)
                        Text(
                          '${(value * 100).round()}%',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalTag extends StatelessWidget {
  const _GoalTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: scheme.primary),
            const SizedBox(width: 6),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}

String _formatMinutes(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  return rest == 0 ? '$hours h' : '$hours h $rest min';
}

final goalsModuleProvider = StreamProvider<List<Goal>>(
  (ref) => ref.watch(goalRepositoryProvider).watchObjectives(),
);

final goalProgressProvider = FutureProvider.family<double, Goal>(
  (ref, goal) => ref.watch(goalRepositoryProvider).progressOf(goal),
);

final goalInvestedProvider = FutureProvider.family<int, Goal>(
  (ref, goal) => ref.watch(goalRepositoryProvider).investedMinutes(goal),
);
