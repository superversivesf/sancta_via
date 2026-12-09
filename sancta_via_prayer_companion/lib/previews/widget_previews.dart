import 'package:material_ui/material_ui.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prayer_companion/providers/text_scaling_provider.dart';
import 'package:prayer_companion/widgets/enhanced_prayer_text.dart';

const String _prayer =
    'Our Father, who art in heaven,\n'
    'hallowed be thy name.\n'
    'Thy kingdom come,\n'
    'thy will be done on earth as it is in heaven.';

Widget _prayerPreview(PrayerReadingMode mode) {
  return ProviderScope(
    overrides: <Override>[
      textScaleProvider.overrideWith(
        (ref) => const TextScaling(baseFontSize: 18),
      ),
    ],
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: EnhancedPrayerText(
              text: _prayer,
              readingMode: mode,
              enableVerseHighlighting: true,
            ),
          ),
        ),
      ),
    ),
  );
}

@Preview(name: 'Normal', group: 'Prayer text', size: Size(390, 844))
Widget enhancedPrayerNormalPreview() {
  return _prayerPreview(PrayerReadingMode.normal);
}

@Preview(name: 'Contemplative', group: 'Prayer text', size: Size(390, 844))
Widget enhancedPrayerContemplativePreview() {
  return _prayerPreview(PrayerReadingMode.contemplative);
}

@Preview(name: 'Immersive', group: 'Prayer text', size: Size(390, 844))
Widget enhancedPrayerImmersivePreview() {
  return _prayerPreview(PrayerReadingMode.immersive);
}
