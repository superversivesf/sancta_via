import 'package:bible_reading_app/providers/book_provider.dart';
import 'package:bible_reading_app/screens/chapter_selection/chapter_selection_screen.dart';
import 'package:bible_reading_app/screens/verse_selection/verse_selection_screen.dart';
import 'package:bible_data/bible_data.dart';
import 'package:bible_data_riverpod/bible_data_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';

/// The chapter and verse number tiles are fixed square grid cells. Their
/// numbers must never paint outside the tile at accessibility text scales
/// (see the Bible Explorer book-tile clipping report).
void main() {
  void expectNumberFits(WidgetTester tester, Finder number) {
    final Rect tileRect = tester.getRect(
      find.ancestor(of: number, matching: find.byType(Card)).first,
    );
    final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
      number,
    );
    final double requiredWidth = paragraph.computeMaxIntrinsicWidth(
      tileRect.height,
    );
    final bool scaleFitted = find
        .ancestor(of: number, matching: find.byType(FittedBox))
        .evaluate()
        .isNotEmpty;

    if (!scaleFitted) {
      expect(
        requiredWidth,
        lessThanOrEqualTo(tileRect.width + 0.1),
        reason:
            'the number cannot fit its tile at this text scale; either the '
            'tile must grow or the content must be scale-fitted',
      );
    } else {
      expect(
        requiredWidth,
        lessThanOrEqualTo(tileRect.width * 3),
        reason: 'a scale-fitted number must be shrinkable, not just huge',
      );
    }
  }

  testWidgets('chapter numbers fit their tiles at platform scale 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          currentLiturgicalColorProvider.overrideWith((ref) => null),
          chapterCountProvider.overrideWith((ref, params) async => 150),
        ],
        child: const MaterialApp(
          home: ChapterSelectionScreen(bookName: 'Psalms'),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> dragToBottom() async {
      for (var i = 0; i < 40; i++) {
        if (find.text('150').evaluate().isNotEmpty) return;
        await tester.drag(find.byType(GridView), const Offset(0, -400));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    expect(tester.takeException(), isNull);
    await dragToBottom();
    expectNumberFits(tester, find.text('150'));
  });

  testWidgets('verse numbers fit their tiles at platform scale 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          currentLiturgicalColorProvider.overrideWith((ref) => null),
          scriptureByReferenceProvider.overrideWith(
            (ref, params) async => ScriptureContent.found(
              reference: ScriptureReference.chapter('Psalms', 119),
              text: 'Psalms 119',
              translation: params.translation,
              verses: <BibleVerse>[
                for (var i = 1; i <= 176; i++)
                  BibleVerse(number: i, text: 'verse $i'),
              ],
            ),
          ),
        ],
        child: const MaterialApp(
          home: VerseSelectionScreen(bookName: 'Psalms', chapter: 119),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> dragToBottom() async {
      for (var i = 0; i < 60; i++) {
        if (find.text('176').evaluate().isNotEmpty) return;
        await tester.drag(find.byType(GridView), const Offset(0, -400));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    expect(tester.takeException(), isNull);
    await dragToBottom();
    expectNumberFits(tester, find.text('176'));
  });
}
