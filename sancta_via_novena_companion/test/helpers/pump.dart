import 'package:flutter_test/flutter_test.dart';

/// Pumps in fixed steps until [predicate] returns true.
///
/// Avoids `pumpAndSettle` so spinners/animations cannot hang the test.
/// Promoted from `sancta_via_saint_companion/integration_test/francis_detail_drive_test.dart:54-65`.
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 10),
  Duration step = const Duration(milliseconds: 50),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(step);
    if (predicate()) {
      return;
    }
  }
  if (predicate()) {
    return;
  }
  fail('pumpUntil timed out after $timeout');
}

/// Pumps [duration] without settling.
Future<void> pumpFor(WidgetTester tester, Duration duration) async {
  await tester.pump(duration);
}
