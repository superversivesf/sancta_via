# Settings-screens redundancy consult — merged report (2026-12-09)

Three-agent consult (claude/minimax-m3.1-flash — cross-app inventory,
pi/glm-5.3-flash — provider layer, qwen/deepseek-v4.1-flash — persistence
layer), round-1 findings cross-checked in round 2. Raw reports:
`/tmp/consult-settings-{claude,pi,qwen}.md`, verdicts:
`/tmp/consult-check-{claude,pi,qwen}.md`.

Both raw agents' findings and all three cross-checks agree on every
verified claim. Conflicts were graded by effect: a reasonable user gets a
screen with two contradictory controls for one setting, inert switches, and
a misleading "Reset all".

## Tier 1 — user-visible redundancy (fix first)

| # | Finding | Evidence | Action |
|---|---|---|---|
| 1 | **Two language controls on one screen** — prayer (`prayer_settings_screen.dart:80` shared LanguageSelector + `:134` app dropdown) and confession (`confession_settings_screen.dart:72-114` dropdown + UnifiedSettingsScreen's selector). Both write `baseSettings.defaultLanguage`. | claude 1/2, pi 2 | DELETE app-local dropdowns (prayer `updateDefaultLanguage` stringly-typed round trip dies with it) |
| 2 | **Two font-size sliders on one screen** — confession `:188` app-local 0.8–1.5× slider vs shared 12–32pt slider from `AccessibilitySettings`, different ranges, same store | claude 3, pi 1 | DELETE `confession/lib/widgets/font_size_slider.dart` + `updateTextScale`; prayer's local copy `lib/widgets/font_size_selector.dart` too |
| 3 | **Notification sub-toggles ARE the master switch** — bible "Liturgical Calendar" option toggles the same `notificationsEnabled` boolean (and sub-options only render while master is on); same pattern in confession. Bible app has NO notification plumbing at all (dependency commented out, no manifest permissions, no service) | claude 5/6, pi 3, round-2 all | DELETE the custom-option entries in bible/confession; keep master toggles only where a service reads the flag |
| 4 | **"Reset all settings" does not reset theme mode or colour intensity** — they live in separate `themeMode`/`colorIntensity` keys, absent from `BaseSettingsModel` | qwen F10, round-2 CONFIRM all | Fold into the base reset (or reword); also affects export/import |
| 5 | **Inert controls that look real** — calendar's always-on "Show Optional Memorials" + "Default View coming-soon" (`:124-138`), novena's disabled "Multiple Novenas" + unwired `novenaNotificationsEnabled` + inert `dailyReminderTime`, prayer/confession "Coming Soon" Sync-Settings tiles, no-op favorite/recents tiles, inert "Liturgical Calendar" rows in 3 apps | claude 5-8/16-18, qwen F9/F12, pi 14/20 | DELETE placeholders; WIRE or DELETE `novenaNotificationsEnabled` + `dailyReminderTime` |

## Tier 2 — dead code at scale (bulk deletes)

- **Unreachable PIN management** — `SecuritySettingsSection` renders on no
  screen; `PinManagementDialog` (~400 lines) is referenced only from it; the
  registered `/settings/pin-setup` route has zero in-app navigators
  (`AppNavigation` has no callers). The 4-vs-6-digit guard bug
  (`settings_service.dart:39` vs `pinLength == 6`) dies with it — fix it or
  delete the whole path. All three: CONFIRM.
- **Deprecated models/adapters** — bible `AppSettings` + `app_providers`
  shim (one consumer), prayer `PrayerPreferences` (zero consumers),
  `bible_data_riverpod`'s entire `BibleReadingPreferences` store
  (fields duplicated from `BibleAppSettings`, zero consumers, no storage).
  pi 9/10/4, qwen F7/F8, claude 24/25.
- **Dead providers/getters/key constants** — shared
  `textScalingMode`/`showLiturgicalColors`/`hapticFeedbackEnabled`/`reduceMotion`
  providers; ~20 app convenience providers with zero consumers; 7 novena +
  1 confession constant pointing at keys nothing writes (two with the wrong
  word order); `examinations_version` write-only. pi 7/9-11/14-16/17,
  qwen F5, claude 12/14.
- **Shim files** — `settings_screen.dart` shims in prayer (3 importers:
  routes, home, prayer_detail), bible, confession; novena's two
  export-only files. claude 22/23, round-2 CONFIRM.
- **Unused shared widgets** — `FontSizeSelector` family
  (test-only), `LanguageDisplay`, `LanguagePickerDialog`,
  `NotificationsToggle`, `NotificationPermissionHelper` (has an empty
  `onPressed` button), `AppInfoCard`/`AppHeader`, `AccessibilityQuickToggles`,
  `TextScalingInfo`. claude 20, round-2 CONFIRM.

## Tier 3 — architecture merge (the single refactor that makes the rest shrink)

- **Base settings stored twice per app, four apps push their stale blob
  over the shared store on launch** — race-dependent winner on the same
  seven values; the data-loss path. Devotionals already implements the
  correct one-way pattern ("base authoritative, app blob fallback-only")
  and saint has no base copy at all. pi 5, qwen F1, claude 13 — unanimous.
- **Five copies of the persisted-settings notifier skeleton** — adopt one
  shared `PersistedSettingsNotifier` in shared_ui (devotionals' shape:
  storage key, migration flag, serialized writes, race-safe load, one-way
  sync); each app keeps only its fields. Also kills finding 15 (duplicated
  model getters) and 17 (three `effectiveTextScale` providers — point at
  the shared `effectiveTextScaleProvider`).
- **Text-scaling surface consolidation** — `TextScaling.scaled*` methods
  return theme styles unchanged (app-level builder owns scaling), the three
  per-app `text_scaling_provider.dart` shims are identical, and the 200+
  `scaled*` call sites are style lookups dressed up as scaling. claude 27,
  pi 17.
- **`UnifiedSettingsScreen` lives in `src/examples/`** next to three dead
  example classes; calendar and saint hand-roll its exact composition.
  Move it to `src/widgets`, delete the museum pieces. claude 19/21.
- **Three font-size widget implementations in one package** —
  `AccessibilitySettings`' inline slider vs `FontSizeSelector` family: keep
  one (the live `AccessibilitySettings`, or compose the selector). claude 10/6.

## Suggested batch order

1. Tier 1.1–1.3 (duplicate language/font controls, duplicate notification
   toggles) — small, screen-level, visual checks.
2. Tier 2 bulk dead-code deletes per app + shared package (run per-app
   suites).
3. Tier 1.4 reset fix + Tier 1.5 inert-control purge.
4. Tier 3 architecture merge as one focused change with migration of call
   sites.

Deferred/INVESTIGATE: `searchSettingsProvider` not persisted (intentional?),
devotionals `luminousSetEnabled` (doc claims store-compat), `showVerseNumbers`
(wire into reading screen or delete).
