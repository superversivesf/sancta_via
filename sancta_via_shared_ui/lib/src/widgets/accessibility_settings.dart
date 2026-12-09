import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/base_settings_provider.dart';
import '../models/base_settings_model.dart';
import 'settings_section_header.dart';
import 'font_size_selector.dart';

/// A standardized accessibility settings section for all Sancta Via apps
class AccessibilitySettings extends ConsumerWidget {
  final bool showHeader;
  final bool showFontSize;
  final bool showTextScaling;
  final String? fontPreviewText;

  const AccessibilitySettings({
    super.key,
    this.showHeader = true,
    this.showFontSize = true,
    this.showTextScaling = true,
    this.fontPreviewText,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(baseSettingsProvider);
    final effectiveScale = ref.watch(effectiveTextScaleProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        if (showHeader) const SettingsSectionHeader(title: 'Accessibility'),

        // Font size setting — the single shared implementation
        if (showFontSize)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: FontSizeSelector(
              title: 'Font Size',
              showPreview: true,
              showDropdown: false,
              leading: const Icon(Icons.text_fields),
              previewText: fontPreviewText,
            ),
          ),

        // Text scaling preset
        if (showTextScaling)
          ListTile(
            leading: const Icon(Icons.accessibility),
            title: const Text('Text Scaling'),
            subtitle: Text(
              'System accessibility scaling: ${settings.textScalingMode.displayName}',
            ),
            trailing: DropdownButton<TextScalingMode>(
              value: settings.textScalingMode,
              onChanged: (TextScalingMode? newValue) {
                if (newValue != null) {
                  ref
                      .read(baseSettingsProvider.notifier)
                      .setTextScalingMode(newValue);
                }
              },
              items: TextScalingMode.values.map((mode) {
                return DropdownMenuItem(
                  value: mode,
                  child: Text(mode.displayName),
                );
              }).toList(),
            ),
          ),

        // Effective scale display
        if (showTextScaling && showFontSize)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Effective text scale: ${effectiveScale.toStringAsFixed(2)}x',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).textTheme.bodySmall?.color?.withValues(alpha: 0.6),
              ),
            ),
          ),

        // Reduce motion and haptic feedback switches were deleted (consult
        // 2026-12-09): nothing in any app read those fields — they were
        // settings that lie. The base model fields go with them (Task 6).
      ],
    );
  }
}
