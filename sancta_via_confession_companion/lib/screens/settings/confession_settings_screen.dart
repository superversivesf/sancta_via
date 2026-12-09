import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../providers/confession_app_settings_provider.dart';
import '../../providers/text_scaling_provider.dart';
import '../../config/constants.dart';

/// Unified settings screen for Confession Companion using standardized components
class ConfessionSettingsScreen extends ConsumerWidget {
  const ConfessionSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        // App information for the unified screen
        final appInfo = AppInfo(
          appName: AppConstants.appName,
          version: snapshot.hasData ? snapshot.data!.version : 'Loading...',
          description:
              'A Catholic app providing guided examinations of conscience to help faithful Catholics '
              'prepare for the Sacrament of Confession with proper reflection and prayer.',
          icon: const Icon(
            Icons.self_improvement,
            size: 48,
            color: Colors.purple,
          ),
          onFeedback: () => _showComingSoon(context, 'Feedback'),
          onSupport: () => _showSupportDialog(context),
        );

        // Confession-specific settings section
        final confessionSpecificSettings = _buildConfessionSpecificSettings(
          context,
          ref,
        );

        return UnifiedSettingsScreen(
          appInfo: appInfo,
          appSpecificSettings: confessionSpecificSettings,
          customNotifications: const [],
        );
      },
    );
  }

  Widget _buildConfessionSpecificSettings(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(confessionAppSettingsProvider);
    final textScaling = ref.watch(textScaleProvider);

    return Column(
      children: [
        // ═══════════════════════════════════════
        // DATA & PRIVACY SECTION
        // ═══════════════════════════════════════
        const SettingsSectionHeader(title: 'Data & Privacy'),

        // Save Examination History
        Consumer(
          builder: (context, ref, child) {
            return SwitchListTile(
              secondary: const Icon(Icons.history),
              title: Text(
                'Save Examination History',
                style: textScaling.scaledTitleMedium(context),
              ),
              subtitle: Text(
                'Keep record of completed examinations',
                style: textScaling.scaledBodyMedium(context),
              ),
              value: settings.saveExaminationHistory,
              onChanged: (bool value) {
                ref
                    .read(confessionAppSettingsProvider.notifier)
                    .setSaveExaminationHistory(value);
              },
            );
          },
        ),

        // History Retention Period
        if (settings.saveExaminationHistory)
          Consumer(
            builder: (context, ref, child) {
              return ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(
                  'History Retention',
                  style: textScaling.scaledTitleMedium(context),
                ),
                subtitle: Text(
                  'Keep examination history for ${settings.historyRetentionDays} days',
                  style: textScaling.scaledBodyMedium(context),
                ),
                trailing: DropdownButton<int>(
                  value: settings.historyRetentionDays,
                  onChanged: (int? newValue) {
                    if (newValue != null) {
                      ref
                          .read(confessionAppSettingsProvider.notifier)
                          .setHistoryRetentionDays(newValue);
                    }
                  },
                  items: [7, 14, 30, 60, 90, 365].map((int days) {
                    return DropdownMenuItem(
                      value: days,
                      child: Text('$days days'),
                    );
                  }).toList(),
                ),
              );
            },
          ),
      ],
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
      builder: (context) => AlertDialog(
        title: const Text('Support Confession Companion'),
        content: const Text(
          'Confession Companion is part of the Sancta Via ecosystem of Catholic applications.\n\n'
          'This app provides guided examinations of conscience to help faithful Catholics '
          'prepare for the Sacrament of Confession with proper reflection and prayer.\n\n'
          'Your support helps us continue developing high-quality Catholic applications for the faithful.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
