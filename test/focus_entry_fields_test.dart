import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flowpilot/app/theme.dart';
import 'package:flowpilot/data/local/database.dart';
import 'package:flowpilot/features/focus/focus_entry_fields.dart';

void main() {
  const category = Category(
    id: 'study',
    name: 'Preparación del examen de historia',
    color: 0,
  );
  const suggestion =
      'Repasar los apuntes de historia y preparar preguntas para la próxima clase.';

  for (final (brightness, scale) in [
    (Brightness.light, 1.0),
    (Brightness.dark, 2.0),
  ]) {
    testWidgets(
      'Long categories and suggestions fit at 320dp ($brightness, $scale×)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.reset);
        final note = TextEditingController();
        addTearDown(note.dispose);

        await tester.pumpWidget(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: MaterialApp(
                theme: brightness == Brightness.light
                    ? AppTheme.light()
                    : AppTheme.dark(),
                home: Scaffold(
                  body: ListView(
                    padding: const EdgeInsetsDirectional.all(16),
                    children: [
                      FocusCategoryPicker(
                        label: 'Categoría',
                        categories: const [category],
                        value: category.id,
                        onChanged: (_) {},
                      ),
                      const SizedBox(height: 16),
                      FocusCommentField(
                        controller: note,
                        label: 'Comentario',
                        hint: '¿En qué trabajaste?',
                      ),
                      FocusRecentComments(
                        comments: const [suggestion],
                        onSelected: (value) => note.text = value,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        final row = find.widgetWithText(TextButton, suggestion);
        await tester.ensureVisible(row);
        final rowRect = tester.getRect(row);
        final textRect = tester.getRect(find.text(suggestion));
        expect(
          tester.getRect(find.byType(TextField)).bottom,
          lessThan(rowRect.top),
        );
        expect(rowRect.height, greaterThanOrEqualTo(48));
        expect(rowRect.left, lessThanOrEqualTo(textRect.left));
        expect(rowRect.right, greaterThanOrEqualTo(textRect.right));
        expect(rowRect.bottom, greaterThanOrEqualTo(textRect.bottom));
        await tester.tap(row);
        await tester.pump();
        expect(note.text, suggestion);
      },
    );
  }
}
