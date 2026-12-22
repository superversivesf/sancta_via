import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/src/ingest/catalog_emitter.dart';
import 'package:prayer_companion/src/ingest/orphan_adoption.dart';

void main() {
  late Directory workDir;

  setUp(() {
    workDir = Directory.systemTemp.createTempSync('catalog_emitter_test');
    final Directory assets = Directory('${workDir.path}/assets/prayers')
      ..createSync(recursive: true);
    assets;
    File('${workDir.path}/manifest.yaml').writeAsStringSync('''
meta:
  datasetDir: fixtures_dataset
  version: '2.0.0'
include:
  - sourceCategory: Prayers to God
    sourceTitle: The Test Prayer
    id: test_prayer_one
    title: The Test Prayer
    description: A fixture prayer for the emitter test.
    tags: [fixture, test]
    categories: [essential]
    provenance: traditional
  - sourceCategory: Litanies
    sourceTitle: Fixture Litany
    id: fixture_litany
    title: Fixture Litany
    description: A fixture litany with latin.
    tags: [fixture, litany]
    categories: [litany]
    provenance: traditional
    latin: |
      Sancta fixture,
      ora pro nobis.
categoryAdd:
  - id: existing_one
    addCategories: [purgatory]
''');
    Directory('${workDir.path}/fixtures_dataset').createSync();
    File('${workDir.path}/fixtures_dataset/prayers.json').writeAsStringSync(
      jsonEncode([
        {
          'id': 1,
          'name': 'Prayers to God',
          'prayers': [
            {
              'id': 'cat1_p9',
              'title': 'The Test Prayer',
              'text':
                  'O test prayer, hear us now and always in this long fixture body of forty characters or more.',
            },
          ],
        },
      ]),
    );
    File(
      '${workDir.path}/fixtures_dataset/bible_prayers.json',
    ).writeAsStringSync(
      jsonEncode([
        {
          'id': 2,
          'name': 'Litanies',
          'prayers': [
            {
              'id': 'bp7',
              'title': 'Fixture Litany',
              'text':
                  'Lord, have mercy.\nChrist, have mercy.\nThis litany is more than forty characters in the fixture.',
            },
          ],
        },
      ]),
    );
    // metadata with one existing prayer
    File('${workDir.path}/prayers_metadata.json').writeAsStringSync(
      jsonEncode({
        'version': '2.0.0',
        'generatedAt': '2026-01-01T00:00:00Z',
        'categoryGroups': [
          {
            'id': 'essential',
            'title': 'Essential Prayers',
            'description': 'Core',
            'icon': 'auto_awesome',
            'order': 1,
          },
        ],
        'categories': [
          {
            'id': 'essential',
            'title': 'Essential Prayers',
            'description': 'Core',
            'groupId': 'essential',
          },
        ],
        'prayers': [
          {
            'id': 'existing_one',
            'title': 'Existing Prayer',
            'categories': ['essential'],
            'description': 'Existing',
            'tags': ['x'],
            'fileName': 'existing_one.json',
            'isLiturgical': false,
            'liturgicalPriority': 7,
            'liturgicalSeason': null,
          },
        ],
      }),
    );
  });

  tearDown(() => workDir.deleteSync(recursive: true));

  test('emits assets and metadata; idempotent across two runs', () async {
    final Directory assetsDir = Directory('${workDir.path}/assets/prayers');
    final File metadataFile = File('${workDir.path}/prayers_metadata.json');
    final File manifest = File('${workDir.path}/manifest.yaml');

    // seed the existing asset referenced by the metadata
    File('${assetsDir.path}/existing_one.json').writeAsStringSync(
      jsonEncode({
        'id': 'existing_one',
        'title': 'Existing Prayer',
        'text': 'Existing text',
        'categories': ['essential'],
        'description': 'Existing',
        'tags': ['x'],
        'isLiturgical': false,
        'liturgicalPriority': 7,
        'liturgicalSeason': null,
        'timeOfDay': 'anytime',
      }),
    );

    await CatalogEmitter.emitWave(
      assetsDir: assetsDir,
      manifest: manifest,
      metadataFile: metadataFile,
      generatedAt: '2026-12-22T00:00:00Z',
    );

    final Map<String, dynamic> metadata =
        jsonDecode(metadataFile.readAsStringSync()) as Map<String, dynamic>;
    expect(metadata['version'], '2.0.0');
    expect(metadata['generatedAt'], '2026-12-22T00:00:00Z');
    final List<dynamic> prayers = metadata['prayers'] as List<dynamic>;
    // 1 existing + 2 emitted = 3 (orphans list in fixture dir empty)
    expect(prayers, hasLength(3));

    // new asset exists with the exact key set
    final Map<String, dynamic> emitted =
        jsonDecode(
              File('${assetsDir.path}/test_prayer_one.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    expect(
      emitted.keys,
      containsAll(<String>[
        'id',
        'title',
        'text',
        'categories',
        'description',
        'tags',
        'isLiturgical',
        'liturgicalPriority',
        'liturgicalSeason',
        'timeOfDay',
      ]),
    );
    expect(emitted['text'], isNot(contains('<br')));
    expect(emitted['isLiturgical'], false);
    expect(emitted['categories'], ['essential']);

    // latin round-trips
    final Map<String, dynamic> litany =
        jsonDecode(
              File('${assetsDir.path}/fixture_litany.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    expect(
      (litany['translation'] as Map<String, dynamic>)['latin'],
      contains('Sancta fixture'),
    );

    // categoryAdd applied to the existing entry
    final Map<String, dynamic> existing = prayers
        .map((dynamic e) => e as Map<String, dynamic>)
        .firstWhere((Map<String, dynamic> e) => e['id'] == 'existing_one');
    expect(
      existing['categories'],
      containsAll(<String>['essential', 'purgatory']),
    );

    // idempotence — second run yields identical metadata (fixed generatedAt)
    final String first = metadataFile.readAsStringSync();
    await CatalogEmitter.emitWave(
      assetsDir: assetsDir,
      manifest: manifest,
      metadataFile: metadataFile,
      generatedAt: '2026-12-22T00:00:00Z',
    );
    expect(metadataFile.readAsStringSync(), first);
  });

  test('malformed latin block (newline count off by more than 2) throws', () {
    final Directory bad = Directory.systemTemp.createTempSync('latin_bad');
    addTearDown(() => bad.deleteSync(recursive: true));
    final Directory assets = Directory('${bad.path}/a')..createSync();
    File('${bad.path}/manifest.yaml').writeAsStringSync('''
meta:
  datasetDir: ds
  version: '2.0.0'
include:
  - sourceCategory: Litanies
    sourceTitle: Fixture Litany
    id: bad_latin
    title: Bad Latin
    description: x
    tags: [t]
    categories: [litany]
    provenance: traditional
    latin: |
      one
      two
      three
      four
      five
      six
      seven
      eight
      nine
      ten
      eleven
      twelve
      thirteen
      fourteen
      fifteen
      sixteen
      seventeen
      eighteen
      nineteen
      twenty
      twenty one
      twenty two
      twenty three
      twenty four
      twenty five
      twenty six
      twenty seven
      twenty eight
      twenty nine
      thirty
      thirty one
      thirty two
      thirty three
      thirty four
      thirty five
      thirty six
      thirty seven
      thirty eight
      thirty nine
      forty
      forty one
      forty two
      forty three
''');
    File('${bad.path}/meta.json').writeAsStringSync(
      jsonEncode(<String, dynamic>{
        'version': '2.0.0',
        'generatedAt': 'g',
        'categoryGroups': <dynamic>[],
        'categories': <dynamic>[],
        'prayers': <dynamic>[],
      }),
    );
    Directory('${bad.path}/ds').createSync();
    File('${bad.path}/ds/prayers.json').writeAsStringSync(
      jsonEncode([
        {
          'id': 1,
          'name': 'Litanies',
          'prayers': [
            {
              'id': 'bp9',
              'title': 'Fixture Litany',
              'text':
                  'Lord, have mercy.\nChrist, have mercy.\nShort litany body.',
            },
          ],
        },
      ]),
    );
    expect(
      () => CatalogEmitter.emitWave(
        assetsDir: assets,
        manifest: File('${bad.path}/manifest.yaml'),
        metadataFile: File('${bad.path}/meta.json'),
        generatedAt: '2026-12-22T00:00:00Z',
        datasetDir: Directory('${bad.path}/ds'),
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('orphan list is the audited dozen', () {
    expect(OrphanAdoption.kOrphanAssets, hasLength(12));
    expect(OrphanAdoption.kOrphanAssets, contains('te_deum.json'));
    expect(OrphanAdoption.kOrphanAssets, contains('magnificat.json'));
    // remap categories onto the curated slug set
    expect(OrphanAdoption.categoriesFor('magnificat.json'), ['marian']);
    expect(
      OrphanAdoption.categoriesFor('confiteor.json'),
      containsAll(<String>['confession', 'liturgical']),
    );
  });
}
