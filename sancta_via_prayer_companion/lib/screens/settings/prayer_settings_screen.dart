import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../providers/prayer_app_settings_provider.dart';
import '../../providers/text_scaling_provider.dart';
import '../../widgets/enhanced_prayer_text.dart';

/// Custom settings screen for Prayer Companion that excludes the problematic AccessibilitySettings
/// while keeping all other unified components that work properly
class PrayerSettingsScreen extends ConsumerWidget {
  const PrayerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textScaling = ref.watch(textScaleProvider);

    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        // App information for the about section
        final appInfo = AppInfo(
          appName: 'Prayer Companion',
          version: snapshot.hasData ? snapshot.data!.version : 'Loading...',
          description:
              'Traditional and contemporary Catholic prayers with liturgical calendar integration for daily spiritual reading.',
          icon: const Icon(Icons.church, size: 48, color: Colors.indigo),
          onFeedback: () => _showComingSoon(context, 'Feedback'),
          onSupport: () => _showSupportDialog(context),
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Settings',
              style: textScaling.scaledTitleLarge(context),
            ),
          ),
          body: SafeArea(
            top: false, // Let AppBar handle top
            child: ListView(
              children: [
                // ═══════════════════════════════════════
                // APPEARANCE SECTION (with consistent text scaling)
                // ═══════════════════════════════════════
                _buildScaledSectionHeader(context, ref, 'Appearance'),

                // Theme mode selection
                const ThemeModeSelector(),

                // Color intensity selection
                const ColorIntensitySelector(),

                // Liturgical color preview
                const LiturgicalColorPreview(),

                const Divider(),

                // ═══════════════════════════════════════
                // LANGUAGE & LOCALIZATION (with consistent text scaling)
                // ═══════════════════════════════════════
                _buildScaledSectionHeader(
                  context,
                  ref,
                  'Language & Localization',
                ),

                const LanguageSelector(
                  subtitle: 'Choose language for prayers and interface',
                ),

                const Divider(),

                // ═══════════════════════════════════════
                // PRAYER SETTINGS SECTION (app-specific)
                // ═══════════════════════════════════════
                _buildPrayerSpecificSettings(context, ref),

                const Divider(),

                // ═══════════════════════════════════════
                // NOTIFICATIONS SECTION (with consistent text scaling)
                // ═══════════════════════════════════════
                // Placeholder notification toggles removed (consult P1-4):
                // the shared master toggle above is the real, persisted
                // control.
                const NotificationsSettings(
                  subtitle: 'Prayer reminders and liturgical notifications',
                ),

                const Divider(),

                // ═══════════════════════════════════════
                // ABOUT SECTION (with consistent text scaling)
                // ═══════════════════════════════════════
                AppInfoSection(appInfo: appInfo),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPrayerSpecificSettings(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(prayerAppSettingsProvider);
    final textScaling = ref.watch(textScaleProvider);

    return Column(
      children: [
        // ═══════════════════════════════════════
        // PRAYER SETTINGS SECTION
        // ═══════════════════════════════════════
        const SettingsSectionHeader(title: 'Prayer Settings'),

        const Divider(),

        const Divider(),

        // ═══════════════════════════════════════
        // FONT SIZE SECTION (shared control)
        // ═══════════════════════════════════════
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: FontSizeSelector(
            title: 'Font Size',
            showPreview: true,
            previewText: 'Sample Prayer Text:',
          ),
        ),

        // ═══════════════════════════════════════
        // READING EXPERIENCE SECTION
        // ═══════════════════════════════════════
        const SettingsSectionHeader(title: 'Reading Experience'),

        // Reading Mode Selection
        Consumer(
          builder: (context, ref, child) {
            return ListTile(
              leading: const Icon(Icons.auto_stories),
              title: Text(
                'Reading Mode',
                style: textScaling.scaledTitleMedium(context),
              ),
              subtitle: Text(
                _getReadingModeDescription(settings.readingMode),
                style: textScaling.scaledBodyMedium(context),
              ),
              trailing: DropdownButton<PrayerReadingMode>(
                value: settings.readingMode,
                onChanged: (PrayerReadingMode? newValue) {
                  if (newValue != null) {
                    ref
                        .read(prayerAppSettingsProvider.notifier)
                        .updateReadingMode(newValue);
                  }
                },
                items: PrayerReadingMode.values.map((PrayerReadingMode mode) {
                  return DropdownMenuItem(
                    value: mode,
                    child: Text(_getReadingModeLabel(mode)),
                  );
                }).toList(),
              ),
            );
          },
        ),

        // Verse Highlighting
        Consumer(
          builder: (context, ref, child) {
            return SwitchListTile(
              secondary: const Icon(Icons.touch_app),
              title: Text(
                'Verse Highlighting',
                style: textScaling.scaledTitleMedium(context),
              ),
              subtitle: Text(
                'Tap verses to follow along while praying',
                style: textScaling.scaledBodyMedium(context),
              ),
              value: settings.verseHighlighting,
              onChanged: (bool value) {
                ref
                    .read(prayerAppSettingsProvider.notifier)
                    .updateVerseHighlighting(value);
              },
            );
          },
        ),

        const Divider(),

        // ═══════════════════════════════════════
        // PREVIEW SECTION
        // ═══════════════════════════════════════
        const SettingsSectionHeader(title: 'Preview'),

        _buildPrayerTextPreview(context, ref),

        const Divider(),
      ],
    );
  }

  Widget _buildPrayerTextPreview(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(prayerAppSettingsProvider);

    return Container(
      margin: const EdgeInsets.all(16.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Prayer Text Preview',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          // Sample prayer text with current formatting
          EnhancedPrayerText(
            text:
                'Our Father, who art in heaven,\nhallowed be thy name.\nThy kingdom come,\nthy will be done,\non earth as it is in heaven.',
            language: settings.defaultLanguage.displayName,
            readingMode: settings.readingMode,
            enableVerseHighlighting: settings.verseHighlighting,
          ),

          const SizedBox(height: 12),

          // Settings summary
          Text(
            'Font: ${settings.fontSize.round()}pt • '
            'Scale: ${settings.effectiveTextScaleFactor.toStringAsFixed(2)}x • '
            'Mode: ${_getReadingModeLabel(settings.readingMode)} • '
            'Language: ${settings.defaultLanguage.displayName}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).textTheme.bodySmall?.color?.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  String _getReadingModeLabel(PrayerReadingMode mode) {
    switch (mode) {
      case PrayerReadingMode.normal:
        return 'Normal';
      case PrayerReadingMode.contemplative:
        return 'Contemplative';
      case PrayerReadingMode.immersive:
        return 'Immersive';
    }
  }

  String _getReadingModeDescription(PrayerReadingMode mode) {
    switch (mode) {
      case PrayerReadingMode.normal:
        return 'Standard reading layout with enhanced typography';
      case PrayerReadingMode.contemplative:
        return 'Centered text with generous spacing for meditation';
      case PrayerReadingMode.immersive:
        return 'Minimal UI for distraction-free prayer focus';
    }
  }

  /// Helper method to build section headers with consistent text scaling
  Widget _buildScaledSectionHeader(
    BuildContext context,
    WidgetRef ref,
    String title,
  ) {
    final textScaling = ref.watch(textScaleProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: textScaling
            .scaledTitleMedium(context)
            .copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature - Coming Soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSupportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Consumer(
        builder: (context, ref, child) {
          final textScaling = ref.watch(textScaleProvider);
          return AlertDialog(
            title: Text(
              'Support Prayer Companion',
              style: textScaling.scaledTitleLarge(context),
            ),
            content: Text(
              'Prayer Companion is part of the Sancta Via ecosystem of Catholic applications.\n\n'
              'This app provides access to traditional and contemporary Catholic prayers, '
              'with liturgical calendar integration for seasonal prayer recommendations.\n\n'
              'Your support helps us continue developing high-quality Catholic applications for the faithful.',
              style: textScaling.scaledBodyMedium(context),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Close',
                  style: textScaling.scaledBodyMedium(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
