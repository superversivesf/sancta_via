import 'package:bible_reading_app/providers/book_provider.dart';
import 'package:bible_reading_app/screens/bible_lookup/bible_lookup_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';

void main() {
  for (final size in <Size>[const Size(360, 800), const Size(412, 915)]) {
    testWidgets('book tiles grow with the accessibility text scale at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            currentLiturgicalColorProvider.overrideWith((ref) => null),
            chapterCountProvider.overrideWith((ref, params) async => 50),
          ],
          child: const MaterialApp(home: BibleLookupScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final title = find.text('Genesis');
      final count = find.text('50 chapters').first;
      final card = find.ancestor(of: title, matching: find.byType(Card));
      final Rect cardRect = tester.getRect(card);
      final Rect titleRect = tester.getRect(title);
      final Rect countRect = tester.getRect(count);

      expect(tester.takeException(), isNull);
      expect(
        cardRect.height,
        greaterThanOrEqualTo(80),
        reason:
            'a 1.5x text scale must leave room for a two-line title and '
            'chapter count on a ${size.width}dp-wide phone',
      );
      expect(
        titleRect.height,
        greaterThanOrEqualTo(18),
        reason: 'the title must not be squeezed into a short flex slot',
      );
      expect(countRect.height, greaterThanOrEqualTo(16));
      expect(countRect.bottom, lessThanOrEqualTo(cardRect.bottom));
    });
  }
}
