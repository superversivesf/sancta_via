# Batch: consult leftovers — release integrity (2026-12-08)

## Intent

Close the consult-report items that are still live after the first review
batch: a Prayer settings screen that ships destructive placeholder
controls, and un-pinned migration contracts whose fixes exist in code but
have no regression proof.

## Goals

- Replace the fake notifications toggles in Prayer settings with the shared
  REAL master toggle.
- Pin the Prayer partial-catalog re-migration contract with a test.
- Verify (test where cheap) that Confession reads/writes its settings
  through a single store, so the P0-6 "two competing stores" finding is
  either confirmed fixed or fixed.

## Non-goals

- Novena PIN fail-open (verified fixed: router redirect is fail-closed
  `PinStatus.error → '/error'`; `hasPinCode` rethrows).
- Confession "crashable session start" (start failures already rethrow; the
  player-facing surface was reworked in the first batch).
- The Devotionals legacy-snapshot minors (deferred to a later batch).
- Replacing the AppInfo Feedback `Coming Soon` affordance (non-destructive;
  needs a decision about where feedback should go first).

## Verified facts

- `prayer_settings_screen.dart` renders `CatholicNotificationOptions`
  placeholders with `enabled: false` and TODOs; tapping shows
  `'$feature - Coming Soon'`. `NotificationsSettings` without
  `customOptions` renders its own master toggle backed by
  `baseSettingsProvider` (real, persisted).
- `DatabaseMigrationService.migrate()` skips only when
  `isDatabasePopulated()` (count >= 84). A partial catalog (< 84) retries
  the migration. The "accepted permanently" bug is fixed; the contract has
  no test.
- Confession `SecureStorageService` is used only by the examination
  repository (sessions). App settings live in SharedPreferences with a
  v2 legacy migration.

## Tasks

1. Prayer settings: remove the placeholder customOptions; keep the real
   master notifications toggle. Test RED→GREEN: no `Coming Soon` on the
   settings screen; toggling persists `notificationsEnabled`.
2. Prayer migration: regression test — a database holding fewer than 84
   prayers is re-migrated successfully to the full catalog on the next
   `migrate()` call.
3. Confession verification: assert settings round-trip through
   SharedPreferences and that no examination-preferences keys remain
   written post-migration. Ledger the verdict.

## Verification

- Per-app `flutter test`; then `melos run test`, `melos run analyze`,
  `dart format` gates. One commit per task.
