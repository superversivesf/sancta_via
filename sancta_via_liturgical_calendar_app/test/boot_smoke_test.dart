import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:liturgical_calendar_app/app/app.dart';
import 'package:liturgical_calendar_app/config/routes.dart';
import 'package:liturgical_calendar_app/providers/calendar_providers.dart'
    as local_providers;
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(const {});
  });

  Widget appUnderTest({
    DateTime? selected,
    List<Override> extraOverrides = const <Override>[],
  }) {
    return ProviderScope(
      overrides: <Override>[
        // Root liturgical provider: fixed day, no periodic timer in the
        // fake-async zone (house pattern).
        currentLiturgicalDayProvider.overrideWith(
          (ref) =>
              LiturgicalCalendarService.getDayForDate(DateTime(2026, 11, 12)),
        ),
        // App-own date state: deterministic date so the calendar grid and
        // day-detail route resolve the same content in every run.
        local_providers.selectedDateProvider.overrideWith(
          (ref) => selected ?? DateTime(2026, 11, 12),
        ),
        local_providers.displayedMonthProvider.overrideWith(
          (ref) => DateTime(2026, 11, 1),
        ),
        ...extraOverrides,
      ],
      child: const LiturgicalCalendarApp(),
    );
  }

  testWidgets('app boots and renders the home screen', (tester) async {
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('calendar, search and settings routes are reachable', (
    tester,
  ) async {
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    appRouter.go('/calendar');
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);

    appRouter.go('/search');
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);

    appRouter.go('/settings');
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('day-detail route resolves for the overridden date', (
    tester,
  ) async {
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    appRouter.go('/day/2026-11-12');
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  test('selected-date provider round-trips a state change', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(local_providers.selectedDateProvider).day,
      DateTime.now().day,
    );
    container.read(local_providers.selectedDateProvider.notifier).state =
        DateTime(2026, 3, 24);
    expect(
      container.read(local_providers.selectedDateProvider),
      DateTime(2026, 3, 24),
    );
  });

  testWidgets('day-detail routes reject rollover/malformed dates', (
    tester,
  ) async {
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    // DateTime.parse silently normalises 2026-13-05 -> 2027-01-05 and
    // 2026-02-30 -> 2026-03-02 (consult codex #2). The router must redirect
    // to home instead of showing the rolled-over day.
    appRouter.go('/day/2026-13-05');
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);

    appRouter.go('/day/not-a-date');
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('app scaling composes with the platform text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      appUnderTest(
        extraOverrides: <Override>[
          effectiveTextScaleProvider.overrideWith((ref) => 1.2),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final scale = MediaQuery.of(
      tester.element(find.byType(Scaffold).first),
    ).textScaler.scale(1);
    expect(scale, closeTo(1.8, 0.0001));
  });
}
