import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/local/database.dart';
import '../../../data/repositories/reports_repository.dart';

class ReportsDashboard extends StatelessWidget {
  const ReportsDashboard({
    super.key,
    required this.snapshot,
    this.category,
    this.year,
  });

  final ReportsSnapshot snapshot;
  final Category? category;
  final int? year;

  @override
  Widget build(BuildContext context) {
    final colors = _ChartColors(Theme.of(context).colorScheme);
    final focusRatio = snapshot.totalMinutes == 0
        ? 0.0
        : (snapshot.focusMinutes / snapshot.totalMinutes).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DashboardHero(
          snapshot: snapshot,
          focusRatio: focusRatio,
          colors: colors,
        ),
        if (snapshot.focusInsights != null) ...[
          const SizedBox(height: 14),
          _FocusInsightsCard(insights: snapshot.focusInsights!),
        ],
        const SizedBox(height: 14),
        _ChartCard(
          title: category == null
              ? 'Tiempo por categoría'
              : 'Tiempo en ${category!.name}',
          subtitle: 'Dónde se concentró tu tiempo',
          icon: Icons.donut_small_rounded,
          child: snapshot.categoryMinutes.isEmpty
              ? const _ChartEmpty(
                  message: 'Sin tiempo categorizado en este periodo',
                )
              : _CategoryBars(values: snapshot.categoryMinutes, colors: colors),
        ),
        const SizedBox(height: 14),
        _ChartCard(
          title: 'Actividad diaria',
          subtitle: 'Tiempo registrado y tareas completadas',
          icon: Icons.bar_chart_rounded,
          child: _DailyActivityChart(snapshot: snapshot, colors: colors),
        ),
        const SizedBox(height: 14),
        _ChartCard(
          title: 'Mapa de consistencia',
          subtitle: 'Tu ritmo diario, como un calendario de contribuciones',
          icon: Icons.grid_view_rounded,
          child: _ActivityHeatmap(
            snapshot: snapshot,
            colors: colors,
            year: year,
          ),
        ),
        const SizedBox(height: 14),
        _ResponsiveCharts(
          first: _ChartCard(
            title: 'Rutinas',
            subtitle: 'Cumplimiento del periodo',
            icon: Icons.auto_awesome_rounded,
            child: _RoutineChart(snapshot: snapshot, colors: colors),
          ),
          second: _ChartCard(
            title: 'Balance de agenda',
            subtitle: 'Registrado frente a planificado',
            icon: Icons.track_changes_rounded,
            child: _ScheduleChart(snapshot: snapshot, colors: colors),
          ),
        ),
        const SizedBox(height: 14),
        _ChartCard(
          title: 'Actividad',
          subtitle: 'Tareas y sesiones de foco completadas',
          icon: Icons.insights_rounded,
          child: _ActivitySummary(snapshot: snapshot, colors: colors),
        ),
      ],
    );
  }
}

class _FocusInsightsCard extends StatelessWidget {
  const _FocusInsightsCard({required this.insights});

  final FocusInsights insights;

  @override
  Widget build(BuildContext context) {
    final period = switch (insights.bestTimeOfDay) {
      'Madrugada' => '00:00–06:00',
      'Mañana' => '06:00–12:00',
      'Tarde' => '12:00–18:00',
      'Noche' => '18:00–00:00',
      _ => '',
    };
    return _ChartCard(
      title: 'Patrones personales',
      subtitle: 'Últimos 90 días',
      icon: Icons.insights_outlined,
      child: insights.hasEnoughData
          ? Column(
              children: [
                _InsightRow(
                  label: 'Franja con más tiempo',
                  value: '${insights.bestTimeOfDay} · $period',
                ),
                const SizedBox(height: 10),
                _InsightRow(
                  label: 'Día con más tiempo',
                  value:
                      '${insights.bestWeekday} · ${insights.bestWeekdayAverageMinutes} min de media',
                ),
              ],
            )
          : Text(
              'Registra sesiones en al menos 5 días para detectar tus patrones.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ),
      const SizedBox(width: 12),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.snapshot,
    required this.focusRatio,
    required this.colors,
  });

  final ReportsSnapshot snapshot;
  final double focusRatio;
  final _ChartColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.primary, colors.primary.withValues(alpha: .78)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 430;
          final ring = _FocusRing(ratio: focusRatio, colors: colors);
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Resumen de productividad',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _hours(snapshot.totalMinutes),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'de tiempo registrado',
                style: TextStyle(
                  color: colors.onPrimary.withValues(alpha: .78),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeroPill(
                    icon: Icons.check_rounded,
                    label: '${snapshot.completedTasks} completadas',
                    colors: colors,
                  ),
                  _HeroPill(
                    icon: Icons.local_fire_department_rounded,
                    label: '${snapshot.pomodoroSessions} sesiones',
                    colors: colors,
                  ),
                ],
              ),
            ],
          );
          return compact
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: details),
                    const SizedBox(width: 12),
                    ring,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: details),
                    const SizedBox(width: 20),
                    ring,
                  ],
                );
        },
      ),
    );
  }

  static String _hours(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }
}

