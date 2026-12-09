import 'package:material_ui/material_ui.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sancta_via_liturgical_calendar/sancta_via_liturgical_calendar.dart';

import '../widgets/upcoming_feasts_list.dart';

List<LiturgicalDayData> _previewFeasts() {
  final dates = <DateTime>[
    DateTime(2026, 12, 8),
    DateTime(2026, 12, 12),
    DateTime(2026, 12, 25),
    DateTime(2027, 1, 1),
    DateTime(2027, 3, 25),
  ];
  final List<LiturgicalDayData> feasts = <LiturgicalDayData>[];
  for (final DateTime date in dates) {
    final LiturgicalDayData? day = LiturgicalCalendarService.getDayForDate(
      date,
    );
    if (day != null) {
      feasts.add(day);
    }
  }
  return feasts;
}

@Preview(name: 'Upcoming feasts', group: 'Calendar', size: Size(420, 300))
Widget upcomingFeastsPreview() {
  return ProviderScope(
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(body: UpcomingFeastsList(feasts: _previewFeasts())),
    ),
  );
}

@Preview(
  name: 'Large text',
  group: 'Calendar',
  size: Size(420, 420),
  textScaleFactor: 1.5,
)
Widget upcomingFeastsLargeTextPreview() => upcomingFeastsPreview();
