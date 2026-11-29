import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../database/prayer_database.dart';
import '../models/prayer.dart';
import '../models/prayer_metadata.dart';
import '../utils/logger.dart';

/// Thrown when a required prayer cannot be loaded or inserted during migration.
class PrayerMigrationException implements Exception {
  final String message;
  final Object? cause;
  const PrayerMigrationException(this.message, [this.cause]);

  @override
  String toString() =>
      'PrayerMigrationException: $message${cause != null ? ' ($cause)' : ''}';
}

/// Thrown when a prayer asset fails to load but migration may continue
/// depending on caller policy.
class PrayerLoadException implements Exception {
  final String message;
  final Object? cause;
  const PrayerLoadException(this.message, [this.cause]);

  @override
  String toString() =>
      'PrayerLoadException: $message${cause != null ? ' ($cause)' : ''}';
}

/// Abstraction for loading raw prayer JSON strings, injectable for tests.
abstract class PrayerAssetLoader {
  Future<String> loadString(String path);
}

/// Default loader that delegates to Flutter's rootBundle.
class RootBundlePrayerLoader implements PrayerAssetLoader {
  const RootBundlePrayerLoader();

  @override
  Future<String> loadString(String path) => rootBundle.loadString(path);
}

/// Service to migrate prayer data from JSON files to SQLite database
class DatabaseMigrationService {
  static const String _metadataPath = 'assets/prayers/prayers_metadata.json';

  final PrayerDatabase _database;
  final PrayerAssetLoader _loader;

  DatabaseMigrationService({
    PrayerDatabase? database,
    PrayerAssetLoader? loader,
  }) : _database = database ?? PrayerDatabase.instance,
       _loader = loader ?? const RootBundlePrayerLoader();

