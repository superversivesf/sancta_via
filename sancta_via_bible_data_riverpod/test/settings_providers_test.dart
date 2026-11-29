import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bible_data_riverpod/src/providers/search_providers.dart';
import 'package:bible_data_riverpod/src/providers/settings_providers.dart';

void main() {
  group('SearchSettingsNotifier - OT/NT exclusivity', () {
    test('enabling OT disables NT', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchSettingsProvider.notifier);

      // Enable NT first.
      notifier.toggleNewTestamentOnly();
      expect(container.read(searchSettingsProvider).newTestamentOnly, isTrue);
      expect(container.read(searchSettingsProvider).oldTestamentOnly, isFalse);

      // Enabling OT must disable NT.
      notifier.toggleOldTestamentOnly();
      expect(container.read(searchSettingsProvider).oldTestamentOnly, isTrue);
      expect(container.read(searchSettingsProvider).newTestamentOnly, isFalse);
    });

    test('enabling NT disables OT', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchSettingsProvider.notifier);

      notifier.toggleOldTestamentOnly();
      expect(container.read(searchSettingsProvider).oldTestamentOnly, isTrue);

      notifier.toggleNewTestamentOnly();
      expect(container.read(searchSettingsProvider).newTestamentOnly, isTrue);
      expect(container.read(searchSettingsProvider).oldTestamentOnly, isFalse);
    });

    test('toggling OT off does not re-enable NT', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchSettingsProvider.notifier);

      notifier.toggleOldTestamentOnly();
      expect(container.read(searchSettingsProvider).oldTestamentOnly, isTrue);

      notifier.toggleOldTestamentOnly();
      expect(container.read(searchSettingsProvider).oldTestamentOnly, isFalse);
      expect(container.read(searchSettingsProvider).newTestamentOnly, isFalse);
    });
  });

  group('SearchHistoryNotifier', () {
    test('blank history entry is ignored', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchHistoryProvider.notifier);

      notifier.addSearch('   ');
      expect(container.read(searchHistoryProvider), isEmpty);

      notifier.addSearch('');
      expect(container.read(searchHistoryProvider), isEmpty);

      notifier.addSearch('\t\n');
      expect(container.read(searchHistoryProvider), isEmpty);
    });

    test('duplicate history entry is deduplicated', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchHistoryProvider.notifier);

      notifier.addSearch('love');
      notifier.addSearch('peace');
      notifier.addSearch('love');

      final history = container.read(searchHistoryProvider);
      expect(history, equals(['love', 'peace']));
      expect(history.length, equals(2));
    });

    test('duplicate with surrounding whitespace is deduplicated via trim', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchHistoryProvider.notifier);

      notifier.addSearch('grace');
      notifier.addSearch('  grace  ');

      final history = container.read(searchHistoryProvider);
      expect(history, equals(['grace']));
      expect(history.length, equals(1));
    });

    test('history cap is 20 items', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchHistoryProvider.notifier);

      for (var i = 0; i < 25; i++) {
        notifier.addSearch('query $i');
      }

      final history = container.read(searchHistoryProvider);
      expect(history.length, equals(20));
      // Most recent should be at front.
      expect(history.first, equals('query 24'));
      // Oldest surviving entry should be query 5 (0-4 evicted).
      expect(history.last, equals('query 5'));
      // Evicted entries must be absent.
      expect(history.contains('query 0'), isFalse);
      expect(history.contains('query 4'), isFalse);
    });

    test('recent view is 5 items', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchHistoryProvider.notifier);

      for (var i = 0; i < 10; i++) {
        notifier.addSearch('item $i');
      }

      final recent = container.read(recentSearchesProvider);
      expect(recent.length, equals(5));
      expect(
        recent,
        equals(['item 9', 'item 8', 'item 7', 'item 6', 'item 5']),
      );
    });

    test('recent view returns fewer than 5 when history is short', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchHistoryProvider.notifier);

      notifier.addSearch('alpha');
      notifier.addSearch('beta');

      final recent = container.read(recentSearchesProvider);
      expect(recent, equals(['beta', 'alpha']));
    });

    test('recent view is empty when history is empty', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final recent = container.read(recentSearchesProvider);
      expect(recent, isEmpty);
    });
  });
}
