import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/src/ingest/dataset_extractor.dart';

/// Runs [body] against fixture data written to a temp directory.
void main() {
  late Directory fixturesDir;

  setUp(() {
    fixturesDir = Directory.systemTemp.createTempSync('prayer_ingest_test');
    Directory('${fixturesDir.path}/sub').createSync();
    File('${fixturesDir.path}/prayers.json').writeAsStringSync(
      jsonEncode([
        {
          'id': 7,
          'name': 'Test Cat',
          'prayers': [
            {
              'id': 'cat7_p1',
              'title': 'Sign of the Cross',
              'text': 'In the name of the Father',
            },
            {'id': 'cat7_p2', 'title': 'Empty Prayer', 'text': '   '},
          ],
        },
      ]),
    );
    File('${fixturesDir.path}/bible_prayers.json').writeAsStringSync(
      jsonEncode([
        {
          'id': 99,
          'name': 'Bible Cat',
          'prayers': [
            {
              'id': 'bp1234',
              'title': 'Psalm 23',
              'text': 'The Lord is my shepherd',
            },
          ],
        },
      ]),
    );
  });

  tearDown(() => fixturesDir.deleteSync(recursive: true));

  test(
    'extracts entries from both dataset shapes with source ids preserved',
    () async {
      final prayers = await DatasetExtractor.extract(fixturesDir.path);

      expect(prayers, hasLength(2));
      final byId = {for (final p in prayers) p.id: p};
      expect(byId['cat7_p1']!.id, 'cat7_p1');
      expect(byId['cat7_p1']!.title, 'Sign of the Cross');
      expect(byId['cat7_p1']!.text, 'In the name of the Father');
      expect(byId['cat7_p1']!.sourceCategory, 'Test Cat');
      expect(byId['cat7_p1']!.sourceFile, 'prayers.json');
      expect(byId['bp1234']!.id, 'bp1234');
      expect(byId['bp1234']!.sourceCategory, 'Bible Cat');
      expect(byId['bp1234']!.sourceFile, 'bible_prayers.json');
    },
  );

  test('skips entries with blank text', () async {
    final prayers = await DatasetExtractor.extract(fixturesDir.path);
    expect(prayers.where((p) => p.title == 'Empty Prayer'), isEmpty);
  });

  test('tolerates missing dataset files', () async {
    File('${fixturesDir.path}/bible_prayers.json').deleteSync();
    final prayers = await DatasetExtractor.extract(fixturesDir.path);
    expect(prayers, hasLength(1));
  });
}
