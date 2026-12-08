import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/database/database_migration_service.dart';
import 'package:prayer_companion/database/prayer_database.dart';
import 'package:prayer_companion/repositories/prayer_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Regression contract (consult P0-7): a database holding fewer prayers
/// than the bundled catalog must be re-migrated on the next `migrate()`
/// call, not silently accepted as "populated".

/// Loader returning canned JSON for the metadata and prayer files.
class _CatalogLoader implements PrayerAssetLoader {
  _CatalogLoader(this.files);

  final Map<String, String> files;

  factory _CatalogLoader.partial() => _CatalogLoader(_catalogFiles(2));

  factory _CatalogLoader.full() =>
      _CatalogLoader(_catalogFiles(PrayerDatabase.expectedCatalogSize));
  @override
  Future<String> loadString(String path) async {
    final content = files[path];
    if (content == null) {
      throw Exception('Asset not found: $path');
    }
    return content;
  }
}

String _metadataJson(List<Map<String, dynamic>> prayers) {
  return json.encode({
    'version': '1.0.0',
    'generatedAt': '2026-12-08T00:00:00.000Z',
    'categoryGroups': [
      {
        'id': 'essential',
        'title': 'Essential',
        'description': 'Essential',
        'icon': 'auto_awesome',
        'order': 1,
      },
    ],
    'categories': [
      {
        'id': 'essential',
        'title': 'Essential',
        'description': 'Essential',
        'groupId': 'essential',
      },
    ],
    'prayers': prayers,
  });
}

Map<String, String> _catalogFiles(int count) {
  // A partial catalog is the complete state an OLDER app version left
  // behind: its metadata names only the prayers it ships, and the
  // database really holds exactly those rows.
  final int metadataCount = count;
  final files = <String, String>{
    'assets/prayers/prayers_metadata.json': _metadataJson([
      for (var i = 1; i <= metadataCount; i++)
        {
          'id': 'prayer_$i',
          'title': 'Prayer $i',
          'categories': ['essential'],
          'description': 'Desc $i',
          'tags': <String>[],
          'fileName': 'prayer_$i.json',
        },
    ]),
  };
  for (var i = 1; i <= count; i++) {
    files['assets/prayers/prayer_$i.json'] = json.encode({
      'id': 'prayer_$i',
      'title': 'Prayer $i',
      'text': 'Text $i',
      'categories': ['essential'],
      'description': 'Desc $i',
      'tags': <String>[],
      'timeOfDay': 'anytime',
    });
  }
  return files;
}

void main() {
  group('partial catalog re-migration', () {
    late PrayerDatabase prayerDb;

    setUpAll(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      // Own databases directory: the package-wide default path is shared
      // with the migration_atomicity isolate running concurrently, and two
      // isolates writing prayers.db cross-collide ("database is locked").
      await databaseFactory.setDatabasesPath(
        (await Directory.systemTemp.createTemp('prayers_partial_db_')).path,
      );
    });

    setUp(() async {
      prayerDb = PrayerDatabase.instance;
      await prayerDb.clearDatabase();
      PrayerRepository.resetMigrationStateForTest();
    });

    tearDown(() async {
      await prayerDb.clearDatabase();
      PrayerRepository.resetMigrationStateForTest();
    });

    test('fills a 2-row partial database up to the full catalog', () async {
      // First launch: only two prayers ship (a partial catalog).
      await DatabaseMigrationService(
        database: prayerDb,
        loader: _CatalogLoader.partial(),
      ).migrate();

      final rawDb = await prayerDb.database;
      final partialCount = await rawDb.rawQuery(
        'SELECT COUNT(*) as c FROM prayers',
      );
      expect(partialCount.first['c'] as int, 2);
      expect(await prayerDb.isDatabasePopulated(), isFalse);

      // Next launch: the full bundled catalog.
      await DatabaseMigrationService(
        database: prayerDb,
        loader: _CatalogLoader.full(),
      ).migrate();

      final count = await rawDb.rawQuery('SELECT COUNT(*) as c FROM prayers');
      expect(
        count.first['c'] as int,
        PrayerDatabase.expectedCatalogSize,
        reason: 'the partial catalog must be completed by the retry',
      );
      expect(await prayerDb.isDatabasePopulated(), isTrue);
    });
  });
}
