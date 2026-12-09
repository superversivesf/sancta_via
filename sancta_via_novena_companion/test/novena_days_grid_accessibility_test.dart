import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novena_companion/features/novenas/models/novena.dart';
import 'package:novena_companion/features/novenas/providers/novena_providers.dart';
import 'package:novena_companion/features/novenas/providers/novena_state_provider.dart';
import 'package:novena_companion/features/novenas/views/active_novena_dashboard.dart';

/// The nine day tiles are fixed square grid cells. Their icon + label
/// content must stay inside the tile at accessibility text scales (an
/// 11px bottom overflow appeared at 2.0 before the fix).
void main() {
  testWidgets('day tiles fit their content at platform scale 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final novena = Novena(
      id: 'test-novena',
      title: 'Test Novena',
      description: 'Test',
      saint: 'Test Saint',
      feastDay: 'January 1',
      intention: 'Test',
      instructions: 'Test',
      days: <NovenaDay>[
        for (var i = 1; i <= 9; i++)
          NovenaDay(
            day: i,
            title: 'Day $i',
            openingPrayer: 'a',
            dailyPrayer: 'b',
            closingPrayer: 'c',
            reflection: 'd',
            intentionPrayer: 'e',
          ),
      ],
      source: 'test',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          novenaStateProvider.overrideWith((ref) {
            final NovenaStateNotifier notifier = NovenaStateNotifier();
            notifier.state = ActiveNovena(
              novenaId: 'test-novena',
              startDate: DateTime(2026, 12, 1),
              reminderTime: const TimeOfDay(hour: 8, minute: 0),
              reminderFrequency: ReminderInterval.threeHours,
              completedDays: List<bool>.filled(9, false),
            );
            return notifier;
          }),
          novenaByIdProvider.overrideWith((ref, id) async => novena),
        ],
        child: const MaterialApp(home: ActiveNovenaDashboard()),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(tester.takeException(), isNull);
    expect(find.text('Day 9'), findsOneWidget);
    final Rect tileRect = tester.getRect(
      find.ancestor(of: find.text('Day 9'), matching: find.byType(Container)),
    );
    final Rect textRect = tester.getRect(find.text('Day 9'));
    expect(
      textRect.bottom,
      lessThanOrEqualTo(tileRect.bottom + 0.1),
      reason: 'the day label must stay inside its tile',
    );
  });
}
