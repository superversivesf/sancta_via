import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayer_companion/providers/text_scaling_provider.dart';

void main() {
  testWidgets('scaledPrayerText leaves the app factor to the global scaler', (
    tester,
  ) async {
    late TextStyle style;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            style = const TextScaling(
              baseFontSize: 36,
            ).scaledPrayerText(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(style.fontSize, 18);
  });
}
