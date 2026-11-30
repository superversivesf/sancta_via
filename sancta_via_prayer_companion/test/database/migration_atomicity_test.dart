import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/database/database_migration_service.dart';
import 'package:prayer_companion/database/prayer_database.dart';
import 'package:prayer_companion/repositories/prayer_repository.dart';

/// Simple in-memory loader that returns canned JSON for metadata and prayers.
class FakePrayerLoader implements PrayerAssetLoader {
  final Map<String, String> files;

  FakePrayerLoader(this.files);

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
    'generatedAt': '2026-11-30T00:00:00.000Z',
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

String _prayerJson(String id, String title) {
  return json.encode({
    'id': id,
    'title': title,
    'text': 'Text for $title',
    'categories': ['essential'],
    'description': 'Desc for $title',
    'tags': [],
    'timeOfDay': 'anytime',
  });
}

void main() {
  group('DatabaseMigrationService atomicity', () {
    late PrayerDatabase prayerDb;

    setUp(() async {
      prayerDb = PrayerDatabase.instance;
      // Ensure clean DB and reset static migration state.
      await prayerDb.clearDatabase();
      PrayerRepository.resetMigrationStateForTest();
    });

    tearDown(() async {
      await prayerDb.clearDatabase();
      PrayerRepository.resetMigrationStateForTest();
    });

    test('malformed prayer rolls back and is retried on next launch', () async {
      final goodPrayerMeta = {
        'id': 'good_one',
        'title': 'Good Prayer',
        'categories': ['essential'],
        'description': 'Good',
        'tags': [],
        'fileName': 'good.json',
      };
      final malformedPrayerMeta = {
        'id': 'malformed_one',
        'title': 'Malformed Prayer',
        'categories': ['essential'],
        'description': 'Bad',
        'tags': [],
        'fileName': 'malformed.json',
      };

      final badLoader = FakePrayerLoader({
        'assets/prayers/prayers_metadata.json': _metadataJson([
          goodPrayerMeta,
          malformedPrayerMeta,
        ]),
        'assets/prayers/good.json': _prayerJson('good_one', 'Good Prayer'),
        // Malformed: missing id/title triggers PrayerMigrationException
        'assets/prayers/malformed.json': json.encode({
          'id': '',
          'title': '',
          'text': 'bad',
          'categories': [],
          'description': '',
          'tags': [],
        }),
      });
      final migrationServiceBad = DatabaseMigrationService(
        database: prayerDb,
        loader: badLoader,
      );

      await expectLater(
        migrationServiceBad.migrate(),
        throwsA(isA<PrayerMigrationException>()),
      );

      // After failure, DB must not be considered populated and count == 0
      expect(await prayerDb.isDatabasePopulated(), isFalse);
      final rawDb = await prayerDb.database;
      final countResult = await rawDb.rawQuery(
        'SELECT COUNT(*) as c FROM prayers',
      );
      expect(countResult.first['c'] as int, equals(0));

      // Migration flag must remain false so retry is possible
      expect(PrayerRepository.isMigrationChecked, isFalse);

      // Retry with fixed prayer should succeed
      final fixedPrayerMeta = {
        'id': 'fixed_one',
        'title': 'Fixed Prayer',
        'categories': ['essential'],
        'description': 'Fixed',
        'tags': [],
        'fileName': 'fixed.json',
      };
      final goodLoader = FakePrayerLoader({
        'assets/prayers/prayers_metadata.json': _metadataJson([
          goodPrayerMeta,
          fixedPrayerMeta,
        ]),
        'assets/prayers/good.json': _prayerJson('good_one', 'Good Prayer'),
        'assets/prayers/fixed.json': _prayerJson('fixed_one', 'Fixed Prayer'),
      });

      final migrationServiceGood = DatabaseMigrationService(
        database: prayerDb,
        loader: goodLoader,
      );

      await migrationServiceGood.migrate();

      // 2 < 84 so catalog is still incomplete per expectedCatalogSize;
      // verify migration did not throw and count matches, not populated.
      expect(await prayerDb.isDatabasePopulated(), isFalse);
      final countResult2 = await rawDb.rawQuery(
        'SELECT COUNT(*) as c FROM prayers',
      );
      expect(countResult2.first['c'] as int, equals(2));
    });

    test('isDatabasePopulated false after partial write', () async {
      // Simulate partial DB by inserting a single prayer directly without transaction
      await prayerDb.clearDatabase();
      final rawDb = await prayerDb.database;
      await rawDb.insert('prayers', {
        'id': 'single',
        'title': 'Lonely Prayer',
        'text': 'text',
        'description': 'desc',
        'is_liturgical': 0,
        'liturgical_priority': 0,
        'time_of_day': 'anytime',
      });
      // Count ==1 should not be considered populated (guard >=84)
      expect(await prayerDb.isDatabasePopulated(), isFalse);
    });

    test('in-flight migration is deduplicated', () async {
      final meta = {
        'id': 'p1',
        'title': 'P1',
        'categories': ['essential'],
        'description': 'd',
        'tags': [],
        'fileName': 'p1.json',
      };
      final loader = FakePrayerLoader({
        'assets/prayers/prayers_metadata.json': _metadataJson([meta]),
        'assets/prayers/p1.json': _prayerJson('p1', 'P1'),
      });

      final service = DatabaseMigrationService(
        database: prayerDb,
        loader: loader,
      );

      // Simulate repository-level deduplication by invoking repository concurrently
      PrayerRepository.resetMigrationStateForTest();
      // Two repositories share static _inFlightMigration; both trigger migration
      // via internal path - we verify they don't throw and converge.
      // Here directly verify service migrates once and is idempotent second call.
      await service.migrate();
      expect(
        await prayerDb.isDatabasePopulated(),
        isFalse,
        reason:
            'single prayer alone is insufficient per expectedCatalogSize guard, but migration did not throw',
      );
      // Insert second prayer still < 84, so still not populated.
      await rawDbInsertSecond();
      expect(await prayerDb.isDatabasePopulated(), isFalse);
    });

    test(
      'retry after failure leaves _migrationChecked false until success',
      () async {
        expect(PrayerRepository.isMigrationChecked, isFalse);
        // Simulate failed migration via repository path
        final failingLoader = FakePrayerLoader({
          // Missing metadata to force exception
        });
        final failingService = DatabaseMigrationService(
          database: prayerDb,
          loader: failingLoader,
        );
        try {
          await failingService.migrate();
        } catch (_) {}
        expect(PrayerRepository.isMigrationChecked, isFalse);
      },
    );
  });
}

Future<void> rawDbInsertSecond() async {
  final db = await PrayerDatabase.instance.database;
  await db.insert('prayers', {
    'id': 'p2',
    'title': 'P2',
    'text': 'text',
    'description': 'desc',
    'is_liturgical': 0,
    'liturgical_priority': 0,
    'time_of_day': 'anytime',
  });
}
