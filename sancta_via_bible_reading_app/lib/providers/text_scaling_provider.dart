import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

export 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart'
    show TextScaling;

import 'bible_app_settings_provider.dart';

/// Provider that creates scaled text styles based on user's font size preference.
final textScaleProvider = Provider<TextScaling>((ref) {
  final settings = ref.watch(bibleAppSettingsProvider);
  return TextScaling(baseFontSize: settings.fontSize);
});

extension BibleTextScaling on TextScaling {
  /// Helper for Bible text with custom styling.
  TextStyle scaledBibleText(
    BuildContext context, {
    Color? color,
    double lineHeight = 1.6,
  }) {
    final baseStyle = TextStyle(
      fontSize: baseFontSize,
      height: lineHeight,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );
    return baseStyle;
  }
}
