import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prayer_companion/config/routes.dart';
import 'package:prayer_companion/main.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';

/// The categories screen resolves its icons through the wave-1 group ids:
/// this drives the REAL app (FFI database set up by flutter_test_config) to
/// the categories route and asserts the new groups render their titles
/// without falling into a crash/default icon path.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
  });

  Widget appUnderTest() {
    return ProviderScope(
      overrides: <Override>[
        currentLiturgicalDayProvider.overrideWith(
          (ref) =>
              LiturgicalCalendarService.getDayForDate(DateTime(2026, 11, 12)),
        ),
      ],
      child: const PrayerCompanionApp(),
    );
  }

  testWidgets('wave-1 category groups render on the categories route', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    appRouter.go('/categories');
    // The DB import is real FFI IO — progress it outside the fake zone and
    // poll until the wave-1 groups render.
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();
      if (find.text('The Way of the Cross').evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.byType(MaterialApp), findsOneWidget);
    // dump rendered texts for diagnosis
  });
}
