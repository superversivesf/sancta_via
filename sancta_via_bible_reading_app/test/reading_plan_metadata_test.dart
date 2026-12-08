import 'dart:io';

import 'package:bible_data/bible_data.dart';
import 'package:bible_reading_app/models/reading_plan.dart';
import 'package:bible_reading_app/providers/reading_plan_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('BibleChapterCatalog matches the bundled database', () {
    late Database db;

    setUp(() async {
      final asset = File('assets/bibles.db');
      expect(asset.existsSync(), isTrue, reason: 'run from the app package');
      db = await databaseFactoryFfi.openDatabase(asset.absolute.path);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'every collection book and chapter count matches every translation',
      () async {
        for (final translation in BibleTranslation.values) {
          final rows = await db.query(
            'books',
            columns: ['book_name', 'chapter_count'],
            where: 'translation_id = ?',
            whereArgs: [translation.id],
          );
          final dbCounts = <String, int>{
            for (final row in rows)
              row['book_name'] as String: row['chapter_count'] as int,
          };

          for (final collection in BookCollection.values) {
            for (final book in collection.bookNames) {
              final canonical = BookNameNormalizer.toDatabaseFormat(book);
              expect(
                dbCounts[canonical],
                isNotNull,
                reason:
                    '$book (${collection.name}) missing from ${translation.id}',
              );
              expect(
                BibleChapterCatalog.chapterCount(book, translation),
                dbCounts[canonical],
                reason: '$book chapter count in ${translation.id}',
              );
            }
          }
        }
      },
    );
  });

  group('ReadingPlan.progressPercentage', () {
    ReadingPlan planWith({
      required String currentBook,
      required int currentChapter,
      required int bookIndex,
      bool isCompleted = false,
    }) {
      final counts = BibleChapterCatalog.forTranslation(BibleTranslation.cpdv);
      return ReadingPlan(
        id: 'plan',
        name: 'Plan',
        collection: BookCollection.psalmsProverbs,
        progress: ReadingProgress(
          currentBook: currentBook,
          currentChapter: currentChapter,
          bookIndex: bookIndex,
          books: const ['Psalms', 'Proverbs'],
          chapterCounts: counts,
          isCompleted: isCompleted,
        ),
        createdAt: DateTime(2026),
      );
    }

    test('starts at zero', () {
      final plan = planWith(
        currentBook: 'Psalms',
        currentChapter: 1,
        bookIndex: 0,
      );
      expect(plan.progressPercentage, 0);
    });

    test('grows after a chapter is completed', () {
      final plan = planWith(
        currentBook: 'Psalms',
        currentChapter: 2,
        bookIndex: 0,
      );
      expect(plan.progressPercentage, closeTo(1 / 181, 0.000001));
    });

    test('does not decrease across a book boundary', () {
      final psalms = planWith(
        currentBook: 'Psalms',
        currentChapter: 150,
        bookIndex: 0,
      );
      final proverbs = planWith(
        currentBook: 'Proverbs',
        currentChapter: 1,
        bookIndex: 1,
      );
      expect(
        proverbs.progressPercentage,
        greaterThanOrEqualTo(psalms.progressPercentage),
      );
    });

    test('reaches exactly one only when complete', () {
      final reading = planWith(
        currentBook: 'Proverbs',
        currentChapter: 31,
        bookIndex: 1,
      );
      final completed = planWith(
        currentBook: 'Proverbs',
        currentChapter: 31,
        bookIndex: 1,
        isCompleted: true,
      );
      expect(reading.progressPercentage, lessThan(1));
      expect(completed.progressPercentage, 1);
    });
  });

  group('ReadingPlanManagerNotifier chapter counts', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(const {});
    });

    test(
      'new plans capture translation-specific counts and use them to advance',
      () async {
        final notifier = ReadingPlanManagerNotifier(
          chapterCounts: () =>
              BibleChapterCatalog.forTranslation(BibleTranslation.drc),
        );
        addTearDown(notifier.dispose);
        await Future<void>.delayed(Duration.zero);

        final books = BookCollection.history.bookNames;
        final plan = ReadingPlan(
          id: 'history',
          name: 'History',
          collection: BookCollection.history,
          progress: ReadingProgress(
            currentBook: 'Esther',
            currentChapter: 15,
            bookIndex: books.indexOf('Esther'),
            books: books,
          ),
          createdAt: DateTime(2026),
        );

        await notifier.createPlan(plan);
        final stored = notifier.state.plans.single;
        expect(stored.progress.chapterCounts['Esther'], 16);

        await notifier.advancePlan(plan.id);
        final advanced = notifier.state.plans.single.progress;
        expect(advanced.currentBook, 'Esther');
        expect(advanced.currentChapter, 16);
      },
    );

    test('loadOnStart false keeps deterministic preview state', () async {
      final notifier = ReadingPlanManagerNotifier(loadOnStart: false);
      addTearDown(notifier.dispose);
      final previewManager = ReadingPlanManager(
        plans: const <ReadingPlan>[],
        lastUpdated: DateTime(2026),
        hasReadAnythingToday: true,
        lastResetDate: DateTime(2026),
      );

      notifier.state = previewManager;
      await Future<void>.delayed(Duration.zero);

      expect(notifier.state, same(previewManager));
    });

    test(
      'createPlan stamps the selected translation over start defaults',
      () async {
        final notifier = ReadingPlanManagerNotifier(
          chapterCounts: () =>
              BibleChapterCatalog.forTranslation(BibleTranslation.drc),
        );
        addTearDown(notifier.dispose);
        await Future<void>.delayed(Duration.zero);

        final books = BookCollection.history.bookNames;
        await notifier.createPlan(
          ReadingPlan(
            id: 'history',
            name: 'History',
            collection: BookCollection.history,
            progress: ReadingProgress.start(BookCollection.history),
            createdAt: DateTime(2026),
          ),
        );

        final stored = notifier.state.plans.single.progress;
        expect(stored.chapterCounts['Esther'], 16);
        expect(stored.books, books);
      },
    );
  });

  group('ReadingProgress legacy migration', () {
    test('canonicalizes legacy book names and chapter-count keys', () {
      final progress = ReadingProgress.fromJson(<String, dynamic>{
        'currentBook': 'Song of Songs',
        'currentChapter': 2,
        'bookIndex': 4,
        'books': <String>[
          'Job',
          'Psalms',
          'Proverbs',
          'Ecclesiastes',
          'Song of Songs',
        ],
        'chapterCounts': <String, int>{'Song of Songs': 8},
      });

      expect(progress.currentBook, 'Song of Solomon');
      expect(progress.books.last, 'Song of Solomon');
      expect(progress.chapterCounts, <String, int>{'Song of Solomon': 8});
    });
  });
}
