import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/novena_app_settings_provider.dart';
import '../../../utils/logger.dart';

/// Service class to handle settings-related business logic
/// This separates business logic from UI components
class SettingsService {
  final Ref _ref;

  SettingsService(this._ref);

  /// Update daily reminder time
  Future<void> updateReminderTime(TimeOfDay time) async {
    try {
      await _ref
          .read(novenaAppSettingsProvider.notifier)
          .updateDailyReminderTime(time);
      AppLogger.debug(
        'Daily reminder time updated to ${time.hour}:${time.minute.toString().padLeft(2, '0')}',
        'SETTINGS_SERVICE',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to update reminder time',
        e,
        stackTrace,
        'SETTINGS_SERVICE',
      );
      rethrow;
    }
  }

  /// Toggle novena notifications
  Future<void> toggleNovenaNotifications(bool enabled) async {
    try {
      await _ref
          .read(novenaAppSettingsProvider.notifier)
          .updateNovenaNotificationsEnabled(enabled);
      AppLogger.debug(
        'Novena notifications ${enabled ? 'enabled' : 'disabled'}',
        'SETTINGS_SERVICE',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Failed to toggle novena notifications',
        e,
        stackTrace,
        'SETTINGS_SERVICE',
      );
      rethrow;
    }
  }

  /// Get current reminder time
  TimeOfDay get currentReminderTime {
    return _ref.read(novenaAppSettingsProvider).dailyReminderTimeOfDay;
  }
}

/// Provider for the settings service
final settingsServiceProvider = Provider<SettingsService>((ref) {
  return SettingsService(ref);
});
