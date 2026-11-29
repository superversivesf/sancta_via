import 'package:flutter/material.dart';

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
  double get scaleFactor => (baseFontSize / 18.0).clamp(0.67, 1.5);

  TextStyle scaledDisplayLarge(BuildContext context) =>
      (Theme.of(context).textTheme.displayLarge ??
              const TextStyle(fontSize: 57))
          .copyWith(fontSize: 57 * (scaleFactor * 0.9));

  TextStyle scaledDisplayMedium(BuildContext context) =>
      (Theme.of(context).textTheme.displayMedium ??
              const TextStyle(fontSize: 45))
          .copyWith(fontSize: 45 * (scaleFactor * 0.9));

  TextStyle scaledDisplaySmall(BuildContext context) =>
      (Theme.of(context).textTheme.displaySmall ??
              const TextStyle(fontSize: 36))
          .copyWith(fontSize: 36 * (scaleFactor * 0.95));

  TextStyle scaledHeadlineLarge(BuildContext context) =>
      (Theme.of(context).textTheme.headlineLarge ??
              const TextStyle(fontSize: 32))
          .copyWith(fontSize: 32 * scaleFactor);

  TextStyle scaledHeadlineMedium(BuildContext context) =>
      (Theme.of(context).textTheme.headlineMedium ??
              const TextStyle(fontSize: 28))
          .copyWith(fontSize: 28 * scaleFactor);

  TextStyle scaledHeadlineSmall(BuildContext context) =>
      (Theme.of(context).textTheme.headlineSmall ??
              const TextStyle(fontSize: 24))
          .copyWith(fontSize: 24 * scaleFactor);

  TextStyle scaledTitleLarge(BuildContext context) =>
      (Theme.of(context).textTheme.titleLarge ?? const TextStyle(fontSize: 22))
          .copyWith(fontSize: 22 * scaleFactor);

  TextStyle scaledTitleMedium(BuildContext context) =>
      (Theme.of(context).textTheme.titleMedium ?? const TextStyle(fontSize: 16))
          .copyWith(fontSize: 16 * scaleFactor);

  TextStyle scaledTitleSmall(BuildContext context) =>
      (Theme.of(context).textTheme.titleSmall ?? const TextStyle(fontSize: 14))
          .copyWith(fontSize: 14 * scaleFactor);

  TextStyle scaledBodyLarge(BuildContext context) =>
      (Theme.of(context).textTheme.bodyLarge ?? const TextStyle(fontSize: 16))
          .copyWith(fontSize: 16 * scaleFactor);

  TextStyle scaledBodyMedium(BuildContext context) =>
      (Theme.of(context).textTheme.bodyMedium ?? const TextStyle(fontSize: 14))
          .copyWith(fontSize: 14 * scaleFactor);

  TextStyle scaledBodySmall(BuildContext context) =>
      (Theme.of(context).textTheme.bodySmall ?? const TextStyle(fontSize: 12))
          .copyWith(fontSize: 12 * scaleFactor);

  TextStyle scaledLabelLarge(BuildContext context) =>
      (Theme.of(context).textTheme.labelLarge ?? const TextStyle(fontSize: 14))
          .copyWith(fontSize: 14 * scaleFactor);

  TextStyle scaledLabelMedium(BuildContext context) =>
      (Theme.of(context).textTheme.labelMedium ?? const TextStyle(fontSize: 12))
          .copyWith(fontSize: 12 * scaleFactor);

  TextStyle scaledLabelSmall(BuildContext context) =>
      (Theme.of(context).textTheme.labelSmall ?? const TextStyle(fontSize: 11))
          .copyWith(fontSize: 11 * scaleFactor);
}

/// App-specific extensions live in their apps (bible: scaledBibleText,
/// prayer: scaledPrayerText). Confession has no extra method.
