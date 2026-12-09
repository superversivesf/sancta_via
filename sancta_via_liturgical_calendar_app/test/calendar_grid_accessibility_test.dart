import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liturgical_calendar_app/screens/calendar/calendar_screen.dart';
import 'package:liturgical_calendar_app/providers/calendar_providers.dart'
    as local_providers;
import 'package:sancta_via_liturgical_calendar/sancta_via_liturgical_calendar.dart';

/// Calendar day cells are fixed square grid tiles. At accessibility text
/// scales a day number plus its celebration icon must still fit inside the
/// cell (it overflowed by 45px at 2.0 before the fix).
LiturgicalDayData _day(DateTime date, String rank) {
  return LiturgicalDayData(
    date:
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}',
    season: 'Ordinary Time',
    seasonKey: 'ordinary-time',
    celebration: LiturgicalCelebration(
      key: 'test',
      name: 'Test Feast',
      type: 'fixed',
      rank: rank,
      color: 'green',
      colorName: 'green',
      source: 'test',
      prioritized: false,
      titles: const <String>[],
    ),
    liturgicalYear: const LiturgicalYearInfo(
      year: 2026,
      cycle: LiturgicalCycle(key: 0, value: 'C'),
      week: 30,
      day: 2,
      weekOfSeason: 2,
    ),
    psalterWeek: const PsalterWeek(key: 4, value: '4'),
  );
}

void main() {
  testWidgets('day cell with celebration icon fits at platform scale 2.0', (
    tester,
  ) async {
    final month = DateTime(2026, 11, 1);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          local_providers.displayedMonthProvider.overrideWith((ref) => month),
          local_providers.selectedDateProvider.overrideWith(
            (ref) => DateTime(2026, 11, 12),
          ),
          local_providers.monthLiturgicalDaysProvider.overrideWith(
            (ref) => <int, LiturgicalDayData>{
              3: _day(DateTime(2026, 11, 3), 'SOLEMNITY'),
            },
          ),
          local_providers.upcomingFeastsProvider.overrideWith((ref) => []),
        ],
        child: const MaterialApp(home: CalendarScreen()),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(tester.takeException(), isNull);

    // The November 3 cell carries a star icon; its content must stay inside
    // the cell.
    final icon = find.byIcon(Icons.star);
    expect(icon, findsOneWidget);
    final Rect cellRect = tester.getRect(
      find.ancestor(of: icon, matching: find.byType(Container)).first,
    );
    expect(
      tester.getRect(icon).bottom,
      lessThanOrEqualTo(cellRect.bottom + 0.1),
      reason: 'the celebration icon must stay inside its day cell',
    );
  });
}
