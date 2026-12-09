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

  group('FontSizeSelector', () {
    testWidgets('renders with default title and slider', (tester) async {
      await tester.pumpWidget(_wrap(const FontSizeSelector()));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('Preview'), findsOneWidget);
    });

    testWidgets('shows custom title and subtitle', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const FontSizeSelector(title: 'Custom Font', subtitle: 'Adjust size'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Custom Font'), findsOneWidget);
      expect(find.text('Adjust size'), findsOneWidget);
    });

    testWidgets('hides preview when showPreview false', (tester) async {
      await tester.pumpWidget(
        _wrap(const FontSizeSelector(showPreview: false)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Preview'), findsNothing);
    });

    testWidgets('hides slider when showSlider false', (tester) async {
      await tester.pumpWidget(_wrap(const FontSizeSelector(showSlider: false)));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsNothing);
    });

    testWidgets('shows dropdown when showDropdown true', (tester) async {
      await tester.pumpWidget(
        _wrap(const FontSizeSelector(showDropdown: true)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DropdownButton<TextScalingMode>), findsOneWidget);
    });

    testWidgets('dropdownOnly shows only dropdown', (tester) async {
      await tester.pumpWidget(
        _wrap(const FontSizeSelector(showDropdown: true, showSlider: false)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DropdownButton<TextScalingMode>), findsOneWidget);
      expect(find.byType(Slider), findsNothing);
    });

    testWidgets('shows custom preview text', (tester) async {
      await tester.pumpWidget(
        _wrap(const FontSizeSelector(previewText: 'Custom preview content')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Custom preview content'), findsOneWidget);
    });
  });

  group('CompactFontSizeSelector', () {
    testWidgets('renders ListTile with font size label', (tester) async {
      await tester.pumpWidget(_wrap(const CompactFontSizeSelector()));
      await tester.pumpAndSettle();
      expect(find.text('Font Size'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.byIcon(Icons.text_fields), findsOneWidget);
    });
  });

  group('FontSizeSlider', () {
    testWidgets('renders slider with default bounds', (tester) async {
      await tester.pumpWidget(_wrap(const FontSizeSlider()));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
    });

    testWidgets('respects custom min max divisions', (tester) async {
      await tester.pumpWidget(
        _wrap(const FontSizeSlider(min: 10, max: 40, divisions: 10)),
      );
      await tester.pumpAndSettle();
      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.min, equals(10));
      expect(slider.max, equals(40));
      expect(slider.divisions, equals(10));
    });
  });
}