class _FocusRing extends StatelessWidget {
  const _FocusRing({required this.ratio, required this.colors});

  final double ratio;
  final _ChartColors colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(104),
            painter: _RingPainter(
              ratio: ratio,
              track: colors.onPrimary.withValues(alpha: .2),
              value: colors.onPrimary,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(ratio * 100).round()}%',
                style: TextStyle(
                  color: colors.onPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'foco',
                style: TextStyle(
                  color: colors.onPrimary.withValues(alpha: .78),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: Icon(
                      icon,
                      size: 19,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class _CategoryBars extends StatelessWidget {
  const _CategoryBars({required this.values, required this.colors});

  final Map<String, int> values;
  final _ChartColors colors;

  @override
  Widget build(BuildContext context) {
    final entries = values.entries.take(6).toList();
    final maxValue = entries.map((e) => e.value).fold<int>(0, math.max);
    final total = values.values.fold<int>(0, (sum, value) => sum + value);
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          _BarRow(
            label: entries[i].key,
            value:
                '${_hours(entries[i].value)} · '
                '${total == 0 ? 0 : (entries[i].value * 100 / total).round()}%',
            fraction: maxValue == 0 ? 0 : entries[i].value / maxValue,
            color: colors.palette[i % colors.palette.length],
          ),
          if (i < entries.length - 1) const SizedBox(height: 13),
        ],
      ],
    );
  }

  static String _hours(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
  });

