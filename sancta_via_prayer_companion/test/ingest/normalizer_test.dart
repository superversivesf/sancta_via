import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/src/ingest/normalizer.dart';

void main() {
  RawPrayer raw(String id, String title, String text) => RawPrayer(
    id: id,
    title: title,
    text: text,
    sourceCategory: 'Cat',
    sourceFile: 'prayers.json',
  );

  test('converts leftover <br> tags to newlines', () {
    final n = Normalizer.normalize(
      raw('p1', 'T', 'Line one<br>Line two<br />Line three'),
    );
    expect(n.cleanText, contains('Line one\nLine two\nLine three'));
    expect(n.cleanText, isNot(contains('<br')));
  });

  test('unesces HTML entities', () {
    final n = Normalizer.normalize(
      raw('p2', 'T', 'Peace &amp; joy &quot;now&quot;'),
    );
    expect(n.cleanText, 'Peace & joy "now"');
  });

  test('strips \r and normalizes line endings', () {
    final n = Normalizer.normalize(raw('p3', 'T', 'one\r\ntwo\rthree'));
    expect(n.cleanText, 'one\ntwo\nthree');
  });

  test('collapses 3+ blank lines to 2', () {
    final n = Normalizer.normalize(raw('p4', 'T', 'a\n\n\n\n\nb'));
    expect(n.cleanText, 'a\n\nb');
  });

  test('trims trailing spaces on each line', () {
    final n = Normalizer.normalize(raw('p5', 'T', 'one   \ntwo \t\nthree'));
    expect(n.cleanText, 'one\ntwo\nthree');
  });

  test('retains original text untouched in inherited field', () {
    final n = Normalizer.normalize(raw('p6', 'T', 'x <br> y'));
    expect(n.text, 'x <br> y');
  });

  test('language defaults to en', () {
    expect(Normalizer.normalize(raw('p7', 'T', 'Pray for us')).language, 'en');
  });

  test('detects Spanish by keyword scan over title and first 80 chars', () {
    final n = Normalizer.normalize(
      raw(
        'p8',
        'Ave María, Dios te salve',
        'Bienaventurada tú entre todas las mujeres. Y bienaventurado el fruto de tu vientre, Jesús.',
      ),
    );
    expect(n.language, 'es');
  });

  test('detects French', () {
    final n = Normalizer.normalize(
      raw(
        'p9',
        'Je vous salue Marie',
        'pleine de grâce, le Seigneur est avec toi.',
      ),
    );
    expect(n.language, 'fr');
  });

  test('english with a stray spanish word below threshold stays en', () {
    final n = Normalizer.normalize(
      raw(
        'p10',
        'Morning Prayer',
        'Lord, open my lips.dios is not capitalized here at all.',
      ),
    );
    expect(n.language, 'en');
  });

  test('collapses immediately repeated words (for for -> for)', () {
    final n = Normalizer.normalize(
      raw(
        'd1',
        'Doubled',
        'all the indulgences granted for for this holy exercise. Amen.',
      ),
    );
    expect(n.cleanText, contains('granted for this holy exercise'));
    expect(n.cleanText, isNot(contains('for for')));
  });

  test('reflows lines longer than 120 chars at word boundaries', () {
    const String longLine =
        'Lord Jesus Christ, Son of the living God, have mercy on me, a '
        'sinner, and grant that my prayer may rise unto Thee as incense '
        'before Thy throne this very night and always. Amen.';
    expect(longLine.length, greaterThan(120));
    final n = Normalizer.normalize(raw('rw', 'Reflow Test', longLine));
    for (final String line in n.cleanText.split('\n')) {
      expect(
        line.length,
        lessThanOrEqualTo(120),
        reason: 'line still too long: $line',
      );
    }
    // no words broken: every original word survives
    for (final String w in longLine.split(' ')) {
      expect(n.cleanText, contains(w.trim()));
    }
  });
}
