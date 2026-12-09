import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

void main() {
  group('textScaleClampedBuilder', () {
    testWidgets('clamps scaling and applies effective scale', (tester) async {
      const effectiveScale = 1.2;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              textScaleClampedBuilder(effectiveScale, context, child),
          home: const Scaffold(body: Text('Hello')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      final mediaQuery = tester
          .element(find.text('Hello'))
          .findAncestorWidgetOfExactType<MediaQuery>();
      expect(mediaQuery, isNotNull);
    });

    testWidgets('renders child with different effective scales', (
      tester,
    ) async {
      for (final scale in [0.8, 1.0, 1.5, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) =>
                textScaleClampedBuilder(scale, context, child),
            home: Scaffold(body: Text('Scale $scale')),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Scale $scale'), findsOneWidget);
      }
    });

    testWidgets('applies TextScaler.linear with effective scale', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              textScaleClampedBuilder(1.5, context, child),
          home: const Scaffold(body: Text('Scaled')),
        ),
      );
      await tester.pumpAndSettle();
      final mediaQuery = tester
          .element(find.text('Scaled'))
          .findAncestorWidgetOfExactType<MediaQuery>();
      expect(mediaQuery, isNotNull);
      expect(mediaQuery!.data.textScaler, equals(const TextScaler.linear(1.5)));
    });

    testWidgets('composes the platform scale with the app scale', (
      tester,
    ) async {
      double? effectiveScale;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Builder(
            builder: (context) => textScaleClampedBuilder(
              1.2,
              context,
              Builder(
                builder: (innerContext) {
                  effectiveScale =
                      MediaQuery.textScalerOf(innerContext).scale(10) / 10;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      expect(effectiveScale, closeTo(1.8, 0.0001));
    });

    testWidgets('clamps the composed scale to the documented maximum', (
      tester,
    ) async {
      double? effectiveScale;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Builder(
            builder: (context) => textScaleClampedBuilder(
              1.5,
              context,
              Builder(
                builder: (innerContext) {
                  effectiveScale =
                      MediaQuery.textScalerOf(innerContext).scale(10) / 10;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      expect(effectiveScale, closeTo(2.0, 0.0001));
    });
  });

  group('SettingsSectionHeader', () {
    testWidgets('renders title text', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SettingsSectionHeader(title: 'General')),
        ),
      );
      expect(find.text('General'), findsOneWidget);
    });

    testWidgets('applies custom padding', (tester) async {
      const customPadding = EdgeInsets.all(8);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SettingsSectionHeader(
              title: 'Custom',
              padding: customPadding,
            ),
          ),
        ),
      );
      expect(find.text('Custom'), findsOneWidget);
      final padding = tester.widget<Padding>(find.byType(Padding).first);
      expect(padding.padding, equals(customPadding));
    });
  });
}
