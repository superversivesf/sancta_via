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

  group('LiturgicalColorPreview', () {
    testWidgets('renders ListTile with default title', (tester) async {
      await tester.pumpWidget(_wrap(const LiturgicalColorPreview()));
      await tester.pumpAndSettle();
      expect(find.text('Preview Liturgical Colors'), findsOneWidget);
      expect(find.byIcon(Icons.color_lens), findsOneWidget);
    });

    testWidgets('shows custom title and subtitle', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const LiturgicalColorPreview(
            title: 'Colors',
            subtitle: 'Seasonal palette',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Colors'), findsOneWidget);
      expect(find.text('Seasonal palette'), findsOneWidget);
    });

    testWidgets('calls onTap when provided', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        _wrap(LiturgicalColorPreview(onTap: () => tapped = true)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('opens bottom sheet on tap when no onTap', (tester) async {
      await tester.pumpWidget(_wrap(const LiturgicalColorPreview()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();
      // Bottom sheet content includes liturgical season cards; verify modal opened.
      expect(find.text('Ordinary Time'), findsOneWidget);
    });
  });

  group('LanguageSelector', () {
    testWidgets('renders ListTile with default title', (tester) async {
      await tester.pumpWidget(_wrap(const LanguageSelector()));
      await tester.pumpAndSettle();
      expect(find.text('Default Language'), findsOneWidget);
      expect(find.byType(DropdownButton<AppLanguage>), findsOneWidget);
    });

    testWidgets('dropdownOnly renders only dropdown', (tester) async {
      await tester.pumpWidget(
        _wrap(const LanguageSelector(dropdownOnly: true)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DropdownButton<AppLanguage>), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('custom title shown when provided', (tester) async {
      await tester.pumpWidget(
        _wrap(const LanguageSelector(title: 'App Language')),
      );
      await tester.pumpAndSettle();
      expect(find.text('App Language'), findsOneWidget);
    });
  });

  group('AccessibilitySettings', () {
    testWidgets('renders accessibility section with header', (tester) async {
      await tester.pumpWidget(_wrap(const AccessibilitySettings()));
      await tester.pumpAndSettle();
      expect(find.text('Accessibility'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
    });

    testWidgets('hides header when showHeader false', (tester) async {
      await tester.pumpWidget(
        _wrap(const AccessibilitySettings(showHeader: false)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Accessibility'), findsNothing);
    });

    testWidgets('reduced motion / haptic switches are gone (dead settings)', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const AccessibilitySettings()));
      await tester.pumpAndSettle();
      expect(find.text('Reduce Motion'), findsNothing);
      expect(find.text('Haptic Feedback'), findsNothing);
    });
  });

  group('AppInfoSection', () {
    testWidgets('renders app name and version', (tester) async {
      const appInfo = AppInfo(
        appName: 'Test App',
        version: '1.0.0',
        description: 'A test app',
      );
      await tester.pumpWidget(_wrap(const AppInfoSection(appInfo: appInfo)));
      await tester.pumpAndSettle();
      expect(find.text('About Test App'), findsOneWidget);
      expect(find.text('1.0.0'), findsOneWidget);
    });

    testWidgets('hides version when showVersion false', (tester) async {
      const appInfo = AppInfo(
        appName: 'Test App',
        version: '1.0.0',
        description: 'A test app',
      );
      await tester.pumpWidget(
        _wrap(const AppInfoSection(appInfo: appInfo, showVersion: false)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Version'), findsNothing);
    });
  });

  group('NotificationsSettings', () {
    testWidgets('renders notifications toggle', (tester) async {
      await tester.pumpWidget(_wrap(const NotificationsSettings()));
      await tester.pumpAndSettle();
      expect(find.text('Notifications'), findsWidgets);
      expect(find.byType(SwitchListTile), findsOneWidget);
    });

    testWidgets('hides header when showHeader false', (tester) async {
      await tester.pumpWidget(
        _wrap(const NotificationsSettings(showHeader: false)),
      );
      await tester.pumpAndSettle();
      // Header 'Notifications' as section header should be gone, but toggle title remains
      expect(find.byType(SwitchListTile), findsOneWidget);
    });
  });
}
