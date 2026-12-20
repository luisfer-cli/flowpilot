import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/local/database.dart';
import '../../data/repositories/reports_repository.dart';

class ReportsDashboard extends StatelessWidget {
  const ReportsDashboard({super.key, required this.snapshot, this.category});

  final ReportsSnapshot snapshot;
  final Category? category;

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
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          _BarRow(
            label: entries[i].key,
            value: _hours(entries[i].value),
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
            Text(
              label,
              style: TextStyle(
                color: colors.onPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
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
