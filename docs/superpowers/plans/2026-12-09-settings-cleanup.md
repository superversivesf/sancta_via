# Settings truthfulness & dead-code cleanup — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make every settings screen truthful (one control per setting, switches that work, no placeholders) and delete the dead settings machinery across all seven apps + shared_ui.

**Architecture:** Batch A of the consult order — per-app deletions/wirings first, shared_ui model/widget finalization last so nothing compiles half-broken. Batch B (one-way sync skeleton) is explicitly out of scope.

**Tech Stack:** Flutter/Dart, Riverpod (StateNotifier), SharedPreferences, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-09-settings-cleanup-design.md` (evidence: `docs/superpowers/reports/2026-12-09-settings-redundancy-consult.md`)

## Global Constraints

- Work on `main` directly; one commit per task.
- Every behaviour change starts with a failing test; pure deletions gate on suites + analyze + existing boot smokes.
- Per-task gate: that app's `flutter test` + `flutter analyze` (no-fatal-infos); workspace gate on the final task: `melos run test`, `melos run analyze`, format check.
- Persisted-JSON removals must leave parsers tolerant: `fromJson` without a removed key returns the default (test in the owning task).
- No visual redesign; a deleted section just disappears.

## Review Focus

- Old persisted settings JSON (e.g. confession blob containing `useGuidedMode`, bible blob with `showVerseNumbers`) must still load after the fields vanish → test: `fromJson(json_without_removed_keys)` succeeds with defaults, in Task 3 (confession) and Task 4 (bible).
- Novena scheduler must still schedule when both toggles are ON (wiring must not over-gate) → Task 5 test.
- A reset through the new shared helper persists `themeMode=system` + `colorIntensity=vibrant` + base defaults, not just state → Task 1 test.
- Prayer's two non-route callers of the settings shim (home, prayer detail) keep navigating → Task 2 uses the existing routes/boot-smoke test as its gate.
- `AccessibilitySettings` composed from `FontSizeSelector` keeps the exact store binding + 12–32pt/20 divisions → Task 1 asserts via the existing shared_ui tests, extended.

---

### Task 1: shared_ui — compose font-size control, add truthful reset

**Files:**
- Modify: `sancta_via_shared_ui/lib/src/widgets/accessibility_settings.dart` (delete inline slider/readout/preview block `:38-121`, keep `showFontSize` switch; render `FontSizeSelector(showPreview: true, fontPreviewText: …)` where the block stood; delete `:165-190` Reduce Motion + Haptic switches and `:194-231` AccessibilityQuickToggles + TextScalingInfo)
- Modify: `sancta_via_shared_ui/lib/src/providers/base_settings_provider.dart` (add `resetAllSettings(Ref)` helper after `resetToDefaults` `:89-92`)
- Delete: `sancta_via_shared_ui/lib/src/widgets/language_selector.dart` exports `LanguageDisplay` `:111`, `LanguagePickerDialog` `:151`; `notifications_settings.dart` `NotificationsToggle` `:112` + `NotificationPermissionHelper` `:141` (incl. its empty-onPressed button); `app_info_section.dart` `AppInfoCard` `:168` / `AppHeader` `:226`
- Keep: `FontSizeSelector` trio (needed for A1 decision + tests)
- Test: `sancta_via_shared_ui/test/widgets/accessibility_settings_test.dart`, new `test/providers/reset_all_settings_test.dart`

**Interfaces:**
- Produces: `Future<void> resetAllSettings(Ref ref)` in `base_settings_provider.dart` — resets base model to `BaseSettingsModel.defaults()`, `themeModeProvider` → `ThemeMode.system`, `colorIntensityProvider` → `ColorIntensity.vibrant`, persisting each. Task 4 consumes this symbol.
- Consumes: `FontSizeSelector` (`font_size_selector.dart:7`) showing preview; `baseSettingsProvider`.

- [ ] **Step 1 (RED):** test in `reset_all_settings_test.dart` — seed prefs (`sancta_via_base_settings` fontSize 24, `themeMode` dark, `colorIntensity` muted), run `resetAllSettings(container.read(ref))` — wait, use a `ProviderContainer`; assert prefs persisted: base defaults, themeMode index == system, colorIntensity == vibrant. Run: `flutter test test/providers/reset_all_settings_test.dart` → FAIL (undefined function).
- [ ] **Step 2:** implement `resetAllSettings(Ref)` per signature above.
- [ ] **Step 3 (RED→GREEN swap):** extend `accessibility_settings_test.dart`: assert the haptic/reduce-motion switches are GONE (`find.byType(Switch)` count matches remaining toggles) and the font slider still writes base (existing tests keep passing). Update any widget test that referenced the inlined block/quick toggles.
- [ ] **Step 4:** delete the dead widgets listed; `flutter analyze` clean.
- [ ] **Step 5:** `flutter test` (shared_ui) PASS; `melos run test` workspace PASS (AccessibilitySettings is mounted by 4+ apps); commit `refactor: share the settings font-size control and add resetAllSettings`.

### Task 2: prayer app — one control per setting + purge

**Files:**
- Modify: `sancta_via_prayer_companion/lib/screens/settings/prayer_settings_screen.dart` (delete `:21-28` fontSize re-sync listener; delete app-local Prayer Language dropdown `:129-168` + divider; delete Sync Settings tile `:317-331`; delete no-op Favorite/Recent tiles `:273-310`)
- Modify: `sancta_via_prayer_companion/lib/providers/prayer_app_settings_provider.dart` (delete `updateDefaultLanguage` `:104-114`, dead providers `:149-167`). KEEP `_convertLanguageToString` + `prayerDefaultLanguageProvider` — still live in `prayer_detail_screen.dart:28,451,486,534` (builder check WRONG 2)
- Modify: `sancta_via_prayer_companion/lib/providers/prayer_providers.dart` (delete `PrayerPreferencesNotifier` family + `fontSizeProvider`; repoint the alias's two EXTERNAL consumers AND its six internal reads `:158,168,203,209,251,281` to `prayerAppSettingsProvider` — builder check WRONG 3)
- Delete: `sancta_via_prayer_companion/lib/models/prayer_preferences.dart`, `lib/widgets/font_size_selector.dart`, settings shim `lib/screens/settings/settings_screen.dart`
- Modify: repoint shim importers `lib/config/routes.dart:5`, `lib/screens/home/home_screen.dart:9`, `lib/screens/prayer/prayer_detail_screen.dart:15` to `prayer_settings_screen.dart`
- Modify: `sancta_via_prayer_companion/lib/models/prayer_app_settings.dart` (delete `autoAdvanceVerses`/`autoAdvanceDelaySeconds` fields + json/copyWith lines)

**Interfaces:**
- Consumes: shared `LanguageSelector`, `FontSizeSelector` via the screen's existing composition (prayer deliberately excludes `AccessibilitySettings`; its screen keeps its own slider mounting? NO — prayer's screen does not use AccessibilitySettings; give it the shared `FontSizeSelector(showPreview: …)` where the local one stood at `:197`).
- Produces: nothing downstream.

- [ ] **Step 1 (RED):** boot/route regression is the gate — run `flutter test` first to record a green baseline, then implement.
- [ ] **Step 2:** all deletions/repoints above; where the app-local slider stood, mount `sancta_via_shared_ui` `FontSizeSelector`.
- [ ] **Step 3:** `flutter test` PASS (routes + boot smoke prove navigation), `flutter analyze` PASS.
- [ ] **Step 4:** commit `fix: prayer settings truth pass and dead-settings purge`.

### Task 3: confession app — duplicate controls + guided mode + purge

**Files:**
- Modify: `sancta_via_confession_companion/lib/screens/settings/confession_settings_screen.dart` (delete `:72-114` Default Language dropdown; `:164-191` Font Size section; both custom notification options `:45-61` — pass `customNotifications: const []` rather than omitting the argument, which would render UnifiedSettingsScreen's default inert rows; Guided Mode `:119-142`; Sync Settings `:255-269`; Favorite/Default Examination no-op tiles `:284-328`)
- Delete: `sancta_via_confession_companion/lib/widgets/font_size_slider.dart`; settings shim `lib/screens/settings/settings_screen.dart` (routes-only importer); `lib/config/constants.dart:15` (`themeKey` dead constant)
- Modify: `confession_app_settings_provider.dart` (delete `updateTextScale` `:216-221`, `textScaleFactorProvider` `:325`, `confessionDefaultLanguageProvider` `:330`, `confessionFontSizeProvider` `:340`, `favoriteExaminationIdsProvider` `:352`, `defaultExaminationIdProvider` `:357`, `examinationPreferencesProvider` `:362`, `useGuidedModeProvider` `:374`, `setUseGuidedMode`, `setTextScalingMode` `:199-201`)
- Modify: `lib/models/confession_app_settings.dart` (delete `useGuidedMode` field + json + copyWith)
- Test: extend `test/providers/confession_settings_provider_test.dart` (or create)

**Interfaces:**
- Consumes: shared `LanguageSelector`/`AccessibilitySettings` already mounted by `UnifiedSettingsScreen`.

- [ ] **Step 1 (RED):** test `fromJson` of a blob still carrying `useGuidedMode` parses and ignores it after deletion (loads with defaults) — add before removing the field? The RED is: current code has no such tolerance test; assert new behaviour (field absent → default) still passes after delete because unknown keys are ignored… so the true RED is the toggle-removal: assert the settings screen no longer renders 'Guided Mode'/'Default Language'/'Font Size' section rows. Write widget test asserting absence → FAIL (rows exist).
- [ ] **Step 2:** perform deletions; delete shim + repoint routes importer.
- [ ] **Step 3:** `flutter test` PASS (include the storage round-trip tests), `flutter analyze` PASS.
- [ ] **Step 4:** commit `fix: confession settings truth pass and dead-settings purge`.

### Task 4: bible app — notifications truth, dead toggles, truthful reset

**Files:**
- Modify: `sancta_via_bible_reading_app/lib/screens/settings/bible_settings_screen.dart` (delete both `customNotifications` entries `:37-57`; delete Show Verse Numbers `:112`, Highlight Current Verse `:125`; reset action `:150-155` → call shared `resetAllSettings` instead of `bibleAppSettingsProvider.resetToDefaults()`; delete the whole Notifications section (no plumbing exists; the screen renders it directly, so no default-substitution trap))
- Modify: `lib/models/bible_app_settings.dart` (delete `showVerseNumbers`, `highlightCurrentVerse`, `dailyReadingNotificationsEnabled` fields + json/copyWith; delete dead base getters `:114-116`)
- Modify: `lib/providers/bible_app_settings_provider.dart` (delete `bibleNotificationsEnabledProvider`/`dailyReadingNotificationsEnabledProvider`/`showVerseNumbersProvider`/`highlightCurrentVerseProvider`/`bibleDefaultLanguageProvider`/`fontSizeProvider`/dead methods `setTextScalingMode`/`setDefaultLanguage`/`exportSettings`/`importSettings`)
- Modify: `lib/providers/app_providers.dart` — delete ONLY the deprecated `AppSettings` class + `appSettingsProvider`/`AppSettingsNotifier` wrapper; KEEP the file (8 files import it for its other exports — builder check WRONG 4); repoint `bible_lookup_screen.dart:195` to `bibleAppSettingsProvider.notifier.setBibleTranslation`; settings shim file deleted; `bible_settings_screen.dart:201-209` renders verse numbers unconditionally
- Delete: `lib/models/app_settings.dart`
- Test: extend `test/boot_smoke_test.dart` or a new settings widget test; storage test for fromJson tolerance

**Interfaces:**
- Consumes: Task 1's `resetAllSettings(Ref)`.
- Produces: nothing downstream.

- [ ] **Step 1 (RED):** widget test — settings screen renders NO notifications section, no verse-number/highlight switches → FAIL.
- [ ] **Step 2 (RED):** reset test — tap Reset, confirm dialog, assert prefs `themeMode`/`colorIntensity`/`sancta_via_base_settings` all back to defaults (`resetAllSettings` consumed) → FAIL before wiring.
- [ ] **Step 3:** deletions + repoint lookup screen; storage tolerance test: bible blob JSON without the removed keys loads with defaults.
- [ ] **Step 4:** `flutter test` PASS, `flutter analyze` PASS.
- [ ] **Step 5:** commit `fix: bible settings truth pass, truthful reset, dead purge`.

### Task 5: novena app — wire notification gating, delete PIN section + inert rows + migration residue

**Files:**
- Modify: `sancta_via_novena_companion/lib/features/novenas/services/novena_notification_service.dart` — inject a settings-gate callback and gate BOTH scheduling entry points: `scheduleNovenaNotifications` (`:399-478`) and `updateNotificationsForProgress` (`:478-519`, which bypasses the schedule path); when a toggle goes OFF, cancel already-scheduled reminders via the cancellation APIs (`:767-823`); update `novena_notification_provider.dart:5-8` to construct the service with a gate reading base `notificationsEnabled` AND `novenaNotificationsEnabledProvider` (builder check WRONG 6)
- Modify: `lib/features/settings/views/novena_settings_screen.dart` (delete inert "Liturgical Calendar" row; keep master + "Novena Reminders" — now live)
- Delete: `lib/features/settings/widgets/security_settings_section.dart`, `lib/features/settings/widgets/pin_management_dialog.dart`, `lib/features/settings/services/settings_service.dart` (verify no other importers first; the 4-digit guard dies with it), `lib/features/settings/views/settings_screen.dart` shim + `lib/features/settings/providers/settings_providers.dart` shim
- Modify: `lib/features/settings/widgets/novena_settings_section.dart` (delete Multiple Novenas `:59-69` + Completion Celebrations `:44-58` rows); keep daily-reminder-time row; WIRE the configuration screen default from `novenaDailyReminderTimeProvider` only if trivial — otherwise leave (recorded call)
- Modify: `lib/features/settings/models/novena_app_settings.dart` (delete `allowMultipleNovenas` + writer, `colorSchemeStyle` branch `:67-73` AND its migration constructor call `:75`, dead getters `:130-140`, `showCompletionCelebrations` field/writer/serialization remnants `:20,29-30,86-88,99,109-120,159-162,172,184`)
- Modify: `lib/features/settings/providers/novena_app_settings_provider.dart` (delete migration `:84-119` + flag, dead providers `:262,:266`, unwired writer)
- Modify: `lib/config/constants.dart` (delete dead constants `:13-19`)
- Test: new `test/features/novenas/notification_gating_test.dart`

**Interfaces:**
- Consumes: shared `baseSettingsProvider` (master flag), `novenaNotificationsEnabledProvider`.
- Produces: nothing downstream.

- [ ] **Step 1 (RED):** gating test — (a) master OFF → `scheduleNovenaNotifications` writes no schedule rows; (b) master ON + novena toggle ON → schedule rows written (current code schedules regardless → case (a) FAILS).
- [ ] **Step 2 (RED):** widget test — settings screen has no Multiple-Novena/Completion rows → FAIL.
- [ ] **Step 3:** wire gating; perform deletions; keep `pin-setup` route + deep-link path.
- [ ] **Step 4:** `flutter test` PASS (incl. final-verification/color tests), `flutter analyze` PASS.
- [ ] **Step 5:** commit `fix: novena notification gating and settings purge`.

### Task 6: calendar inert rows + shared/bible_data_riverpod finalization + workspace gate

**Files:**
- Modify: `sancta_via_liturgical_calendar_app/lib/screens/settings/settings_screen.dart` (delete Default View tile `:123-128` + Optional Memorials `:131-138`)
- Modify: `sancta_via_bible_data_riverpod/lib/src/providers/settings_providers.dart` (delete `BibleReadingPreferences` model/notifier/provider `:10-168` and `availableFontFamiliesProvider`/`fontSizeOptionsProvider`/`lineHeightOptionsProvider`/`maxResultsOptionsProvider`; keep `selectedBibleTranslationProvider` + `searchSettingsProvider`)
- Modify: `sancta_via_shared_ui/lib/src/providers/base_settings_provider.dart` (delete dead providers `textScalingModeProvider`/`showLiturgicalColorsProvider`/`hapticFeedbackEnabledProvider`/`reduceMotionProvider`/`fontSizeProvider`)
- Modify: `sancta_via_shared_ui/lib/src/models/base_settings_model.dart` (delete `showLiturgicalColors`/`reduceMotion`/`hapticFeedbackEnabled` fields, setter, JSON keys)
- Modify: `sancta_via_bible_data_riverpod`, bible/prayer/novena/confession models: remove now-uncompilable references to deleted shared fields (novena getters `:130-140` already gone in Task 5; bible `:117` notificationsEnabled getter stays — it's base's own field… keep only if referenced)
- Delete: the four `MIGRATION_TO_UNIFIED_SETTINGS.md` files (bible, prayer, confession, novena); update `sancta_via_shared_ui/UNIFIED_SETTINGS_README.md`; update `APP_BUILD_RULES.md:251,591-607` stale `showLiturgicalColorsProvider` docs. NOTE: shared_ui has NO settings-screen shims — `src/examples/unified_settings_screen.dart` is live production code, do not delete it (relocation is batch B)
- Gate: `flutter test` (calendar, bible_data_riverpod) then workspace `melos run test`, `melos run analyze`, `dart format --output=none --set-exit-if-changed .`

**Interfaces:**
- Consumes: everything from Tasks 1–5 already merged.
- Produces: clean workspace.

- [ ] **Step 1:** delete the two calendar rows (`flutter analyze` flags nothing else).
- [ ] **Step 2:** bible_data_riverpod deletions; run its `dart test`.
- [ ] **Step 3:** shared model/provider final deletions; compile the workspace; fix remaining references surfaced by `melos run analyze` (expected: none beyond novena already handled).
- [ ] **Step 4:** docs update (README rewritten, migration doc deleted).
- [ ] **Step 5:** workspace gates PASS; commit `refactor: finish settings dead-code purge across packages`.

---

## Self-review notes

- Spec coverage: A1→T2/T3/T1, A2→T4/T5/T6(+T3 confession toggles), A3→T1/T4, A4→T5, A5→T2/T3/T4/T5/T6. No gaps.
- Interfaces: `resetAllSettings(Ref)` defined Task 1, consumed Task 4 consistently.
- Review Focus each pinned to owning task (Json tolerance T3/T4, scheduler T5, reset T1/T4, prayer nav T2, compose binding T1).
