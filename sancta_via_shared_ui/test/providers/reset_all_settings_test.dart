import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

/// resetAllSettings must reset and PERSIST all three settings stores:
/// the base model, theme mode, and colour intensity. Before the helper
/// existed, "reset all settings" kept a chosen dark theme and muted
/// intensity (consult round-2 claim 4, CONFIRMED by all three agents).
/// Captures a real [Ref] from a test provider so callers outside the
/// Riverpod graph can pass it to helpers that take one.
final refProvider = Provider<Ref>((ref) => ref);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('resets and persists base, theme mode and colour intensity', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(const <String, Object>{
      'sancta_via_base_settings':
          '{"fontSize": 24, '
          '"textScalingMode": 2, "defaultLanguage": 1, '
          '"notificationsEnabled": true}',
      'themeMode': 2, // dark
      'colorIntensity': 1, // muted
    });

    late ProviderContainer container;
    await tester.pumpWidget(
      ProviderScope(
        child: Builder(
          builder: (context) {
            container = ProviderScope.containerOf(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    addTearDown(container.dispose);
    // Drains the settings/theme notifiers' async SharedPreferences loads so
    // the pre-reset state is actually on disk, not just in memory.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    await resetAllSettings(container.read(refProvider));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final prefs = await SharedPreferences.getInstance();
    final base =
        jsonDecode(prefs.getString('sancta_via_base_settings') ?? '{}')
            as Map<String, dynamic>;
    expect(base['fontSize'], 18.0, reason: 'base model back to 18pt default');
    expect(
      prefs.getInt('themeMode'),
      ThemeMode.system.index,
      reason: 'dark theme must not survive a full reset',
    );
    expect(
      prefs.getInt('colorIntensity'),
      ColorIntensity.vibrant.index,
      reason: 'muted intensity must not survive a full reset',
    );

    expect(container.read(themeModeProvider), ThemeMode.system);
    expect(container.read(colorIntensityProvider), ColorIntensity.vibrant);
    expect(container.read(baseSettingsProvider).fontSize, 18.0);
  });
}