  final String label;
  final String value;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Stack(
            children: [
              Container(height: 10, color: muted),
              FractionallySizedBox(
                widthFactor: fraction.clamp(.02, 1),
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoutineChart extends StatelessWidget {
  const _RoutineChart({required this.snapshot, required this.colors});

  final ReportsSnapshot snapshot;
  final _ChartColors colors;

  @override
  Widget build(BuildContext context) {
    final rate = snapshot.routineCompletionRate.clamp(0.0, 1.0);
    return Row(
      children: [
        SizedBox(
          width: 84,
          height: 84,
          child: CustomPaint(
            painter: _RingPainter(
              ratio: rate,
              track: colors.muted,
              value: colors.accent,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${(rate * 100).round()}%',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                '${snapshot.completedRoutineCount} de ${snapshot.plannedRoutineCount} rutinas',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text(
                '${_hours(snapshot.completedRoutineMinutes)} cumplidos',
                style: TextStyle(
                  color: colors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyActivityChart extends StatelessWidget {
  const _DailyActivityChart({required this.snapshot, required this.colors});

  final ReportsSnapshot snapshot;
  final _ChartColors colors;

  @override
  Widget build(BuildContext context) {
    final days = <DateTime>{
      ...snapshot.dailyMinutes.keys,
      ...snapshot.dailyTaskCompletions.keys,
    }.toList()..sort();
    final visibleDays = days.length > 14
        ? days.sublist(days.length - 14)
        : days;
    if (visibleDays.isEmpty) {
      return const _ChartEmpty(message: 'Aún no hay actividad registrada');
    }
    final maxMinutes = visibleDays
        .map((day) => snapshot.dailyMinutes[day] ?? 0)
        .fold<int>(0, math.max);
    return Semantics(
      label: 'Actividad diaria: ${visibleDays.length} días',
      child: SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final day in visibleDays)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${snapshot.dailyTaskCompletions[day] ?? 0}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: maxMinutes == 0
                                ? .02
                                : ((snapshot.dailyMinutes[day] ?? 0) /
                                          maxMinutes)
                                      .clamp(.02, 1),
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${day.day}/${day.month}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActivityHeatmap extends StatelessWidget {
  const _ActivityHeatmap({
    required this.snapshot,
    required this.colors,
    this.year,
  });

  final ReportsSnapshot snapshot;
  final _ChartColors colors;
  final int? year;

  @override
  Widget build(BuildContext context) {
    final activity = <DateTime, int>{};
    for (final day in {
      ...snapshot.dailyMinutes.keys,
      ...snapshot.dailyTaskCompletions.keys,
    }) {
      activity[day] =
          (snapshot.dailyMinutes[day] ?? 0) +
          (snapshot.dailyTaskCompletions[day] ?? 0) * 10;
    }
    final sorted = activity.keys.toList()..sort();
    var start = sorted.isEmpty
        ? DateTime(year ?? DateTime.now().year)
        : sorted.first;
    var end = sorted.isEmpty ? start : sorted.last;
    if (year != null) {
      start = DateTime(year!);
      end = DateTime(year! + 1).subtract(const Duration(days: 1));
    }
    start = start.subtract(Duration(days: start.weekday - 1));
    end = end.add(Duration(days: 7 - end.weekday));
    final totalDays = end.difference(start).inDays + 1;
    final weeks = (totalDays / 7).ceil();
    final maxValue = activity.values.fold<int>(0, math.max);
    const gap = 3.0;

    return Semantics(
      label: 'Mapa de consistencia de ${activity.length} días',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // Fit every week in the card instead of letting a fixed 15px
              // cell size make the year extend past the available viewport.
              final cellSize = math.min(
                15.0,
                ((constraints.maxWidth - gap * (weeks - 1)) / weeks - gap)
                    .clamp(4.0, 15.0),
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var week = 0; week < weeks; week++)
                    Expanded(
                      child: Column(
                        children: [
                          SizedBox(
                            height: 18,
                            child: week % 4 == 0
                                ? FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      _monthLabel(
                                        start.add(Duration(days: week * 7)),
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                  )
                                : null,
                          ),
                          for (var weekday = 0; weekday < 7; weekday++)
                            Padding(
                              padding: EdgeInsets.only(bottom: gap),
                              child: Center(
                                child: _HeatCell(
                                  date: start.add(
                                    Duration(days: week * 7 + weekday),
                                  ),
                                  value:
                                      activity[start.add(
                                        Duration(days: week * 7 + weekday),
                                      )] ??
                                      0,
                                  minutes:
                                      snapshot.dailyMinutes[start.add(
                                        Duration(days: week * 7 + weekday),
                                      )] ??
                                      0,
                                  taskCount:
                                      snapshot.dailyTaskCompletions[start.add(
                                        Duration(days: week * 7 + weekday),
                                      )] ??
                                      0,
                                  maxValue: maxValue,
                                  size: cellSize,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Menos', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(width: 6),
              for (final level in [0, 1, 2, 3, 4]) ...[
                _HeatLegendCell(
                  color: _heatColor(colors.primary, level / 4),
                  size: 12,
                ),
                const SizedBox(width: 3),
              ],
              Text('Más', style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }

  String _monthLabel(DateTime date) {
    const labels = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    return labels[date.month - 1];
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({
    required this.date,
    required this.value,
    required this.minutes,
    required this.taskCount,
    required this.maxValue,
    required this.size,
    required this.color,
  });

  final DateTime date;
  final int value;
  final int minutes;
  final int taskCount;
  final int maxValue;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final activityLabel = value == 0
        ? 'Sin actividad'
        : [
            if (minutes > 0) '$minutes min',
            if (taskCount > 0)
              '$taskCount ${taskCount == 1 ? 'tarea' : 'tareas'}',
          ].join(' · ');
    return Tooltip(
      message: '${date.day}/${date.month}: $activityLabel',
      child: _HeatLegendCell(
        color: _heatColor(color, maxValue == 0 ? 0 : value / maxValue),
        size: size,
        semanticLabel: '${date.day}/${date.month}: $activityLabel',
      ),
    );
  }
}

class _HeatLegendCell extends StatelessWidget {
  const _HeatLegendCell({
    required this.color,
    required this.size,
    this.semanticLabel,
  });

  final Color color;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

Color _heatColor(Color color, double ratio) {
  if (ratio <= 0) {
    return color.withValues(alpha: .09);
  }
  final alpha = (.2 + ratio.clamp(0.0, 1.0) * .8).clamp(.2, 1.0);
  return color.withValues(alpha: alpha);
}

class _ScheduleChart extends StatelessWidget {
  const _ScheduleChart({required this.snapshot, required this.colors});

  final ReportsSnapshot snapshot;
  final _ChartColors colors;

  @override
  Widget build(BuildContext context) {
    final maxValue = math.max(
      snapshot.totalMinutes,
      snapshot.plannedScheduleMinutes,
    );
    return Column(
      children: [
        _BarRow(
          label: 'Registrado',
          value: _hours(snapshot.totalMinutes),
          fraction: maxValue == 0 ? 0 : snapshot.totalMinutes / maxValue,
          color: colors.primary,
        ),
        const SizedBox(height: 16),
        _BarRow(
          label: 'Planificado',
          value: _hours(snapshot.plannedScheduleMinutes),
          fraction: maxValue == 0
              ? 0
              : snapshot.plannedScheduleMinutes / maxValue,
          color: colors.secondary,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            _signedHours(
              snapshot.totalMinutes - snapshot.plannedScheduleMinutes,
            ),
            style: TextStyle(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivitySummary extends StatelessWidget {
  const _ActivitySummary({required this.snapshot, required this.colors});

  final ReportsSnapshot snapshot;
  final _ChartColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActivityTile(
            icon: Icons.check_circle_rounded,
            label: 'Completadas',
            value: '${snapshot.completedTasks}',
            color: colors.accent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActivityTile(
            icon: Icons.pending_actions_rounded,
            label: 'Pendientes',
            value: '${snapshot.pendingTasks}',
            color: colors.secondary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActivityTile(
            icon: Icons.timer_rounded,
            label: 'Pomodoro',
            value: _hours(snapshot.pomodoroMinutes),
            color: colors.primary,
          ),
        ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _ResponsiveCharts extends StatelessWidget {
  const _ResponsiveCharts({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(children: [first, const SizedBox(height: 14), second]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 14),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

class _ChartEmpty extends StatelessWidget {
  const _ChartEmpty({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Text(message),
  );
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.icon,
    required this.label,
    required this.colors,
  });
  final IconData icon;
  final String label;
  final _ChartColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.onPrimary.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: colors.onPrimary),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.onPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.ratio,
    required this.track,
    required this.value,
  });
  final double ratio;
  final Color track;
  final Color value;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * .11;
    final rect = Offset.zero & size;
    final inset = stroke / 2;
    final arcRect = rect.deflate(inset);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    paint.color = track;
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2, false, paint);
    paint.color = value;
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * ratio, false, paint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.track != track ||
      oldDelegate.value != value;
}

class _ChartColors {
  _ChartColors(ColorScheme scheme)
    : primary = scheme.primary,
      secondary = scheme.secondary,
      accent = scheme.tertiary,
      onPrimary = scheme.onPrimary,
      muted = scheme.surfaceContainerHighest,
      palette = [
        scheme.primary,
        scheme.secondary,
        scheme.tertiary,
        scheme.error,
        scheme.inversePrimary,
      ];

  final Color primary;
  final Color secondary;
  final Color accent;
  final Color onPrimary;
  final Color muted;
  final List<Color> palette;
}

String _hours(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return h > 0 ? '${h}h ${m}m' : '${m}m';
}

String _signedHours(int minutes) {
  if (minutes == 0) return '0m';
  return minutes > 0 ? '+${_hours(minutes)}' : '-${_hours(-minutes)}';
}
