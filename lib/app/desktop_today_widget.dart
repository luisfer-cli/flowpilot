import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../features/planning/tasks/task_providers.dart';

/// A persistent companion panel for wide desktop layouts. It is intentionally
/// the same compact information model used by the Android widget.
class DesktopTodayWidget extends ConsumerWidget {
  const DesktopTodayWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = DateTime.now();
    final tasks = ref
        .watch(
          tasksForDayProvider(DateTime(today.year, today.month, today.day)),
        )
        .valueOrNull;
    final open =
        tasks
            ?.where((task) => task.status != kStatusCompleted)
            .take(4)
            .toList() ??
        const [];
    final completed =
        tasks?.where((task) => task.status == kStatusCompleted).length ?? 0;
    return Card(
      margin: const EdgeInsets.fromLTRB(0, 16, 16, 16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'FlowPilot · Hoy',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text('$completed de ${tasks?.length ?? 0} completadas'),
            const Divider(height: 24),
            if (open.isEmpty)
              const Text('Todo despejado')
            else
              for (final task in open)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    '• ${task.title}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
