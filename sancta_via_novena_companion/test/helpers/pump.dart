import 'package:flutter_test/flutter_test.dart';

/// Pumps in fixed steps until [predicate] returns true.
///
/// Kept local to Novena Companion's test suite so package tests never import
/// another package's `test/` directory through a `package:` URI.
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

/// Pumps [duration] without settling — wrapper for readability in tests that
/// previously used ad-hoc `await tester.pump(d)` loops.
Future<void> pumpFor(WidgetTester tester, Duration duration) async {
  await tester.pump(duration);
}
