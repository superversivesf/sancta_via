import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/src/ingest/deduper.dart';

NormalizedPrayer n(String id, String title, String text) =>
    Normalizer.normalize(
      RawPrayer(
        id: id,
        title: title,
        text: text,
        sourceCategory: 'Cat',
        sourceFile: 'prayers.json',
      ),
    );

void main() {
  test('variants of one prayer collapse to a single canonical + variants', () {
    final groups = Deduper.dedupe(<NormalizedPrayer>[
      n(
        't1',
        'Prayer to the Holy Trinity',
        'O Trinity of love, unite me to your will.',
      ),
      n(
        't2',
        'Prayer to the Most Holy Trinity',
        'O Trinity of love, unite me to your holy will today.',
      ),
      n(
        't3',
        'Prayer to the Holy Trinity (2)',
        'O Trinity of love, unite me to your will this day.',
      ),
      n(
        't4',
        'Prayer to the Holy Trinity (3)',
        'O Trinity of love, unite me to your will now.',
      ),
    ], <String, String>{});
    expect(groups, hasLength(1));
    expect(groups.single.canonical.id, anyOf('t1', 't2', 't3', 't4'));
    expect(
      groups.single.canonical.cleanText.length,
      greaterThanOrEqualTo(groups.single.variants.length),
    );
    expect(groups.single.variants, hasLength(3));
  });

  test('entry matching an existing app title is tagged existingAssetId', () {
    final groups = Deduper.dedupe(
      <NormalizedPrayer>[
        n(
          'h1',
          'Hail, Holy Queen',
          'Hail holy Queen, Mother of mercy, our life.',
        ),
        n(
          'l1',
          'Litany of Humility',
          'O Jesus, meek and humble of heart, deliver me from the desire of being esteemed.',
        ),
      ],
      <String, String>{'hail holy queen salve regina': 'hail_holy_queen'},
    );
    final matched = groups.where((g) => g.existingAssetId != null).toList();
    expect(matched, hasLength(1));
    expect(matched.single.canonical.id, 'h1');
    expect(matched.single.existingAssetId, 'hail_holy_queen');
    // A real distinct prayer still emits.
    expect(
      groups.where((g) => g.existingAssetId == null && g.canonical.id == 'l1'),
      hasLength(1),
    );
  });

  test('distinct litanies stay separate below the similarity threshold', () {
    final groups = Deduper.dedupe(<NormalizedPrayer>[
      n(
        'a1',
        'Litany of Humility',
        'O Jesus, meek and humble of heart, deliver me from the desire of being esteemed.',
      ),
      n(
        'a2',
        'Litany of the Precious Blood',
        'Blood of Christ, spare us sinners. Blood of Christ, hear us. Lamb of God who takes away the sins of the world.',
      ),
    ], <String, String>{});
    expect(groups, hasLength(2));
    expect({groups.first.canonical.id, groups.last.canonical.id}, {'a1', 'a2'});
  });

  test('dedupTitle normalizes punctuation, case and whitespace', () {
    expect(dedupTitle('  The Holy Face! '), 'the holy face');
    expect(
      dedupTitle('St. Jude, Glorious Apostle'),
      'st jude glorious apostle',
    );
  });
}
