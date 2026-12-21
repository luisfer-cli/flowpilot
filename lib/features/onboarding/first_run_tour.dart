import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/categories/category_manager.dart';

Future<bool> showFirstRunTour(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _FirstRunTourDialog(),
      ) ??
      false;
}

class _FirstRunTourDialog extends ConsumerStatefulWidget {
  const _FirstRunTourDialog();

  @override
  ConsumerState<_FirstRunTourDialog> createState() =>
      _FirstRunTourDialogState();
}

class _FirstRunTourDialogState extends ConsumerState<_FirstRunTourDialog> {
  static const _steps = [
    (
      icon: Icons.waving_hand_outlined,
      title: 'Bienvenido a FlowPilot',
      description:
          'Un espacio para organizar tus tareas, tu tiempo y tus rutinas.',
    ),
    (
      icon: Icons.checklist_rounded,
      title: 'Organiza tus tareas',
      description: 'Crea tareas, ordénalas por estado y añade fechas, proyectos o categorías.',
    ),
    (
      icon: Icons.calendar_month_outlined,
      title: 'Planifica tu tiempo',
      description: 'Usa la agenda y las rutinas para decidir qué quieres hacer y cuándo.',
    ),
    (
      icon: Icons.center_focus_strong,
      title: 'Entra en foco',
      description: 'Inicia una tarea con tiempo libre, Pomodoro o Flowmodoro. Elige tu modo predeterminado en Foco.',
    ),
    (
      icon: Icons.category_outlined,
      title: 'Adapta tus categorías',
      description: 'Añade las categorías que te sirvan y elimina las que no necesites. Se comparten en tareas, rutinas y tiempo.',
    ),
  ];

  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final step = _steps[_index];
    final theme = Theme.of(context);
    return AlertDialog(
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${_index + 1} de ${_steps.length}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 12),
            CircleAvatar(
              radius: 32,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                step.icon,
                size: 32,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              step.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(step.description, textAlign: TextAlign.center),
            if (_index == _steps.length - 1) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => showCategoryManager(context, ref),
                icon: const Icon(Icons.tune),
                label: const Text('Agregar o quitar categorías'),
              ),
            ],
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (_index + 1) / _steps.length,
                minHeight: 5,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Saltar tour'),
        ),
        if (_index > 0)
          TextButton(
            onPressed: () => setState(() => _index--),
            child: const Text('Atrás'),
          ),
        FilledButton(
          onPressed: () {
            if (_index == _steps.length - 1) {
              Navigator.of(context).pop(true);
            } else {
              setState(() => _index++);
            }
          },
          child: Text(_index == _steps.length - 1 ? 'Empezar' : 'Siguiente'),
        ),
      ],
    );
  }
}
