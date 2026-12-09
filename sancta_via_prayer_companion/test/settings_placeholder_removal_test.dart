import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';

import 'package:prayer_companion/config/routes.dart';
import 'package:prayer_companion/main.dart';

/// The old notifications section shipped two placeholder toggles that did
/// nothing but show "Coming Soon" (consult P1-4). They are removed; the
/// section's master toggle is the real, persisted control.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(const {});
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

  testWidgets('notifications placeholders are gone, master toggle is real', (
    tester,
  ) async {
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    appRouter.go('/settings');
    await tester.pump();
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }

    Future<void> dragToBottom() async {
      for (var i = 0; i < 24; i++) {
        if (find.text('Notifications').evaluate().isNotEmpty) return;
        await tester.drag(
          find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
          const Offset(0, -500),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await dragToBottom();

    expect(tester.takeException(), isNull);

    // Enable the (real) master toggle; the placeholders only render while
    // notifications are enabled.
    await tester.tap(
      find
          .ancestor(
            of: find.text('Notifications'),
            matching: find.byType(SwitchListTile),
          )
          .last,
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Prayer Reminders'),
      findsNothing,
      reason: 'the placeholder toggle must not ship',
    );
    expect(
      find.text('Liturgical Calendar'),
      findsNothing,
      reason: 'the placeholder toggle must not ship',
    );
    expect(
      find.textContaining('Coming Soon'),
      findsNothing,
      reason: 'the settings screen must not offer fake controls',
    );

    // What remains is the shared master toggle (a real, persisted control).
    expect(find.text('Notifications'), findsWidgets);
  });
}
