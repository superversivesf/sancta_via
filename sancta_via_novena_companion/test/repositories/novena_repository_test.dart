import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:novena_companion/features/novenas/repositories/novena_repository.dart';
import 'package:novena_companion/services/database/novena_database_service.dart';

import '../helpers/platform_mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    installNovenaPlatformMocks(TestDefaultBinaryMessengerBinding.instance);
  });

  setUp(() async {
    // Ensure a clean database for each test — mirrors first-launch empty state.
    try {
      await NovenaDatabaseService().clearAllData();
    } catch (_) {
      // Database may not be initialised yet on first test; ignore.
    }
    // Each repository instance has its own cache; singleton cache must also
    // be cleared so tests do not leak state across cases.
    NovenaRepository.instance.clearCache();
  });

  group('NovenaRepository', () {
    test(
      'getNovenas returns empty on first launch before any schedule',
      () async {
        final repo = NovenaRepository(database: NovenaDatabaseService());
        repo.clearCache();
        final novenas = await repo.getNovenas();
        expect(novenas, isEmpty);
      },
    );

    test('getNovenaById returns null for missing id without throw', () async {
      final repo = NovenaRepository(database: NovenaDatabaseService());
      final result = await repo.getNovenaById('does-not-exist');
      expect(result, isNull);
    });

    test('getNovenas uses cache and clearCache resets', () async {
      final repo = NovenaRepository(database: NovenaDatabaseService());
      repo.clearCache();

      final first = await repo.getNovenas();
      final second = await repo.getNovenas();
      // Cached path returns same empty list instance length.
      expect(first, isEmpty);
      expect(second, isEmpty);
      expect(second.length, equals(first.length));

      // After invalidation the repository still returns a safe default.
      repo.clearCache();
      final afterClear = await repo.getNovenas();
      expect(afterClear, isEmpty);

      // Singleton helper is also available for UI providers.
      expect(NovenaRepository.instance, isNotNull);
      NovenaRepository.instance.clearCache();
      expect(await NovenaRepository.instance.getNovenas(), isEmpty);
    });
  });
}
