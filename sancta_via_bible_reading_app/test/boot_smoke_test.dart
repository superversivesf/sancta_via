import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';

import 'package:bible_reading_app/config/routes.dart';
import 'package:bible_reading_app/main.dart';

void main() {
  Widget appUnderTest() {
    // Override the liturgical date stream with a fixed single-value stream
    // following the house pattern (prayer_companion/test/boot_smoke_test.dart:44).
    return ProviderScope(
      overrides: <Override>[
        currentDateProvider.overrideWith(
          (ref) => Stream.value(DateTime(2026, 1, 1)),
        ),
      ],
      child: const BibleReadingApp(),
    );
  }

  testWidgets('app boots and renders without crashing', (tester) async {
    SharedPreferences.setMockInitialValues(const <String, Object>{
      'onboarding_completed': true,
      'database_initialized': true,
    });

    await tester.pumpWidget(appUnderTest());
    // Advance past onboarding's 1.5s deferred navigation (onboarding_screen:71)
    // plus the 500ms database bootstrap delay.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Page Not Found'), findsNothing);
  });

  testWidgets('principal routes are reachable', (tester) async {
    SharedPreferences.setMockInitialValues(const <String, Object>{
      'onboarding_completed': true,
      'database_initialized': true,
    });

    await tester.pumpWidget(appUnderTest());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    for (final route in <String>[
      '/bible-lookup',
      '/bible-search',
      '/reading-plan',
      '/settings',
    ]) {
      appRouter.go(route);
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(find.byType(MaterialApp), findsOneWidget, reason: route);
      expect(find.text('Page Not Found'), findsNothing, reason: route);
    }

    appRouter.go('/');
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Page Not Found'), findsNothing);
  });
}
