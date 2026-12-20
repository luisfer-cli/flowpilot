import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/utils/id.dart';
import '../../data/local/database.dart';
import '../../shared/widgets.dart';

class GoalsView extends ConsumerWidget {
  const GoalsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsModuleProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Metas',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: () => _showGoalEditor(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Nueva meta'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Define objetivos y consulta cuánto has avanzado con las tareas asociadas.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        goalsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => EmptyState(
            icon: Icons.error_outline,
            title: 'Error',
            subtitle: '$error',
          ),
          data: (goals) => goals.isEmpty
              ? const EmptyState(
                  icon: Icons.flag_outlined,
                  title: 'Sin metas',
                  subtitle:
                      'Crea una meta para dar seguimiento a tus objetivos.',
                )
              : Column(
                  children: [for (final goal in goals) _GoalCard(goal: goal)],
                ),
        ),
      ],
    );
  }

  Future<void> _showGoalEditor(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController();
    final targetHours = TextEditingController();
    DateTime? deadline;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nueva meta'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Qué quieres lograr',
                  hintText: 'Ej: Mejorar mi ajedrez',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetHours,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Tiempo objetivo (horas)',
                  hintText: 'Opcional',
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text(
                  deadline == null
                      ? 'Sin fecha límite'
                      : 'Límite: ${deadline!.day}/${deadline!.month}/${deadline!.year}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                    initialDate: deadline ?? DateTime.now(),
                  );
                  if (picked != null) {
                    setDialogState(() => deadline = picked);
                  }
                },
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
                if (title.text.trim().isEmpty) return;
                final hours = int.tryParse(targetHours.text.trim());
                await ref
                    .read(goalRepositoryProvider)
                    .insertGoal(
                      GoalsCompanion.insert(
                        id: generateId(),
                        title: title.text.trim(),
                        deadline: Value(deadline),
                        targetMinutes: Value(
                          hours == null || hours <= 0 ? null : hours * 60,
                        ),
                      ),
                    );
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
    title.dispose();
    targetHours.dispose();
  }
}

class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(goalProgressProvider(goal));
    final invested = ref.watch(goalInvestedProvider(goal));
    final deadline = goal.deadline;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    goal.title,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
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
            progress.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const Text('No se pudo calcular el progreso'),
              data: (value) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(value: value.clamp(0.0, 1.0)),
                  const SizedBox(height: 6),
                  Text('${(value * 100).round()}% completado'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Invertido: ${_formatMinutes(invested.valueOrNull ?? 0)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                if (deadline != null)
                  Text(
                    'Límite: ${deadline.day}/${deadline.month}/${deadline.year}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatMinutes(int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return hours == 0 ? '$rest min' : '$hours h $rest min';
  }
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
