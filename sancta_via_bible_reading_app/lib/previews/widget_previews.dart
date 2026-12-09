import 'package:bible_data/bible_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reading_plan.dart';
import '../providers/reading_plan_provider.dart';
import '../providers/text_scaling_provider.dart';
import '../screens/reading_plan/reading_plan_screen.dart';

class _PreviewReadingPlanNotifier extends ReadingPlanManagerNotifier {
  _PreviewReadingPlanNotifier(ReadingPlanManager manager)
    : super(loadOnStart: false) {
    state = manager;
  }
}

ReadingPlanManager _previewManager() {
  final books = BookCollection.gospels.bookNames;
  return ReadingPlanManager(
    plans: <ReadingPlan>[
      ReadingPlan(
        id: 'gospels-preview',
        name: 'Gospels',
        collection: BookCollection.gospels,
        progress: ReadingProgress(
          currentBook: 'Mark',
          currentChapter: 3,
          bookIndex: books.indexOf('Mark'),
          books: books,
          chapterCounts: BibleChapterCatalog.forTranslation(
            BibleTranslation.cpdv,
          ),
        ),
        createdAt: DateTime(2026, 1, 1),
      ),
    ],
    lastUpdated: DateTime(2026, 1, 1),
    hasReadAnythingToday: false,
    lastResetDate: DateTime(2026, 1, 1),
  );
}

@Preview(name: 'Active plan', group: 'Reading plans', size: Size(390, 844))
Widget readingPlanPreview() {
  return ProviderScope(
    overrides: <Override>[
      readingPlanManagerProvider.overrideWith(
        (ref) => _PreviewReadingPlanNotifier(_previewManager()),
      ),
      textScaleProvider.overrideWith(
        (ref) => const TextScaling(baseFontSize: 18),
      ),
    ],
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: const ReadingPlanScreen(),
    ),
  );
}

@Preview(
  name: 'Large text',
  group: 'Reading plans',
  size: Size(390, 844),
  textScaleFactor: 1.5,
)
Widget readingPlanLargeTextPreview() => readingPlanPreview();
