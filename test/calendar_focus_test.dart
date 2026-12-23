import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flowpilot/app/providers.dart';
import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/features/planning/calendar/calendar_screen.dart';

void main() {
  testWidgets('today agenda centers the time grid around now', (tester) async {
    final db = FlowPilotDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 300,
              child: TimeBlockGrid(date: DateTime.now()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final grid = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    final position = grid.controller!.position;
    final currentMinute = DateTime.now().hour * 60 + DateTime.now().minute;
    final currentOffset = 8 + currentMinute.toDouble();
    expect(
      (currentOffset - position.pixels),
      closeTo(position.viewportDimension / 2, 2),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await db.close();
  });
}
