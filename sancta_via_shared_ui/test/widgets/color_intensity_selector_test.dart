import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

Widget _wrap(Widget child) {
  return ProviderScope(
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ColorIntensitySelector', () {
    testWidgets('renders ListTile with default title', (tester) async {
      await tester.pumpWidget(_wrap(const ColorIntensitySelector()));
      await tester.pumpAndSettle();
      expect(find.text('Color Intensity'), findsOneWidget);
      expect(find.byType(DropdownButton<ColorIntensity>), findsOneWidget);
      expect(find.byIcon(Icons.palette), findsOneWidget);
    });

    testWidgets('shows custom title and subtitle', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const ColorIntensitySelector(
            title: 'Palette',
            subtitle: 'Select intensity',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Palette'), findsOneWidget);
      expect(find.text('Select intensity'), findsOneWidget);
    });

    testWidgets('dropdownOnly renders only dropdown', (tester) async {
      await tester.pumpWidget(
        _wrap(const ColorIntensitySelector(dropdownOnly: true)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DropdownButton<ColorIntensity>), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('dropdown contains all ColorIntensity values', (tester) async {
      await tester.pumpWidget(_wrap(const ColorIntensitySelector()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<ColorIntensity>));
      await tester.pumpAndSettle();
      for (final intensity in ColorIntensity.values) {
        expect(find.text(intensity.displayName), findsWidgets);
      }
    });

    testWidgets('supports custom leading widget', (tester) async {
      await tester.pumpWidget(
        _wrap(const ColorIntensitySelector(leading: Icon(Icons.colorize))),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.colorize), findsOneWidget);
    });
  });
}
