# Round-2 cross-check — verify or refute these specific claims

You are cross-checking the combined findings of the settings-redundancy
consult (brief: .superpowers/tmp/consult-settings-brief.md). Three reports
agree on most items. Verify each claim below against the code and reply per
item: `CONFIRM` / `REFUTE (evidence)` / `NUANCE (what's accurate)`.

1. Novena `lib/features/settings/services/settings_service.dart:39` has
   `if (pin.length != 4)` while `AppConstants.pinLength == 6` — so setting/
   changing a PIN from the settings dialog path throws for every valid PIN.
2. `sancta_via_prayer_companion/lib/screens/settings/settings_screen.dart`
   (the shim) is imported not only by routes but ALSO by
   `lib/screens/home/home_screen.dart` and `lib/screens/prayer/prayer_detail_screen.dart`
   — i.e. deleting the shim needs three import updates, not one.
3. Bible app notifications: `flutter_local_notifications` is commented out
   in the pubspec, no notification service exists in the app, so the
   notifications master toggle (and both sub-options) write a flag no
   in-app code reads.
4. Base-settings reset ("Reset Settings" in the bible app and the shared
   `resetToDefaults`) does NOT reset `themeMode` or `colorIntensity`
   (separate `theme_providers.dart` keys) — a "reset all" keeps dark theme.
5. `sancta_via_novena_companion/.../security_settings_section.dart`
   (SecuritySettingsSection) is unreachable: no settings screen renders it;
   PIN setup remains reachable via the `/pin-setup` route.
6. The shared `AccessibilitySettings` (font-size slider + preview) and the
   shared `FontSizeSelector` are two implementations of the same control in
   the SAME package; the selector family has zero app consumers.

Write your verdicts to /tmp/consult-check-<yourname>.md (one section per
item, with file:line evidence) and reply DONE.
