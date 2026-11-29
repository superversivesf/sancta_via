import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

export 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart'
    show TextScaling;

import 'prayer_app_settings_provider.dart';

/// Provider that creates scaled text styles based on user's font size preference.
final textScaleProvider = Provider<TextScaling>((ref) {
  final settings = ref.watch(prayerAppSettingsProvider);
  return TextScaling(baseFontSize: settings.fontSize);
});

extension PrayerTextScaling on TextScaling {
  /// Helper for prayer text with custom styling.
  TextStyle scaledPrayerText(
    BuildContext context, {
    String language = 'English',
    Color? color,
  }) {
    final baseStyle = TextStyle(
      fontSize: baseFontSize,
      height: language == 'Latin' ? 1.8 : 1.6,
      fontStyle: language != 'English' ? FontStyle.italic : FontStyle.normal,
      fontFamily: language == 'Latin' ? 'serif' : null,
      color: color,
    );
    return baseStyle;
  }
}
