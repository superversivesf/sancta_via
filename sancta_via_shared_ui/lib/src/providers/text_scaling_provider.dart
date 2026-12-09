import 'package:material_ui/material_ui.dart';

/// Shared text-scaling helper — hoisted from three app-local copies
/// (prayer, confession, bible) so scaling stays single-source.
///
/// Base font size is 18; [scaleFactor] is clamped to prevent extreme sizes.
/// Use via an app-specific `Provider<TextScaling>` that reads that app's
/// settings, e.g. `Provider((ref) => TextScaling(baseFontSize: settings.fontSize))`.
class TextScaling {
  final double baseFontSize;

  const TextScaling({required this.baseFontSize});

  /// Scale factor relative to the 18pt baseline, clamped to 0.67–1.5.
  ///
  /// The app-level `MediaQuery` scaler owns text scaling. Keep this for
  /// layout decisions such as icon size and tile density so the preference is
  /// not applied a second time through `scaled*` styles.
  double get scaleFactor => (baseFontSize / 18.0).clamp(0.67, 1.5);

  TextStyle _themeStyle(TextStyle? style, double fallbackSize) {
    return style ?? TextStyle(fontSize: fallbackSize);
  }

  TextStyle scaledDisplayLarge(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.displayLarge, 57);

  TextStyle scaledDisplayMedium(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.displayMedium, 45);

  TextStyle scaledDisplaySmall(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.displaySmall, 36);

  TextStyle scaledHeadlineLarge(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.headlineLarge, 32);

  TextStyle scaledHeadlineMedium(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.headlineMedium, 28);

  TextStyle scaledHeadlineSmall(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.headlineSmall, 24);

  TextStyle scaledTitleLarge(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.titleLarge, 22);

  TextStyle scaledTitleMedium(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.titleMedium, 16);

  TextStyle scaledTitleSmall(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.titleSmall, 14);

  TextStyle scaledBodyLarge(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.bodyLarge, 16);

  TextStyle scaledBodyMedium(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.bodyMedium, 14);

  TextStyle scaledBodySmall(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.bodySmall, 12);

  TextStyle scaledLabelLarge(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.labelLarge, 14);

  TextStyle scaledLabelMedium(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.labelMedium, 12);

  TextStyle scaledLabelSmall(BuildContext context) =>
      _themeStyle(Theme.of(context).textTheme.labelSmall, 11);
}

/// App-specific extensions live in their apps (bible: scaledBibleText,
/// prayer: scaledPrayerText). Confession has no extra method.
