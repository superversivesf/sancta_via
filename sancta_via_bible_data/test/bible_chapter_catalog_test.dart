import 'package:bible_data/bible_data.dart';
import 'package:test/test.dart';

void main() {
  group('BibleChapterCatalog', () {
    test('uses canonical bundled book names', () {
      expect(BibleChapterCatalog.hasBook('Song of Songs'), isFalse);
      expect(BibleChapterCatalog.hasBook('Song of Solomon'), isTrue);
    });

    test('every mapped book has a positive chapter count', () {
      for (final book in BibleBookMapping.allBooks) {
        expect(
          BibleChapterCatalog.chapterCount(book.name, BibleTranslation.cpdv),
          isNotNull,
          reason: '${book.name} must have a chapter count',
        );
        expect(
          BibleChapterCatalog.chapterCount(book.name, BibleTranslation.cpdv),
          greaterThan(0),
        );
      }
    });

    test('matches translation-specific deuterocanonical chapter counts', () {
      expect(
        BibleChapterCatalog.chapterCount('Daniel', BibleTranslation.cpdv),
        14,
      );
      expect(
        BibleChapterCatalog.chapterCount('Esther', BibleTranslation.cpdv),
        15,
      );
      expect(
        BibleChapterCatalog.chapterCount('Esther', BibleTranslation.drc),
        16,
      );
      expect(
        BibleChapterCatalog.chapterCount('Esther', BibleTranslation.engwebc),
        10,
      );
    });
  });
}
