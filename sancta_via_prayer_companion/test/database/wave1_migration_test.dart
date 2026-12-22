import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/database/database_migration_service.dart';
import 'package:prayer_companion/database/prayer_database.dart';
import 'package:prayer_companion/providers/prayer_app_settings_provider.dart';
import 'package:prayer_companion/repositories/prayer_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Wave-1 delivery regression: the version-bump upgrade path (v2 → v3) drops
/// and re-imports the catalog, ending populated at `expectedCatalogSize`,
/// while the user's favorites — stored in the settings layer
/// (SharedPreferences), not in the prayer database — survive untouched.
void main() {
  final LocalFileLoader loader = LocalFileLoader();
  late PrayerDatabase prayerDb;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await databaseFactory.setDatabasesPath(
      (await Directory.systemTemp.createTemp('prayers_wave1_db_')).path,
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
    prayerDb = PrayerDatabase.instance;
    await prayerDb.clearDatabase();
    PrayerRepository.resetMigrationStateForTest();
  });

  tearDown(() async {
    await prayerDb.clearDatabase();
    PrayerRepository.resetMigrationStateForTest();
  });

  test(
    'a wave-0 install (84-entry import) is re-migrated to the full wave-1 '
    'catalog (expectedCatalogSize entries), matching expectedCatalogSize',
    () async {
      // Wave-0 install: the previous app version imported its bundled
      // 84-entry catalog.
      await DatabaseMigrationService(
        database: prayerDb,
        loader: _OldCatalogLoader(),
      ).migrate();

      final Database db = await prayerDb.database;
      final List<Map<String, dynamic>> old = await db.rawQuery(
        'SELECT COUNT(*) as c FROM prayers',
      );
      expect(old.first['c'] as int, 84);

      // Wave-1 app ships: assets become 175 and expectedCatalogSize matches;
      // the partial-catalog contract re-runs the import against them.
      await DatabaseMigrationService(
        database: prayerDb,
        loader: loader,
      ).migrate();

      final List<Map<String, dynamic>> count = await db.rawQuery(
        'SELECT COUNT(*) as c FROM prayers',
      );
      expect(count.first['c'] as int, PrayerDatabase.expectedCatalogSize);
      expect(await prayerDb.isDatabasePopulated(), isTrue);
    },
  );

  test(
    'favorites survive the catalog re-import (settings-layer storage)',
    () async {
      // Settings store: favorites live on the app settings notifier.
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      await container
          .read(prayerAppSettingsProvider.notifier)
          .toggleFavorite('eternal_rest');
      await container
          .read(prayerAppSettingsProvider.notifier)
          .toggleFavorite('st_gertrude_holy_souls');

      expect(
        container.read(favoritePrayerIdsProvider),
        unorderedEquals(<String>['eternal_rest', 'st_gertrude_holy_souls']),
      );

      // A full re-import (what a version bump performs) does not touch the
      // settings layer.
      await DatabaseMigrationService(
        database: prayerDb,
        loader: loader,
      ).migrate();
      await DatabaseMigrationService(
        database: prayerDb,
        loader: loader,
      ).migrate();

      expect(
        container.read(favoritePrayerIdsProvider),
        unorderedEquals(<String>['eternal_rest', 'st_gertrude_holy_souls']),
      );
    },
  );
}

/// Serves the real repository assets from the working tree, matching what
/// the RootBundle loader serves in a shipped build.
class LocalFileLoader implements PrayerAssetLoader {
  final Directory assetsDir = Directory('assets/prayers');

  @override
  Future<String> loadString(String path) async {
    final String tail = path.split('assets/prayers/').last;
    final File f = path.contains('assets/prayers/')
        ? File('${assetsDir.path}/$tail')
        : File(path);
    return f.readAsStringSync();
  }
}

/// Serves a canned wave-0 catalog: 84 indexed prayers, like the previous
/// app release shipped.
class _OldCatalogLoader implements PrayerAssetLoader {
  final List<String> legacyIds = <String>[
    for (final String fileName
        in Directory('assets/prayers')
            .listSync()
            .whereType<File>()
            .map((File f) => f.path.split(Platform.pathSeparator).last)
            .where(
              (String n) => n.endsWith('.json') && n != 'prayers_metadata.json',
            )
            .toList()
            .sublist(0, 84))
      fileName.replaceAll('.json', ''),
  ];

  @override
  Future<String> loadString(String path) async {
    if (path.endsWith('prayers_metadata.json')) {
      return json.encode(<String, dynamic>{
        'version': '2.0.0',
        'generatedAt': '2026-11-01T00:00:00Z',
        'categoryGroups': <dynamic>[
          <String, dynamic>{
            'id': 'essential',
            'title': 'Essential',
            'description': 'Essential',
            'icon': 'auto_awesome',
            'order': 1,
          },
        ],
        'categories': <dynamic>[
          <String, dynamic>{
            'id': 'essential',
            'title': 'Essential',
            'description': 'Essential',
            'groupId': 'essential',
          },
        ],
        'prayers': <dynamic>[
          for (final String id in legacyIds)
            <String, dynamic>{
              'id': id,
              'title': id,
              'categories': <dynamic>['essential'],
              'description': 'Legacy $id',
              'tags': <dynamic>['legacy'],
              'fileName': '$id.json',
              'isLiturgical': false,
              'liturgicalPriority': 7,
              'liturgicalSeason': null,
            },
        ],
      });
    }
    final String id = path
        .split(Platform.pathSeparator)
        .last
        .replaceAll('.json', '');
    return json.encode(<String, dynamic>{
      'id': id,
      'title': id,
      'text': 'Legacy text $id with sufficient length for the importer.\nAmen.',
      'categories': <dynamic>['essential'],
      'description': 'Legacy $id',
      'tags': <dynamic>['legacy'],
      'timeOfDay': 'anytime',
    });
  }
}
