import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' show Value;

import '../../../app/providers.dart';
import '../../../core/constants.dart';
import '../../../core/utils/id.dart';
import '../../../data/local/database.dart';

/// Captures the common "title tomorrow at 10 #tag" input without requiring a
/// full task form. The parser is deliberately conservative: unknown tokens
/// remain part of the title instead of being silently discarded.
Future<void> showQuickCapture(BuildContext context, WidgetRef ref) async {
  final controller = TextEditingController();
  final created = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Captura rápida'),
      content: TextField(
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(
          hintText: 'Ej. Preparar informe mañana a las 10 #trabajo',
          prefixIcon: Icon(Icons.flash_on_outlined),
        ),
        onSubmitted: (_) => Navigator.pop(context, true),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Crear'),
        ),
      ],
    ),
  );
  if (created != true || controller.text.trim().isEmpty) {
    controller.dispose();
    return;
  }

  final parsed = parseQuickCapture(controller.text);
  await ref
      .read(taskRepositoryProvider)
      .insert(
        TasksCompanion.insert(
          id: generateId(),
          title: parsed.title,
          status: const Value(kStatusPending),
          priority: Value(parsed.priority),
          dueDate: Value(parsed.dueDate),
          estimatedMinutes: Value(parsed.estimatedMinutes),
        ),
      );
  controller.dispose();
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Tarea creada: ${parsed.title}')));
  }
}

({String title, DateTime? dueDate, int priority, int? estimatedMinutes})
parseQuickCapture(String input, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  var title = input.trim();
  DateTime? dueDate;
  final lower = title.toLowerCase();

  if (lower.contains('pasado mañana')) {
    dueDate = DateTime(reference.year, reference.month, reference.day + 2, 9);
    title = title.replaceFirst(
      RegExp('pasado mañana', caseSensitive: false),
      '',
    );
  } else if (lower.contains('mañana')) {
    dueDate = DateTime(reference.year, reference.month, reference.day + 1, 9);
    title = title.replaceFirst(RegExp('mañana', caseSensitive: false), '');
  } else if (lower.contains('hoy')) {
    dueDate = DateTime(reference.year, reference.month, reference.day, 17);
    title = title.replaceFirst(RegExp('hoy', caseSensitive: false), '');
  }

  final time = RegExp(r'\ba las (\d{1,2})(?::(\d{2}))?\b').firstMatch(lower);
  if (time != null) {
    final hour = int.parse(time.group(1)!);
    final minute = int.tryParse(time.group(2) ?? '0') ?? 0;
    final base = dueDate ?? reference;
    dueDate = DateTime(base.year, base.month, base.day, hour, minute);
    title = title.replaceFirst(time.group(0)!, '');
  }

  final duration = RegExp(r'\b(\d+)\s*(min|mins|minutos|h|hora|horas)\b')
      .firstMatch(lower);
  int? estimatedMinutes;
  if (duration != null) {
    final amount = int.parse(duration.group(1)!);
    estimatedMinutes = duration.group(2)!.startsWith('h')
        ? amount * 60
        : amount;
    title = title.replaceFirst(duration.group(0)!, '');
  }

  final priority = RegExp(r'\b(alta|urgente|!!)\b').hasMatch(lower) ? 2 : 0;
  title = title
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'\s+([,.])'), r'$1')
      .trim();
  return (
    title: title.isEmpty ? 'Nueva tarea' : title,
    dueDate: dueDate,
    priority: priority,
    estimatedMinutes: estimatedMinutes,
  );
}

String formatQuickCaptureDate(DateTime date) =>
    DateFormat('dd/MM HH:mm').format(date);
