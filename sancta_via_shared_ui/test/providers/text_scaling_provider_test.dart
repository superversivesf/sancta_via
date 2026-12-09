import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

void main() {
  testWidgets('scaled styles leave the app factor to the global scaler', (
    tester,
  ) async {
    late TextStyle titleStyle;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          textTheme: const TextTheme(titleLarge: TextStyle(fontSize: 22)),
        ),
        home: Builder(
          builder: (context) {
            titleStyle = const TextScaling(
              baseFontSize: 36,
            ).scaledTitleLarge(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(titleStyle.fontSize, 22);
  });
}
