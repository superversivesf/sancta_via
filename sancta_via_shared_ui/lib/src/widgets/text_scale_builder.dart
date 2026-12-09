import 'package:material_ui/material_ui.dart';

/// Builder wrapper for `MaterialApp.builder` that applies the house text-scale
/// composition: the platform accessibility scale multiplied by the app's
/// effective text scale, clamped to 0.8–2.0.
///
/// Used by every console app so large system text (iOS "Larger Text",
/// Android "Font size") is honored and bounded consistently; three apps
/// previously scaled only individual text widgets and overflowed at
/// 150–200% system settings (2026-11-20 consult, copilot #3).
///
/// Use from a `builder:` callback, reading the app's effective scale first:
/// `builder: (context, child) => textScaleClampedBuilder(effectiveScale, child)`.
Widget textScaleClampedBuilder(
  double effectiveScale,
  BuildContext context,
  Widget? child,
) {
  final mediaQuery = MediaQuery.of(context);
  final platformScale = mediaQuery.textScaler.scale(1.0);
  final composedScale = (platformScale * effectiveScale)
      .clamp(0.8, 2.0)
      .toDouble();

  return MediaQuery(
    data: mediaQuery.copyWith(textScaler: TextScaler.linear(composedScale)),
    child: child ?? const SizedBox.shrink(),
  );
}
