// MIGRATION NOTICE: This file now uses the new unified settings system
// All functionality has been preserved for backward compatibility

import 'package:flutter_riverpod/flutter_riverpod.dart';

// Import the new unified settings system
import 'bible_app_settings_provider.dart';

// NEW UNIFIED SYSTEM: Re-export new providers for direct use
// New code should use these for full functionality
export 'bible_app_settings_provider.dart';

/// Migration helper to access the new notifier from old code patterns
extension AppSettingsNotifierExtension on WidgetRef {
  /// Get the new unified Bible app settings notifier
  /// Use this instead of appSettingsProvider.notifier for new functionality
  BibleAppSettingsNotifier get bibleAppSettingsNotifier {
    return read(bibleAppSettingsProvider.notifier);
  }
}
