# Settings truthfulness & dead-code cleanup — design (2026-12-09)

Source: `docs/superpowers/reports/2026-12-09-settings-redundancy-consult.md`
(three-model consult, cross-checked). Raw evidence: file:line references in
that report and `/tmp/consult-check-*.md` verdicts.

## Intent

Make every settings screen tell the truth: one control per setting,
switches that do what they say, no placeholders, and no dead settings
machinery shipped to users. This is batch A of the consult's suggested
order; the one-way-sync architecture refactor is deferred to batch B.

## Goals

1. One control per setting on every settings screen (language ×2, font
   size ×2, notification master ×2 eliminated).
2. Every rendered switch affects behaviour (novena notification gating
   wired; inert switches removed elsewhere).
3. "Reset all settings" resets theme mode and colour intensity too.
4. Dead settings code deleted across all seven apps + shared_ui.

## Non-goals

- No visual redesign; deleted sections simply disappear.
- No new settings features.
- The `PersistedSettingsNotifier` skeleton / one-way sync / text-scaling
  surface consolidation / `UnifiedSettingsScreen` relocation — batch B.

## Anti-goals

- Removing a setting users can actually use today (each deletion below was
  verified read-dead or duplicate by the consult + round 2).
- Breaking persisted state: removals leave old JSON keys unread (parsers
  tolerate missing keys; no migration needed).

## Product decisions (user, 2026-12-09)

| Decision | Choice |
|---|---|
| Novena notifications ignore their toggles | **WIRE**: scheduler gates behind master + `novenaNotificationsEnabled` |
| Novena unreachable PIN section (~400 lines, 4-vs-6-digit guard bug) | **DELETE** (dialog + section + guard; `/settings/pin-setup` deep link remains the PIN path) |
| Bible "Show Verse Numbers" toggle (ignored by reading screen) | **DELETE** toggle + field (verse numbers always render) |
| shared_ui ships the font-size control twice | **COMPOSE**: `AccessibilitySettings` uses `FontSizeSelector`; the inlined copy goes |

## Approaches considered

1. **Fix everything in one mega-batch** — rejected: mixes screen-level
   truth fixes with the architecture refactor; review surface too large.
2. **Two batches: truthfulness+dead-code now, refactor later** — selected.
   Batch A is deletions + small wirings, reviewable per app; batch B then
   refactors a smaller codebase.
3. **Refactor first (shared skeleton, then delete) —** rejected for this
   batch: the skeleton changes every notifier's persistence semantics,
   which would force re-verification of the deletions.

## Batch A work items

### A1 — one control per setting
- Prayer: delete app-local "Prayer Language" dropdown
  (`prayer_settings_screen.dart:129-168` + divider),
  `updateDefaultLanguage` (`prayer_app_settings_provider.dart:104-114`),
  and the string-conversion helpers only it used.
- Confession: delete app-local "Default Language" dropdown
  (`confession_settings_screen.dart:72-114`) and the Font Size section
  (`:164-191`) + `lib/widgets/font_size_slider.dart` +
  `updateTextScale`/`textScale` getter.
- Prayer: delete `lib/widgets/font_size_selector.dart` (app-local slider);
  keep the shared slider that `UnifiedSettingsScreen`/`AccessibilitySettings`
  already render.

