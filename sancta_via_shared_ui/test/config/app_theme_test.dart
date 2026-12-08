import 'package:flutter_test/flutter_test.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

void main() {
  test('AppTheme resolves Crimson as a package font', () {
    final theme = AppTheme.lightTheme();

    expect(
      theme.textTheme.headlineLarge?.fontFamily,
      'packages/sancta_via_shared_ui/Crimson',
    );
    expect(
      theme.textTheme.titleMedium?.fontFamily,
      'packages/sancta_via_shared_ui/Crimson',
    );
  });
}
