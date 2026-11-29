import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

export 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart'
    show TextScaling;

import 'confession_app_settings_provider.dart';

/// Provider that creates scaled text styles based on user's font size preference.
final textScaleProvider = Provider<TextScaling>((ref) {
  final settings = ref.watch(confessionAppSettingsProvider);
  return TextScaling(baseFontSize: settings.fontSize);
});
