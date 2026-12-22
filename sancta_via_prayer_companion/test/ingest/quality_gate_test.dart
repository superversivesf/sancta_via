import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/src/ingest/normalizer.dart';
import 'package:prayer_companion/src/ingest/quality_gate.dart';

NormalizedPrayer n(String title, String text) => Normalizer.normalize(
  RawPrayer(
    id: 'x',
    title: title,
    text: text,
    sourceCategory: 'Cat',
    sourceFile: 'prayers.json',
  ),
);

void main() {
  test('text under minChars fails tooShort', () {
    final r = QualityGate.evaluate(n('Short', 'A' * 39));
    expect(r.pass, isFalse);
    expect(r.reasons, contains(GateReason.tooShort));
  });

  test('unhandled HTML entities in raw text fail htmlResidue', () {
    final r = QualityGate.evaluate(
      n(
        'T',
        'Peace &unknownntity; now, with plenty of body text beyond the forty character gate.',
      ),
    );
    expect(r.pass, isFalse);
    expect(r.reasons, contains(GateReason.htmlResidue));
  });

  test('generic numbered title fails placeholderTitle', () {
    final r = QualityGate.evaluate(
      n(
        'Prayer 7',
        'Lord have mercy on us, Christ have mercy on us, longer body than forty.',
      ),
    );
    expect(r.reasons, contains(GateReason.placeholderTitle));
  });

  test('allowPlaceholderTitles exempts numbered stations entries', () {
    final r = QualityGate.evaluate(
      n(
        'Prayer 7',
        'Lord have mercy on us, Christ have mercy on us, longer body than forty.',
      ),
      allowPlaceholderTitles: true,
    );
    expect(r.reasons, isNot(contains(GateReason.placeholderTitle)));
  });

  test('a 121-char line fails lineTooLong', () {
    final long = 'A' * 121;
    final r = QualityGate.evaluate(n('T', '$long\nok line'));
    expect(r.reasons, contains(GateReason.lineTooLong));
  });

  test('a 4-line ALL-CAPS block fails allCapsBlock', () {
    final r = QualityGate.evaluate(
      n(
        'T',
        'FIRST LINE SHOUTED\nSECOND LINE SHOUTED\nTHIRD LINE SHOUTED\nFOURTH LINE SHOUTED\nend',
      ),
    );
    expect(r.reasons, contains(GateReason.allCapsBlock));
  });

  test('a normal prayer passes with no reasons', () {
    final r = QualityGate.evaluate(
      n(
        'Prayer of St. Gertrude for the Holy Souls',
        'Eternal Father,\nI offer Thee the Most Precious Blood\nof Thy Divine Son, Jesus,\nin union with the Masses said today,\nfor all the holy souls in Purgatory\nand for sinners everywhere.\nAmen.',
      ),
    );
    expect(r.pass, isTrue);
    expect(r.reasons, isEmpty);
  });
}
