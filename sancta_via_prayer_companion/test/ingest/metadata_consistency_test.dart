import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/database/prayer_database.dart';
import 'package:prayer_companion/src/ingest/deduper.dart';

/// Wave-1 catalog consistency: the emitted `prayers_metadata.json`, the JSON
/// assets on disk, and `PrayerDatabase.expectedCatalogSize` must all agree.
///
/// (Review Focus 1, 4 of the plan.)
void main() {
  final Directory assetsDir = Directory('assets/prayers');
  late Map<String, dynamic> metadata;
  late List<Map<String, dynamic>> prayers;

  late Set<String> legacyIds;

  setUpAll(() {
    legacyIds =
        (jsonDecode(
                  File(
                    'test/ingest/fixtures/legacy_prayer_ids.json',
                  ).readAsStringSync(),
                )
                as List<dynamic>)
            .cast<String>()
            .toSet();
    metadata =
        jsonDecode(
              File(
                '${assetsDir.path}/prayers_metadata.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    prayers = (metadata['prayers'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
  });

  test('metadata count == asset count == expectedCatalogSize', () {
    final List<String> assetFiles = assetsDir
        .listSync()
        .whereType<File>()
        .map((File f) => f.path.split(Platform.pathSeparator).last)
        .where((String name) => name.endsWith('.json'))
        .where((String name) => name != 'prayers_metadata.json')
        .toList();
    expect(prayers.length, assetFiles.length);
    expect(prayers.length, PrayerDatabase.expectedCatalogSize);
  });

  test('every metadata fileName exists on disk', () {
    for (final Map<String, dynamic> p in prayers) {
      final File f = File('${assetsDir.path}/${p['fileName']}');
      expect(f.existsSync(), isTrue, reason: 'missing ${p['fileName']}');
    }
  });

  test('no two indexed entries share a dedupTitle (anti-goal guard)', () {
    final Map<String, List<String>> byTitle = <String, List<String>>{};
    for (final Map<String, dynamic> p in prayers) {
      byTitle
          .putIfAbsent(dedupTitle(p['title'] as String), () => <String>[])
          .add(p['fileName'] as String);
    }
    final List<String> collisions = byTitle.entries
        .where((MapEntry<String, List<String>> e) => e.value.length > 1)
        .map((MapEntry<String, List<String>> e) => '${e.key}: ${e.value}')
        .toList();
    expect(collisions, isEmpty, reason: 'duplicate titles in the catalog');
  });

  test('every indexed entry category is in the metadata category list', () {
    final Set<String> allowed = <String>{
      for (final dynamic c in metadata['categories'] as List<dynamic>)
        ((c as Map<String, dynamic>)['id'] as String),
    };
    for (final Map<String, dynamic> p in prayers) {
      for (final dynamic category in p['categories'] as List<dynamic>) {
        expect(
          allowed,
          contains(category),
          reason:
              '${p['fileName']} uses unindexed category "$category" in the '
              'metadata index',
        );
      }
    }
  });

  test('every entry has non-empty description, tags and categories', () {
    for (final Map<String, dynamic> p in prayers) {
      expect(
        (p['description'] as String).trim(),
        isNotEmpty,
        reason: 'entry ${p['id']} has empty description',
      );
      expect(p['tags'], isNotEmpty, reason: 'entry ${p['id']} has no tags');
      expect(
        p['categories'],
        isNotEmpty,
        reason: 'entry ${p['id']} has no categories',
      );
    }
  });

  test(
    'every emitted entry carries provenance traditional or classic-modern',
    () {
      for (final Map<String, dynamic> p in prayers) {
        final String? provenance = p['provenance'] as String?;
        if (provenance == null && legacyIds.contains(p['id'])) {
          continue; // pre-wave entries may gain provenance on later waves
        }
        expect(
          provenance,
          anyOf('traditional', 'classic-modern'),
          reason: 'entry ${p['id']} provenance invalid: $provenance',
        );
      }
    },
  );
}
