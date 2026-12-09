import 'package:material_ui/material_ui.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/accessibility_settings.dart';
import '../widgets/liturgical_color_preview.dart';

@Preview(name: 'Liturgical colors', group: 'Shared UI', size: Size(390, 320))
Widget liturgicalColorPreview() {
  return const ProviderScope(
    child: MaterialApp(
      home: Scaffold(body: Center(child: LiturgicalColorPreview())),
    ),
  );
}

@Preview(
  name: 'Accessibility settings',
  group: 'Shared UI',
  size: Size(390, 844),
)
Widget accessibilitySettingsPreview() {
  return const ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: AccessibilitySettings(),
        ),
      ),
    ),
  );
}