  /// Instance entry-point used by tests: migrates using injectable loader.
  /// Wraps the entire migration in a single transaction so a single malformed
  /// prayer rolls back the whole batch and throws [PrayerMigrationException].
  Future<void> migrate() async {
    if (await _database.isDatabasePopulated()) {
      AppLogger.info(
        'Database already populated, skipping migration',
        'MIGRATION',
      );
      return;
    }

    AppLogger.info(
      'Starting database migration from JSON files...',
      'MIGRATION',
    );

    final String metadataJson;
    try {
      metadataJson = await _loader.loadString(_metadataPath);
    } catch (e, st) {
      AppLogger.error(
        'Failed to load metadata for migration',
        e,
        st,
        'MIGRATION',
      );
      throw PrayerMigrationException('Failed to load metadata', e);
    }

    final FullPrayerMetadata metadata;
    try {
      metadata = FullPrayerMetadata.fromJson(json.decode(metadataJson));
    } catch (e, st) {
      AppLogger.error(
        'Failed to parse metadata for migration',
        e,
        st,
        'MIGRATION',
      );
      throw PrayerMigrationException('Failed to parse metadata', e);
    }

    final rawDb = await _database.database;

    try {
      await rawDb.transaction((Transaction txn) async {
        // Migrate category groups
        for (final group in metadata.categoryGroups) {
          await txn.insert('category_groups', {
            'id': group.id,
            'title': group.title,
            'description': group.description,
            'icon': group.icon,
            'order_index': group.order,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }

        // Migrate categories
        for (final category in metadata.categories) {
          await txn.insert('categories', {
            'id': category.id,
            'title': category.title,
            'description': category.description,
            'group_id': category.groupId,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }

        // Migrate prayers atomically
        for (final prayerMeta in metadata.prayers) {
          final Prayer prayer = await _loadPrayerOrThrow(prayerMeta.fileName);
          await _insertPrayerInTxn(txn, prayer);
        }
      });

      AppLogger.info('Database migration completed successfully!', 'MIGRATION');
      AppLogger.info(
        'Migrated: ${metadata.prayers.length} prayers',
        'MIGRATION',
      );
    } catch (e, st) {
      if (e is PrayerMigrationException) {
        AppLogger.error('Database migration failed', e, st, 'MIGRATION');
        rethrow;
      }
      AppLogger.error('Database migration failed', e, st, 'MIGRATION');
      throw PrayerMigrationException('Migration failed', e);
    }
  }

  /// Load a single prayer or throw [PrayerMigrationException] on any failure.
  Future<Prayer> _loadPrayerOrThrow(String fileName) async {
    final filePath = 'assets/prayers/$fileName';
    try {
      final jsonString = await _loader.loadString(filePath);
      final jsonData = json.decode(jsonString);
      final prayer = Prayer.fromJson(jsonData);
      if (prayer.id.isEmpty || prayer.title.isEmpty) {
        throw PrayerMigrationException(
          'Malformed prayer $fileName: missing id/title',
        );
      }
      return prayer;
    } catch (e) {
      if (e is PrayerMigrationException) rethrow;
      throw PrayerMigrationException('Failed to load prayer $fileName', e);
    }
  }

  Future<void> _insertPrayerInTxn(Transaction txn, Prayer prayer) async {
    await txn.insert('prayers', {
      'id': prayer.id,
      'title': prayer.title,
      'text': prayer.text,
      'attribution': prayer.attribution,
      'notes': prayer.notes,
      'description': prayer.description,
      'is_liturgical': prayer.isLiturgical ? 1 : 0,
      'liturgical_priority': prayer.liturgicalPriority,
      'liturgical_season': prayer.liturgicalSeason,
      'time_of_day': prayer.timeOfDay,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await txn.delete(
      'prayer_categories',
      where: 'prayer_id = ?',
      whereArgs: [prayer.id],
    );
    await txn.delete(
      'prayer_tags',
      where: 'prayer_id = ?',
      whereArgs: [prayer.id],
    );
    await txn.delete(
      'prayer_translations',
      where: 'prayer_id = ?',
      whereArgs: [prayer.id],
    );

    for (final categoryId in prayer.categories) {
      await txn.insert('prayer_categories', {
        'prayer_id': prayer.id,
        'category_id': categoryId,
      });
    }

    for (final tag in prayer.tags) {
      await txn.insert('prayer_tags', {'prayer_id': prayer.id, 'tag': tag});
    }

    if (prayer.translations != null) {
      for (final entry in prayer.translations!.entries) {
        await txn.insert('prayer_translations', {
          'prayer_id': prayer.id,
          'language': entry.key,
          'text': entry.value,
        });
      }
    }
  }

  /// Static wrapper preserving the original call-site API.
  static Future<void> migrateJsonToDatabase() async {
    final service = DatabaseMigrationService();
    await service.migrate();
  }

  /// Load a single prayer from its JSON file (legacy non-throwing variant).
  /// Kept for any external callers; prefers [_loadPrayerOrThrow] internally.
  // ignore: unused_element
  static Future<Prayer?> _loadPrayerFromFile(String fileName) async {
    try {
      final filePath = 'assets/prayers/$fileName';
      final jsonString = await rootBundle.loadString(filePath);
      final jsonData = json.decode(jsonString);
      return Prayer.fromJson(jsonData);
    } catch (e, st) {
      AppLogger.error(
        'Error loading prayer file $fileName',
        e,
        st,
        'MIGRATION',
      );
      return null;
    }
  }

  /// Force re-migration (clear database and migrate again)
  static Future<void> forceMigration() async {
    AppLogger.info(
      'Force migration requested - clearing database...',
      'MIGRATION',
    );
    final db = PrayerDatabase.instance;
    await db.clearDatabase();
    await migrateJsonToDatabase();
  }

  /// Check if migration is needed
  static Future<bool> isMigrationNeeded() async {
    final db = PrayerDatabase.instance;
    return !(await db.isDatabasePopulated());
  }

  /// Get migration status information
  static Future<Map<String, dynamic>> getMigrationStatus() async {
    final db = PrayerDatabase.instance;
    final isPopulated = await db.isDatabasePopulated();

    if (!isPopulated) {
      return {'isComplete': false, 'message': 'Database migration needed'};
    }

    // Get counts for status
    final prayers = await db.getAllPrayers();
    final categories = await db.getCategories();
    final categoryGroups = await db.getCategoryGroups();

    return {
      'isComplete': true,
      'message': 'Database migration complete',
      'prayerCount': prayers.length,
      'categoryCount': categories.length,
      'categoryGroupCount': categoryGroups.length,
    };
  }
}
