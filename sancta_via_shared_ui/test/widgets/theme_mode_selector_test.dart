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

  group('ThemeModeSelector', () {
    testWidgets('renders ListTile with default title', (tester) async {
      await tester.pumpWidget(_wrap(const ThemeModeSelector()));
      await tester.pumpAndSettle();
      expect(find.text('Theme Mode'), findsOneWidget);
      expect(find.byType(DropdownButton<ThemeMode>), findsOneWidget);
      expect(find.byIcon(Icons.brightness_6), findsOneWidget);
    });

    testWidgets('shows custom title and subtitle', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const ThemeModeSelector(
            title: 'Appearance',
            subtitle: 'Pick a theme',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Pick a theme'), findsOneWidget);
    });

    testWidgets('dropdownOnly renders only dropdown', (tester) async {
      await tester.pumpWidget(
        _wrap(const ThemeModeSelector(dropdownOnly: true)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DropdownButton<ThemeMode>), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('dropdown contains all ThemeMode values', (tester) async {
      await tester.pumpWidget(_wrap(const ThemeModeSelector()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<ThemeMode>));
      await tester.pumpAndSettle();
      for (final mode in ThemeMode.values) {
        expect(find.text(mode.displayName), findsWidgets);
      }
    });

    testWidgets('supports custom leading widget', (tester) async {
      await tester.pumpWidget(
        _wrap(const ThemeModeSelector(leading: Icon(Icons.dark_mode))),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.dark_mode), findsOneWidget);
    });
  });
}
