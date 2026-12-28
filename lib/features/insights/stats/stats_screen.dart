import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import 'dart:typed_data';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/local/database.dart';
import '../../settings/categories/category_manager.dart';
import '../../../data/repositories/reports_repository.dart';
import '../../../shared/widgets.dart';
import 'reports_charts.dart';

enum _Range { today, week, month, year, custom }

class StatsView extends ConsumerStatefulWidget {
  const StatsView({super.key});

  @override
  ConsumerState<StatsView> createState() => _StatsViewState();
}

class _StatsViewState extends ConsumerState<StatsView> {
  late final DateTime _now = DateTime.now();
  _Range _range = _Range.today;
  DateTime? _customStart;
  DateTime? _customEnd;
  String? _categoryId;

  ({DateTime start, DateTime end}) get _bounds {
    final now = _now;
    DateTime bounded(DateTime end) => end.isAfter(now) ? now : end;
    switch (_range) {
      case _Range.today:
        return (start: startOfDay(now), end: bounded(endOfDay(now)));
      case _Range.week:
        final start = startOfWeek(now);
        return (
          start: start,
          end: bounded(
            start.add(
              const Duration(days: 6, hours: 23, minutes: 59, seconds: 59),
            ),
          ),
        );
      case _Range.month:
        return (
          start: startOfMonth(now),
          end: bounded(DateTime(now.year, now.month + 1, 0, 23, 59, 59)),
        );
      case _Range.year:
        return (
          start: DateTime(now.year),
          end: bounded(
            DateTime(now.year + 1).subtract(const Duration(seconds: 1)),
          ),
        );
      case _Range.custom:
        return (
          start: _customStart ?? startOfDay(now),
          end: bounded(
            _customEnd == null ? endOfDay(now) : endOfDay(_customEnd!),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bounds = _bounds;
    final categories =
        ref.watch(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    final selectedCategoryId = categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : null;
    final filter = (
      start: bounds.start,
      end: bounds.end,
      categoryId: selectedCategoryId,
    );
    final report = ref.watch(reportsSnapshotProvider(filter));
    final selectedCategory = categories
        .where((category) => category.id == selectedCategoryId)
        .firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        const ModuleHeader(title: 'Reportes'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SegmentedButton<_Range>(
                segments: const [
                  ButtonSegment(value: _Range.today, label: Text('Hoy')),
                  ButtonSegment(value: _Range.week, label: Text('Semana')),
                  ButtonSegment(value: _Range.month, label: Text('Mes')),
                  ButtonSegment(value: _Range.year, label: Text('Año')),
                ],
                selected: {_range == _Range.custom ? _Range.year : _range},
                onSelectionChanged: (selected) => setState(() {
                  _range = selected.first;
                }),
              ),
            ),
            IconButton(
              tooltip: 'Elegir periodo',
              icon: Icon(
                Icons.date_range,
                color: _range == _Range.custom
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              onPressed: _pickRange,
            ),
            IconButton(
              tooltip: 'Gestionar categorías',
              icon: const Icon(Icons.category_outlined),
              onPressed: () => showCategoryManager(context, ref),
            ),
            IconButton(
              tooltip: 'Configuración',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push(AppRouter.settings),
            ),
            IconButton(
              tooltip: 'Exportar reporte CSV',
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: () => _exportReport(
                ReportFilter(
                  start: bounds.start,
                  end: bounds.end,
                  categoryId: selectedCategoryId,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String?>(
          initialValue: selectedCategoryId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Categoría del reporte',
            prefixIcon: Icon(Icons.label_outline),
          ),
          items: [
            const DropdownMenuItem(
              value: null,
              child: Text('Todas las categorías'),
            ),
            for (final category in categories)
              DropdownMenuItem(
                value: category.id,
                child: Text(category.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) => setState(() => _categoryId = value),
        ),
        if (_range == _Range.custom && _customStart != null) ...[
          const SizedBox(height: 6),
          Text(
            '${formatDate(_customStart!)} - ${formatDate(_customEnd ?? _customStart!)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 16),
        report.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text('No se pudo cargar el reporte: $error'),
          data: (snapshot) => _ReportContent(
            snapshot: snapshot,
            category: selectedCategory,
            year: _range == _Range.year ? _now.year : null,
          ),
        ),
      ],
    );
  }

  Future<void> _pickRange() async {
    final now = _now;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange: DateTimeRange(
        start: _customStart ?? startOfDay(now),
        end: _customEnd ?? endOfDay(now),
      ),
    );
    if (picked == null) return;
    setState(() {
      _range = _Range.custom;
      _customStart = picked.start;
      _customEnd = picked.end;
    });
  }

  Future<void> _exportReport(ReportFilter filter) async {
    try {
      final snapshot = await ref.read(reportsRepositoryProvider).load(filter);
      final buffer = StringBuffer(
        'tipo,fecha,valor\n'
        'resumen,tiempo_registrado,${snapshot.totalMinutes}\n'
        'resumen,tiempo_foco,${snapshot.focusMinutes}\n'
        'resumen,tareas_completadas,${snapshot.completedTasks}\n'
        'resumen,tareas_pendientes,${snapshot.pendingTasks}\n',
      );
      for (final entry in snapshot.dailyMinutes.entries) {
        buffer.writeln(
          'tiempo_diario,${entry.key.toIso8601String()},${entry.value}',
        );
      }
      for (final entry in snapshot.dailyTaskCompletions.entries) {
        buffer.writeln(
          'tareas_diarias,${entry.key.toIso8601String()},${entry.value}',
        );
      }
      final file = XFile.fromData(
        Uint8List.fromList(buffer.toString().codeUnits),
        mimeType: 'text/csv',
        name:
            'flowpilot-reporte-${DateTime.now().toIso8601String().substring(0, 10)}.csv',
      );
      await SharePlus.instance.share(ShareParams(files: [file]));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo exportar el reporte: $error')),
      );
    }
  }
}

class _ReportContent extends StatelessWidget {
  const _ReportContent({required this.snapshot, this.category, this.year});

  final ReportsSnapshot snapshot;
  final Category? category;
  final int? year;

  @override
  Widget build(BuildContext context) {
    return ReportsDashboard(snapshot: snapshot, category: category, year: year);
  }
}

final reportsSnapshotProvider =
    FutureProvider.family<
      ReportsSnapshot,
      ({DateTime start, DateTime end, String? categoryId})
    >((ref, filter) {
      return ref
          .watch(reportsRepositoryProvider)
          .load(
            ReportFilter(
              start: filter.start,
              end: filter.end,
              categoryId: filter.categoryId,
            ),
          );
    });
