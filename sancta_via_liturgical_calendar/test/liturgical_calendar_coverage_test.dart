import 'package:sancta_via_liturgical_calendar/sancta_via_liturgical_calendar.dart';
import 'package:test/test.dart';

void main() {
  group('Year-boundary coverage', () {
    test(
      'getDayForDate 2026-12-25 is Christmas white, not wall-clock year',
      () {
        final day = LiturgicalCalendarService.getDayForDate(
          DateTime(2026, 12, 25),
        );
        expect(day, isNotNull);
        expect(day!.season, equals('Christmas'));
        expect(day.celebration.color, equals('WHITE'));
        expect(day.celebration.name, contains('Christmas'));
      },
    );

    test(
      'getDayForDate 2027-01-01 is still Christmas, not already ordinary',
      () {
        final day = LiturgicalCalendarService.getDayForDate(
          DateTime(2027, 1, 1),
        );
        expect(day, isNotNull);
        expect(day!.season, equals('Christmas'));
        expect(day.season, isNot(contains('Ordinary')));
        // Mary, Mother of God falls in Christmastide, not ordinary time.
        expect(day.celebration.color, equals('WHITE'));
      },
    );

    test('year boundary uses injected date year, not DateTime.now()', () {
      // Pin that injected year drives lookup: Dec 25 is Christmas in both
      // 2026 and 2025, but the liturgical year number differs — proves the
      // parameter, not the wall clock, selects the calendar.
      final day2026 = LiturgicalCalendarService.getDayForDate(
        DateTime(2026, 12, 25),
      );
      final day2025 = LiturgicalCalendarService.getDayForDate(
        DateTime(2025, 12, 25),
      );
      expect(day2026, isNotNull);
      expect(day2025, isNotNull);
      expect(day2026!.date, equals('2026-12-25'));
      expect(day2025!.date, equals('2025-12-25'));
      expect(day2026.season, equals('Christmas'));
      expect(day2025.season, equals('Christmas'));
      expect(day2026.liturgicalYear.year, equals(2026));
      expect(day2025.liturgicalYear.year, equals(2025));
      expect(
        day2026.liturgicalYear.year,
        isNot(equals(day2025.liturgicalYear.year)),
      );
    });
  });
}
