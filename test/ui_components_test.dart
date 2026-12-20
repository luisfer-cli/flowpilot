import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowpilot/app/theme.dart';
import 'package:flowpilot/shared/widgets.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('Shared components render at compact width ($brightness)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: brightness == Brightness.light
              ? ThemeMode.light
              : ThemeMode.dark,
          home: Scaffold(
            appBar: AppBar(title: const Text('FlowPilot')),
            body: ListView(
              padding: const EdgeInsets.all(AppSpace.md),
              children: [
                const SectionHeader(
                  'Tu progreso',
                  icon: Icons.insights_outlined,
                  trailing: Text('Esta semana'),
                ),
                const SizedBox(height: AppSpace.sm),
                const StatTile(
                  label: 'Tiempo de concentración',
                  value: '12 h 40 min',
                  icon: Icons.timer_outlined,
                ),
                const SizedBox(height: AppSpace.md),
                const TextField(
                  decoration: InputDecoration(
                    labelText: 'Nueva tarea',
                    prefixIcon: Icon(Icons.add_task),
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Row(
                  children: [
                    FilledButton(
                      onPressed: () {},
                      child: const Text('Guardar'),
                    ),
                    const SizedBox(width: AppSpace.xs),
                    OutlinedButton(
                      onPressed: () {},
                      child: const Text('Cancelar'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                const EmptyState(
                  icon: Icons.check_circle_outline,
                  title: 'Todo al día',
                  subtitle: 'Cuando añadas tareas, aparecerán aquí.',
                  compact: true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Tu progreso'), findsOneWidget);
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/shared_components_${brightness.name}.png'),
      );
    });
  }

  testWidgets('Shared components fit enlarged text on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: const Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(AppSpace.md),
                child: Column(
                  children: [
                    SectionHeader(
                      'Tiempo de concentración esta semana',
                      trailing: Text('Últimos 7 días'),
                    ),
                    SizedBox(height: AppSpace.md),
                    StatTile(
                      label: 'Sesiones de concentración completadas',
                      value: '123 h 40 min',
                      icon: Icons.timer_outlined,
                    ),
                    EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'Tu bandeja está al día',
                      subtitle: 'Las tareas nuevas aparecerán aquí.',
                      compact: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
