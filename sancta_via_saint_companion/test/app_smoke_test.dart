import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saint_companion/app/app.dart';
import 'package:saint_companion/config/routes.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

void main() {
  testWidgets('SaintCompanionApp renders MaterialApp with Saints home header', (
    tester,
  ) async {
    // Override the liturgical day provider (the root of every other
    // liturgical provider) with a fixed day so the app never mounts
    // currentDateProvider's periodic timer in the fake-async test zone.
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          currentLiturgicalDayProvider.overrideWith(
            (ref) =>
                LiturgicalCalendarService.getDayForDate(DateTime(2026, 11, 12)),
          ),
        ],
        child: const SaintCompanionApp(),
      ),
    );

    // MaterialApp.router should be present
    expect(find.byType(MaterialApp), findsOneWidget);

    // Home shows a Text('Saints') header
    expect(find.text('Saints'), findsWidgets);
  });

  testWidgets('unknown route renders error screen with back-home affordance', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          currentLiturgicalDayProvider.overrideWith(
            (ref) =>
                LiturgicalCalendarService.getDayForDate(DateTime(2026, 11, 12)),
          ),
        ],
        child: const SaintCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to a bogus route
    appRouter.go('/nope');
    await tester.pumpAndSettle();

    // Back-home affordance must be rendered (targeted by text: the home
    // screen may also show its own keyed Retry buttons when the saints
    // database is unavailable in the test env)
    expect(find.widgetWithText(FilledButton, 'Back to Home'), findsOneWidget);

    // Tapping it returns to home
    await tester.tap(find.widgetWithText(FilledButton, 'Back to Home'));
    await tester.pumpAndSettle();
    expect(find.text('Saints'), findsWidgets);
  });

  testWidgets('app scaling composes with the platform text scale', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          currentLiturgicalDayProvider.overrideWith(
            (ref) =>
                LiturgicalCalendarService.getDayForDate(DateTime(2026, 11, 12)),
          ),
          effectiveTextScaleProvider.overrideWith((ref) => 1.2),
        ],
        child: const SaintCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();

    final scale = MediaQuery.of(
      tester.element(find.byType(Scaffold).first),
    ).textScaler.scale(1);
    expect(scale, closeTo(1.8, 0.0001));
  });
}
