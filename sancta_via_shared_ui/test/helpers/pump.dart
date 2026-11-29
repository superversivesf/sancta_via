import 'package:flutter_test/flutter_test.dart';

/// Pumps in fixed steps until [predicate] returns true.
///
/// Does not use `pumpAndSettle` so perpetual spinners/animations cannot hang
/// the test. Polls every 50 ms (matching the existing integration-test helper)
/// until [timeout] elapses, then fails.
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
  // One final check after timeout.
  if (predicate()) {
    return;
  }
  fail('pumpUntil timed out after $timeout');
}

/// Pumps [duration] without settling — wrapper for readability in tests that
/// previously used ad-hoc `await tester.pump(d)` loops.
Future<void> pumpFor(WidgetTester tester, Duration duration) async {
  await tester.pump(duration);
}