### A2 — switches that tell the truth
- Bible: delete both `customNotifications` entries (the "Liturgical
  Calendar" option is the master switch re-rendered; "Daily Reading
  Reminders" has no consumer) and `dailyReadingNotificationsEnabled`
  (model + provider + key tolerated missing).
- Bible: delete "Highlight Current Verse" toggle + `highlightCurrentVerse`
  field; delete "Show Verse Numbers" toggle + field (decision above).
- Confession: delete both custom notification options; delete the unused
  "Guided Mode" toggle + field (nothing reads it).
- Calendar + confession + novena: delete the inert "Liturgical Calendar"
  notification rows; calendar: delete "Default View" coming-soon tile and
  the hardcoded "Show Optional Memorials" switch; novena: delete
  "Multiple Novenas" row + field + unwired writer, "Completion
  Celebrations" row (no consumer) — keep the daily-reminder-time row and
  WIRE it (see A3).
- Prayer/confession: delete "Sync Settings" coming-soon tiles and the
  no-op favorites/recents/default-examination tiles (favourites are
  managed in detail screens; default examination in the examination list).
- Novena: WIRE — `NovenaNotificationService.scheduleNovenaNotifications`
  consults base `notificationsEnabled` AND `novenaNotificationsEnabled`
  before scheduling; the settings toggles then gate real reminders; keep
  `dailyReminderTime` and seed the configuration screen's default from it.

### A3 — reset tells the truth
- shared_ui: the bible "Reset all settings" path must also reset
  `themeMode` and `colorIntensity`. Implement a shared
  `resetAllSettings(Ref)` in `sancta_via_shared_ui` that resets the base
  model + the two theme StateNotifiers, and call it from the bible reset
  action (single definition, reused later by other apps in batch B).

### A4 — reachable-code fix kept from the deletions
- Novena: delete `SecuritySettingsSection` + `PinManagementDialog`; while
  deleting, the 4-vs-6-digit PIN guard dies with the service path; the
  `/settings/pin-setup` deep link (correct 6-digit validation via
  `AuthService`) remains the only PIN surface. Add a settings-screen
  "App Lock (PIN)" row ONLY IF trivial — otherwise none (deep link stays;
  recorded as builder's discretion).

### A5 — bulk dead-code purge (verified zero-consumer in the consult)
- `bible_data_riverpod`: delete `BibleReadingPreferences` + notifier +
  provider + the four option-list providers; keep
  `selectedBibleTranslationProvider` and `searchSettingsProvider`.
- Bible: delete deprecated `AppSettings` model, `app_providers` shim
  (update the one call site to `bibleAppSettingsProvider`), dead notifier
  methods, dead convenience providers, `highlightCurrentVerse`/
  `showVerseNumbers` fields.
- Prayer: delete `PrayerPreferences` model, `PrayerPreferencesNotifier`
  family, `prayerPreferencesProvider` alias (repoint 2 consumers),
  dead providers, `autoAdvanceVerses`/`autoAdvanceDelaySeconds` model
  fields.
- Confession: delete the dead convenience providers,
  `useGuidedMode` field, `setTextScalingMode` dead method.
- Novena: delete `_migrateFromLegacySettings` + flag (no writer in repo
  history), `colorSchemeStyle` branch, the 7 dead constants, dead
  providers + dead model getters, the two export-only shim files.
- Apps: delete the three settings-screen shim classes (prayer shim has
  3 importers: routes, home, prayer detail) + novena shim.
- shared_ui: delete `showLiturgicalColors` field/setter/provider/JSON key,
  `reduceMotion`/`hapticFeedbackEnabled` fields + switches +
  quick-toggles widget, dead providers, dead widget family
  (`FontSizeSelector` composed instead — A1 decision — so
  `CompactFontSizeSelector`/`FontSizeSlider` variants deleted,
  `LanguageDisplay`, `LanguagePickerDialog`, `NotificationsToggle`,
  `NotificationPermissionHelper`, `AppInfoCard`/`AppHeader`,
  `TextScalingInfo`), and the settings screen shim files.
- Docs: update `UNIFIED_SETTINGS_README.md`, delete
  `MIGRATION_TO_UNIFIED_SETTINGS.md`.

## Constraints

- Work on `main` directly.
- Every behaviour change has a failing test first (TDD); pure deletions
  verify via the suites + analyze + existing boot smoke tests.
- Gates per app after each task: `flutter test`, `flutter analyze`.
- Full gates before merge: `melos run test`, `melos run analyze`,
  format gate.

## What's left to the builder

- Exact deletion order within tasks to keep compilation green.
- Whether the "App Lock (PIN)" row lands (A4 discretion).
- Test placement per house patterns (mirrors lib/, boot smoke unchanged).
