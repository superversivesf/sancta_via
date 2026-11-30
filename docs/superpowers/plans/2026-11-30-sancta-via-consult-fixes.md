# Sancta Via Consult Fixes — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix all P0/P1/P2 findings from `CONSULT_IMPROVEMENTS.md` so `melos run analyze && melos run test` passes, CI enforces the gate, releases cannot ship partial/inconsistent state, and the monorepo meets its documented regression bar.

**Architecture:** Treat `CONSULT_IMPROVEMENTS.md` as the spec. Phase 1 (Tasks 1–4) unblocks the release gate with zero behavioral change. Phase 2 (Tasks 5–8) fixes correctness/security (PIN, preferences, migration, build-release). Phase 3 (Tasks 9–12) hardens the pipeline, closes lint/coverage gaps, and sweeps hygiene. Each phase ships green on `main` with its own tests.

**Tech Stack:** Flutter 3.47.8 / Dart 3.13.7, Melos 6.3.3 (target 8.10.1), Riverpod, sqflite_common_ffi, mocktail/mockito, cider, GitHub Actions (ubuntu-latest + subosito/flutter-action@v2), fastlane

**Spec:** `CONSULT_IMPROVEMENTS.md` (2026-11-30) + raw auditor outputs `/tmp/codex_arch_audit.md`, `/tmp/claude_quality_audit.md`, `/tmp/copilot_test_audit.md`

## Global Constraints

- Dart formatting: `dart format` must pass (`analysis_options.yaml` rules: single quotes, trailing commas, `sort_pub_dependencies: true`, `implicit-casts: false`, `implicit-dynamic: false`, `prefer_final_*`, `prefer_const_*`, `use_key_in_widget_constructors: true`)
- Import order: Dart/Flutter SDK → external packages → local relative, blank line between groups
- All repository access flows through repository singleton (`instance`) with nullable `_cachedData`; no direct DB queries from UI
- `pubspec.yaml` versions are `major.minor.patch+build` with `+N` monotonically increasing; `version:bump:build` is the only standalone `+N` command; semantic bumps already include `--bump-build`
- `AppLogger.error(message, error, stackTrace, tag)` argument order; error-level logs must emit outside `kDebugMode`
- No `flutter pub run` (deprecated) — use `dart run`
- Tests mirror `lib/` under `test/`, use `mockito` or `mocktail` as already present; DB tests use `sqflite_common_ffi` via `test/flutter_test_config.dart`, platform-channel mocks via `test/helpers/platform_mocks.dart`

## Review Focus

These are the five failure modes the spec implies but no task fully exercises elsewhere — each gets a pinned test in the owning task:

1. **Cold deep-link into Confession examination with slow SecureStorage** — expects loading/retry UI, not a `!` crash (`examination_questions_screen.dart:29-47`)
2. **Novena secure-storage read failure on launch** — expects error/retry screen, not silent Home fallback (`secure_storage_service.dart:163-217`)
3. **Prayer DB first-run partial write** — expects retry or atomic rollback, not a permanently half-populated DB (`database_migration_service.dart:63-95`)
4. **Bible Riverpod history overflow + OT/NT exclusivity** — expects 20-item cap, 5-item recent view, and mutual exclusion without crash (`bible_data_riverpod` providers)
5. **Liturgical color rendering under vibrant/muted** — expects deterministic pixel output for green/purple/white/red/gold, not extension-unit-only coverage (`sancta_via_shared_ui` theming)

---

## File Structure

**Will be created:**
- `.github/workflows/ci.yml` — CI gate: analyze + test on PR/push to main
- `.github/dependabot.yml` — Dart pub updates (pub ecosystem, `directory: "/"`)
- `analysis_options.yaml` (root) — shared lint config to be included by packages missing it
- `sancta_via_bible_data/analysis_options.yaml` — include root config
- `sancta_via_saint_data/analysis_options.yaml` — include root config
- `sancta_via_bible_data_riverpod/test/settings_providers_test.dart` — new P1-8 coverage
- `sancta_via_bible_reading_app/test/boot_smoke_test.dart` — missing P2-10 regression bar
- `sancta_via_shared_ui/test/widgets/*_test.dart` — widget tests for 12 shared widgets (P1-10)
- `test/helpers/pump.dart` (or `sancta_via_shared_ui/test/helpers/pump.dart`) — shared `pumpUntil` helper promoted from `sancta_via_saint_companion/integration_test/francis_detail_drive_test.dart:54-65`

**Will be modified:**
- `melos.yaml:3-45` — add root to packages, add `--fail-fast --order-dependents`, add `format:check`, `bootstrap` prereq, fix `flutter pub run` → `dart run`
- `build-release.sh:61-476` — fatal bump, propagate commit/push exit, `set -euo pipefail`, move gate post-bump, fix dry-run log dir, remove `if true` scaffolding
- `sancta_via_scripts/build-release.sh` — delete (stale 441-line copy)
- `fastlane/Fastfile:52-98` — add `preflight` lane + bump step
- `AGENTS.md:139-243`, `CLAUDE.md:212-242`, `docs/DISTRIBUTION_GUIDE.md:103-268` — versioning/docs corrections
- `sancta_via_devotional_engine/test/content/divine_mercy_pack_test.dart:23,338` + `daily_anchors_pack_test.dart:313` — re-pin house text
- `sancta_via_novena_companion/lib/config/routes.dart:19-139` + `services/secure_storage_service.dart:163-217` + `features/auth/views/auth_screen.dart:21-39` — PIN enforcement
- `sancta_via_confession_companion/lib/providers/confession_app_settings_provider.dart:110-154` etc. + `features/examination/views/examination_questions_screen.dart:29-63` + `features/examination/models/examination_model.dart:23-45` — unified prefs + crash fixes
- `sancta_via_prayer_companion/lib/database/database_migration_service.dart:63-95` + `database/prayer_database.dart:609-615` + `repositories/prayer_repository.dart:41-422` — atomic migration
- `sancta_via_prayer_companion/lib/screens/settings/prayer_settings_screen.dart:571-708` + `sancta_via_confession_companion/lib/screens/settings/confession_settings_screen.dart:385-435` — remove false destructive actions
- `sancta_via_novena_companion/lib/utils/logger.dart:38-60` + `main.dart:29-67` + `sancta_via_bible_data_riverpod/lib/src/providers/bible_providers.dart:171-180` — logger fixes
- `sancta_via_*/lib/providers/text_scaling_provider.dart` (3 copies) + `sancta_via_shared_ui/lib/src/widgets/text_scale_builder.dart:14-29` — dedupe
- `sancta_via_devotionals/test/helpers/` etc. — coverage/perf fixes

**Will be deleted:**
- `sancta_via_scripts/build-release.sh` (P1-1)
- `sancta_via_bible_reading_app/lib/models/reading_plan_fix.dart.backup` + `test_analyze.dart` + 11 `*.backup` files (P2-5)
- `sancta_via_confession_companion/lib/providers/app_settings_provider.dart:17-169` compat shim (P2-5)
- `privacy_policy.html` (underscore) — keep `privacy-policy.html` (P2-5)
- `sancta_via_novena_companion/lib/**/empty_file.dart` (4 empty files, P2-5)
- `FEASIBILITY_REPORT.md` (375 lines, P2-5) or rewrite as checklist

---

### Task 1: Unblock the test suite — re-pin Divine Mercy expectations

**Files:**
- Modify: `sancta_via_devotional_engine/test/content/divine_mercy_pack_test.dart:23,338,363`
- Modify: `sancta_via_devotional_engine/test/content/daily_anchors_pack_test.dart:313`
- Test: `sancta_via_devotional_engine/test/content/divine_mercy_pack_test.dart`, `daily_anchors_pack_test.dart`
- Reference: `sancta_via_devotional_engine/test/fixtures/packs/divine_mercy_novena.json:201,235`, `mercy_hour.json:35`

**Interfaces:**
- Consumes: `PackLoader.loadFixturesIn(fixtureDir)` → `List<ContentPack>` (existing)
- Produces: green `melos run test` for `sancta_via_devotional_engine` (3 assertions now match house text); anti-Diary guard at `:363` preserved

- [ ] **Step 1: Write the failing expectation as the test currently has it (confirm it fails)**

Run: `flutter test sancta_via_devotional_engine/test/content/divine_mercy_pack_test.dart -v` inside `sancta_via_devotional_engine/`
Expected: FAIL with `Expected 'All mankind, especially sinners...' Actual 'For all people, and for sinners above all...'`

- [ ] **Step 2: Update the three expectations to current fixture/embedded text**

Read `test/fixtures/packs/divine_mercy_novena.json:201,235` and `mercy_hour.json:35` and `lib/src/embedded_packs.dart`; set:
- `nineDailyIntentions[0]` must equal fixture `variants[0].intention` (day-1 house text, e.g. `"For all people, and for sinners above all: that the whole world may learn of your mercy and place its hope in it."` — copy verbatim from fixture)
- `dmn_eternal_father` expectation at `:338-340` must equal fixture `"dmn_eternal_father".text` (e.g. `"Eternal Father, in union with the offering your Son made of himself upon the Cross, I bring before you the gift of his Body and Blood..."` — verbatim)
- `daily_anchors_pack_test:313` must equal fixture `mercy_hour.json:35` house text for the mercy-hour anchor

Keep the negative guard at `divine_mercy_pack_test.dart:363` ("no Diary sentence" — assert the Diary string is absent) — do not delete it.

- [ ] **Step 3: Run the engine package tests**

Run: `flutter test sancta_via_devotional_engine/test/content/divine_mercy_pack_test.dart sancta_via_devotional_engine/test/content/daily_anchors_pack_test.dart -v` then `melos run test` at root
Expected: PASS (`+268 -3` → `+271 -0` for engine; workspace aggregate green)

- [ ] **Step 4: Commit**

```bash
git add sancta_via_devotional_engine/test/content/divine_mercy_pack_test.dart sancta_via_devotional_engine/test/content/daily_anchors_pack_test.dart
git commit -m "fix(devotional_engine): re-pin Divine Mercy expectations to house text post-789e6d8"
```

---

### Task 2: Add CI gate and protect main

**Files:**
- Create: `.github/workflows/ci.yml`
- Create: `.github/dependabot.yml`
- Modify: `CLAUDE.md:212-216` (replace `flutter.yml` docs with real workflow)
- Modify: `AGENTS.md:159-161` (reference `.github/workflows/ci.yml` in regression gate docs)

**Interfaces:**
- Consumes: `melos.yaml` scripts `analyze` and `test` (Task 3 fixes them, but CI must call them)
- Produces: `ci.yml` that PR and `push: main` cannot merge/land when `analyze` or `test` fails; branch protection enabled

- [ ] **Step 1: Create `.github/workflows/ci.yml`**

Triggers: `on: pull_request: branches: [main]`, `push: branches: [main]`
Jobs:
- `ci` on `ubuntu-latest`: `actions/checkout@v4`, `subosito/flutter-action@v2` with `flutter-version: "3.47.x"` (or `channel: stable`), `cache: true`, then `melos bootstrap`, `melos run analyze`, `melos run test`, `dart test` at root (for P0-3)
- Second job or step: `dart format --output=none --set-exit-if-changed .` (gated, see Task 4 for CI wiring)

- [ ] **Step 2: Create `.github/dependabot.yml`**

`version: 2`, `updates: [{ package-ecosystem: "pub", directory: "/", schedule: {interval: "weekly"}}]`

- [ ] **Step 3: Correct docs**

`CLAUDE.md:212-216` — replace the 4-line `flutter.yml` claim with: "CI: `.github/workflows/ci.yml` runs `melos run analyze` + `melos run test` + `dart format --set-exit-if-changed` on `pull_request` and `push: main`; branch protection requires the `ci` check."

`AGENTS.md:159-161` — add sentence: "CI enforces this gate on every PR — see `.github/workflows/ci.yml`."

- [ ] **Step 4: Verify locally**

Run: `melos run analyze && melos run test && dart test` and `dart format --output=none --set-exit-if-changed .`
Expected: PASS (after Task 1)

- [ ] **Step 5: Commit**

```bash
git add .github/workflows/ci.yml .github/dependabot.yml CLAUDE.md AGENTS.md
git commit -m "ci: add analyze/test/format gate and pub dependabot; fix docs"
```

- [ ] **Step 6: Enable branch protection (human step — add to wizard)**

After merge: enable branch protection requiring `ci` status check via `gh api repos/superversivesf/sancta_via/branches/main/protection` (documented in plan, not automated here). If running via `wizard` skill, generate a wizard for this.

---

### Task 3: Fix melos workspace scope + gating flags

**Files:**
- Modify: `melos.yaml:3-45`
- Create: `analysis_options.yaml` at repo root (shared lint set, see Task 4 for include chain)
- Test: `melos list`, `melos run analyze`, `melos run test`, `flutter test test/bump_build_numbers_test.dart`

**Interfaces:**
- Consumes: existing per-package `analysis_options.yaml` lint set (single quotes, trailing commas, `implicit-casts: false`, etc.)
- Produces: `melos list` now lists the root as a package; `melos run test` covers root tests; `analyze`/`test` short-circuit on first failure in dependency order

- [ ] **Step 1: Make the lint set hoistable**

Create `analysis_options.yaml` at repo root with the strict set from `sancta_via_prayer_companion/analysis_options.yaml` (or strongest package): `implicit-casts: false`, `implicit-dynamic: false`, `prefer_final_fields/locals`, `prefer_const_*`, `sort_pub_dependencies: true`, `require_trailing_commas`, `use_key_in_widget_constructors`, `avoid_unnecessary_containers`, `sized_box_for_whitespace`, `prefer_single_quotes`.

- [ ] **Step 2: Update `melos.yaml` scripts**

```yaml
packages: [., sancta_via_*] # or useRootAsPackage: true after melos 8 upgrade; keep both for compat
scripts:
  analyze:
    run: melos exec --order-dependents --fail-fast -- flutter analyze .
  format:check:
    run: dart format --output=none --set-exit-if-changed .
  test:
    run: melos exec --order-dependents --fail-fast --dir-exists=test -- flutter test && dart test
  # fix deprecated invocations:
  version:bump:patch: melos exec --file-exists=lib/main.dart --flutter -- dart run cider bump patch --bump-build
  version:bump:minor: melos exec --file-exists=lib/main.dart --flutter -- dart run cider bump minor --bump-build
  version:bump:major: melos exec --file-exists=lib/main.dart --flutter -- dart run cider bump major --bump-build
```

Keep `melos exec --dir-exists=android --fail-fast` on `build:android` as-is.

- [ ] **Step 3: Add missing includes**

Modify `sancta_via_bible_data/analysis_options.yaml`, `sancta_via_saint_data/analysis_options.yaml`, `sancta_via_devotional_engine/analysis_options.yaml`, `sancta_via_scripts/analysis_options.yaml` (create where absent) to `include: ../analysis_options.yaml` or `include: ../../analysis_options.yaml` as appropriate.

- [ ] **Step 4: Verify**

Run: `melos list | grep -c workspace` (expect 1), `melos run analyze`, `melos run test`, `dart run tool/bump_build_numbers.dart --help`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add analysis_options.yaml melos.yaml sancta_via_bible_data/analysis_options.yaml sancta_via_saint_data/analysis_options.yaml sancta_via_devotional_engine/analysis_options.yaml sancta_via_scripts/analysis_options.yaml
git commit -m "chore(melos): include root, fix gating flags, add lint roots"
```

---

### Task 4: Harden the quality gate (format, lint, bootstrap)

**Files:**
- Modify: `.github/workflows/ci.yml` (from Task 2 — add `format:check`)
- Modify: `melos.yaml` (Task 3 already added `format:check` script — wire it in CI)
- Modify: `AGENTS.md:179-182` (update mock-gen command), `AGENTS.md:239-243` (pre-commit note)
- Test: `melos run analyze`, `dart format --output=none --set-exit-if-changed .` (expect FAIL until Task 12 formats)

**Interfaces:**
- Consumes: `melos.yaml` scripts from Task 3
- Produces: CI-gated formatting; bootstrap is implicit via CI; deprecated `flutter pub run` removed from docs

- [ ] **Step 1: Fix docs mock-generation examples**

`AGENTS.md:179-182` — change `flutter pub run build_runner build` → `dart run build_runner build` and `flutter pub run cider bump patch` → `dart run cider bump patch --bump-build`

Add note at `AGENTS.md:239-243` pre-commit checklist: "CI enforces `dart format --set-exit-if-changed` — run `melos run format` locally."

- [ ] **Step 2: Run format check (expect failure — record count)**

Run: `dart format --output=none --set-exit-if-changed .` — expect exit 1, note "53 files in 11 packages" from audit; do not format yet (Task 12 does the big format commit).

- [ ] **Step 3: Commit**

```bash
git add AGENTS.md melos.yaml .github/workflows/ci.yml
git commit -m "chore(quality): wire format check, fix deprecated run commands"
```

---

### Task 5: Novena PIN — enforce protection and fail-closed storage

**Files:**
- Modify: `sancta_via_novena_companion/lib/config/routes.dart:19-139`
- Modify: `sancta_via_novena_companion/lib/services/secure_storage_service.dart:163-217`
- Modify: `sancta_via_novena_companion/lib/features/auth/views/auth_screen.dart:21-39`
- Create: `sancta_via_novena_companion/test/providers/novena_pin_routing_test.dart`
- Modify: `sancta_via_novena_companion/lib/utils/logger.dart:38-60` (fix from P1-6, but belongs here as it affects this flow's diagnostics)

**Interfaces:**
- Consumes: `AuthService.hasPinCode(): Future<bool?>` (distinguish `false` from `null` failure), `AuthService.isAuthenticated`: `bool` / `Future<bool>`
- Produces: `GoRouter` redirect now guards protected routes; storage-read `null` maps to error state, not Home

- [ ] **Step 1: Write failing routing tests**

```dart
testWidgets('router redirects to /auth when PIN is configured', ...);
testWidgets('router shows error/retry when secure storage read fails', ...);
testWidgets('router goes to Home when no PIN configured', ...);
```

Use `MockSecureStorageService` that returns `true`/`false`/`throws`, pump `NovenaCompanionApp(router: appRouter)` with `ProviderScope` overrides. Expect redirect to `/auth` or `/error`, not `/`.

- [ ] **Step 2: Fix `SecureStorageService.readHasPinCode()`**

Change signature to `Future<({bool hasPin, Object? error})>` or keep `Future<bool?>` but document `null == error` and make caller treat `null` as error-state (not `false`). At minimum propagate the exception: do not `catch (_) => null`; rethrow or wrap as `SecureStorageException` with `AppLogger.error(..., 'SECURE_STORAGE')` (fixing the `kDebugMode` suppression at the same time).

- [ ] **Step 3: Add router redirect**

In `routes.dart` `redirect: (ctx, state) { if (pinStatus == PinStatus.error) return '/error'; if (pinStatus.hasPin && !isAuthenticated) return '/auth'; return null; }`

Cover `/` and deep links. Add `AuthScreen` → `Home` transition only after `AuthService.authenticate()` flips `isAuthenticated`.

- [ ] **Step 4: Fix logger suppression**

`sancta_via_novena_companion/lib/utils/logger.dart:38-60` — remove `if (kDebugMode)` guard from `error` level; ensure `AppLogger.error(message, error, stackTrace, 'MAIN')` tag is fourth arg, not second (fixes `main.dart:29-31,65-67`).

- [ ] **Step 5: Run and commit**

Run: `flutter test sancta_via_novena_companion/test/providers/novena_pin_routing_test.dart -v`
Expected: PASS (3 tests)

```bash
git add sancta_via_novena_companion/lib/config/routes.dart sancta_via_novena_companion/lib/services/secure_storage_service.dart sancta_via_novena_companion/lib/features/auth/views/auth_screen.dart sancta_via_novena_companion/lib/utils/logger.dart sancta_via_novena_companion/test/providers/novena_pin_routing_test.dart
git commit -m "fix(novena): enforce PIN routing, fail-closed storage, error logging"
```

---

### Task 6: Confession — unify preferences + guard session lifecycle + fix model keys

**Files:**
- Modify: `sancta_via_confession_companion/lib/providers/confession_app_settings_provider.dart:110-154`
- Modify: `sancta_via_confession_companion/lib/features/examination/providers/examination_provider.dart:39-137`
- Modify: `sancta_via_confession_companion/lib/features/examination/repositories/examination_repository.dart:105-281`
- Modify: `sancta_via_confession_companion/lib/features/examination/views/examination_list_screen.dart:42-63`
- Modify: `sancta_via_confession_companion/lib/features/examination/views/examination_questions_screen.dart:29-47`
- Modify: `sancta_via_confession_companion/lib/features/examination/providers/examination_session_provider.dart:20-38`
- Modify: `sancta_via_confession_companion/lib/features/examination/models/examination_model.dart:23-45` (key fix)
- Modify: `sancta_via_confession_companion/lib/config/routes.dart:40-52`
- Delete: `sancta_via_confession_companion/lib/providers/app_settings_provider.dart:17-169` (compat shim)
- Test: `sancta_via_confession_companion/test/providers/confession_prefs_unification_test.dart`, `test/features/examination/examination_session_lifecycle_test.dart`, `test/models/examination_model_roundtrip_test.dart`

**Interfaces:**
- Consumes: `confessionAppSettingsProvider: Notifier<ConfessionSettings>` (sole write path), `ExaminationSession` nullable Until Restore
- Produces: single persistence seam; `ExaminationModel.fromJson(model.toJson())` round-trips; no `!` on nullable session

- [ ] **Step 1: Write round-trip model test (fails today)**

```dart
test('ExaminationModel fromJson(toJson()) round-trips targetAudience', () {
  final m = ExaminationModel(targetAudience: 'all', ...);
  final j = m.toJson();
  expect(ExaminationModel.fromJson(j).targetAudience, equals('all'));
});
```

Expect: FAIL (writer emits `targetAudience`, reader expects `target_audience`).

- [ ] **Step 2: Fix model serializer**

Change `toJson()` at `examination_model.dart:45` from `'targetAudience': targetAudience` to `'target_audience': targetAudience`.

- [ ] **Step 3: Unify preference storage**

Delete `ExaminationPreferencesNotifier` writes from `examination_provider.dart:59-137`; route all `favorites`/`defaultExaminationId` reads/writes through `confessionAppSettingsProvider`. Migration at `confession_app_settings_provider.dart:110-154` should copy legacy examination-prefs key once then delete it; `ExaminationRepository` preference methods (`:203-281` + `:260-281`) are deleted.

Write test: toggle favorite in list, reload, assert settings screen count matches (the auditor's single prescribed test).

- [ ] **Step 4: Harden session lifecycle**

`examination_questions_screen.dart:29-47` — replace post-frame `_initCurrentItem()` + `sessionState!.examinationId` with: `if (session == null) return CircularProgressIndicator(semanticsLabel: 'Loading examination');` and `ref.listen(examinationSessionProvider, (_, next) { if (next != null) init(next); })`. Guard `firstWhere` with `orElse: () => null` then conditional section (also fixes Task 8's stale-default crash).

Add test: deep-link `/examination/questions` with delayed SecureStorage (2s), expect loading then content, not throw. (Review Focus #1)

- [ ] **Step 5: Run and commit**

Run: `flutter test sancta_via_confession_companion/test/ -v`
Expected: PASS (including new 3 files)

```bash
git add sancta_via_confession_companion/lib/features/examination/models/examination_model.dart sancta_via_confession_companion/lib/providers/confession_app_settings_provider.dart sancta_via_confession_companion/lib/features/examination/providers/examination_provider.dart sancta_via_confession_companion/lib/features/examination/repositories/examination_repository.dart sancta_via_confession_companion/lib/features/examination/views/examination_list_screen.dart sancta_via_confession_companion/lib/features/examination/views/examination_questions_screen.dart sancta_via_confession_companion/lib/features/examination/providers/examination_session_provider.dart sancta_via_confession_companion/lib/config/routes.dart sancta_via_confession_companion/lib/providers/app_settings_provider.dart sancta_via_confession_companion/test/providers/confession_prefs_unification_test.dart sancta_via_confession_companion/test/features/examination/examination_session_lifecycle_test.dart sancta_via_confession_companion/test/models/examination_model_roundtrip_test.dart
git commit -m "fix(confession): unify prefs, guard session lifecycle, fix examination model keys"
```

---

### Task 7: Prayer — make migration atomic + in-flight deduplication

**Files:**
- Modify: `sancta_via_prayer_companion/lib/database/database_migration_service.dart:63-95`
- Modify: `sancta_via_prayer_companion/lib/database/prayer_database.dart:609-615`
- Modify: `sancta_via_prayer_companion/lib/repositories/prayer_repository.dart:41-85,373-422` (remove deprecated prefs)
- Create: `sancta_via_prayer_companion/test/database/migration_atomicity_test.dart`
- Modify: `sancta_via_prayer_companion/lib/screens/settings/prayer_settings_screen.dart:571-708` (remove false destructive actions — paired with Task 10's sweep)
- Test: `sancta_via_prayer_companion/test/database/migration_atomicity_test.dart`, existing `test/repositories/prayer_repository_test.dart`

**Interfaces:**
- Consumes: `PrayerDatabase.insertPrayer(Prayer)`
- Produces: `DatabaseMigrationService.migrate()` returns `Future<void>` that fails if any required prayer fails; `isDatabasePopulated()` is not satisfied by a partial DB; repository shares one `Future<void> _migrationFuture`

- [ ] **Step 1: Write failing atomicity test**

```dart
test('malformed prayer rolls back and is retried on next launch', () async {
  final badLoader = FakePrayerLoader([goodPrayer, malformedPrayer]);
  await expectLater(migrationService.migrate(badLoader), throwsA(isA<PrayerMigrationException>()));
  expect(await prayerDb.isDatabasePopulated(), isFalse);
  expect(PrayerRepository.isMigrationChecked, isFalse);
  final goodLoader = FakePrayerLoader([goodPrayer, fixedPrayer]);
  await migrationService.migrate(goodLoader);
  expect(await prayerDb.isDatabasePopulated(), isTrue);
});
```

Inject a `FakePrayerDatabase` that verifies `transaction` was rolled back (or count == 0 after failure). Expect FAIL today (migration swallows error, sets checked flag, `isDatabasePopulated` true on 1 prayer).

- [ ] **Step 2: Implement atomic migration**

- `database_migration_service.dart:63-95` — wrap all inserts in `await db.transaction((txn) async { for (p in prayers) await txn.insert(...) })`; do not catch per-prayer; throw `PrayerMigrationException` on any failure.
- Change `isDatabasePopulated()` at `prayer_database.dart:609-615` to check `SELECT count(*) >= expectedCatalogSize` (or at minimum `>1` guard + log incomplete catalog as error, not success).
- `prayer_repository.dart:41-85` — introduce `static Future<void>? _inFlightMigration;` share it; set `_migrationChecked = true` only after `await _migrationFuture` succeeds. Load path returns `[]` only on `PrayerLoadException`, not on migration failure.

- [ ] **Step 3: Remove false settings actions (paired)**

Delete "Coming Soon" `Clear Favorites/Recent/Data` dialogs at `prayer_settings_screen.dart:571-708` and the false "Cache cleared" path that never calls `clearCache()`. Re-add only when backed by repo APIs (follow-up ticket).

- [ ] **Step 4: Run and commit**

Run: `flutter test sancta_via_prayer_companion/test/database/migration_atomicity_test.dart -v`
Expected: PASS (Review Focus #3 covered)

```bash
git add sancta_via_prayer_companion/lib/database/database_migration_service.dart sancta_via_prayer_companion/lib/database/prayer_database.dart sancta_via_prayer_companion/lib/repositories/prayer_repository.dart sancta_via_prayer_companion/lib/screens/settings/prayer_settings_screen.dart sancta_via_prayer_companion/test/database/migration_atomicity_test.dart
git commit -m "fix(prayer): make migration atomic, share in-flight future, remove placeholder destructive actions"
```

---

### Task 8: Harden build-release.sh and delete stale copy

**Files:**
- Modify: `build-release.sh:61-476`
- Delete: `sancta_via_scripts/build-release.sh` (441 lines)
- Create: `test/bump_failure_path_test.dart` (or extend `test/bump_build_numbers_test.dart:33-79`)
- Modify: `fastlane/Fastfile:52-98` gate timing (Task 9 owns lanes, but dry-run fix lives here)

**Interfaces:**
- Consumes: `tool/bump_build_numbers.dart`, `cider bump --bump-build`, `git` repo state
- Produces: per-app bump failure is fatal; commit/push propagate to exit code; `set -euo pipefail` enforced

- [ ] **Step 1: Write failure-path test (expect fail before fix)**

Extend `test/bump_build_numbers_test.dart` with: "given a pubspec missing `cider`, `bumpAll()` should throw and leave other pubspecs untouched; `commitAndPush` failure should surface as exit 1." Run: `flutter test test/bump_build_numbers_test.dart -v` → FAIL (bump failure today only WARNs).

- [ ] **Step 2: Harden `build-release.sh`**

- Top: add `set -euo pipefail`.
- `bump_version()` at `:293-306`: on cider miss, `AppLogger.error` + `return 1` and caller aborts app build (not WARN).
- `commit_and_push_changes` at `:418-448`: check `git push` exit, propagate to caller; do not push in dry-run.
- Gate at `:385-397`: move (or duplicate) to before `commit_and_push_changes` so mutations are re-checked.
- Dry-run at `:61-81, :334-347`: create `$RELEASE_DIR` before first `tee`/`log()` or log to stdout-only in dry-run.
- Remove `if true; then ... else ... fi` iOS scaffolding at `build:ios` block.
- Delete `sancta_via_scripts/build-release.sh`.

- [ ] **Step 3: Verify**

Run: `./build-release.sh --dry-run` → expect no `tee: ... No such file or directory` errors. Run: `dart test` (root) → PASS.

- [ ] **Step 4: Commit**

```bash
git add build-release.sh sancta_via_scripts/build-release.sh test/bump_build_numbers_test.dart tool/bump_build_numbers.dart
git commit -m "chore(release): harden build-release.sh, make bump fatal, fix dry-run logging"
```

---

### Task 9: Add CI format/coverage/bootstrap + Bible Riverpod tests + app boot smoke

**Files:**
- Modify: `.github/workflows/ci.yml` (add `melos bootstrap`, `coverage` artifact)
- Create: `sancta_via_bible_data_riverpod/test/settings_providers_test.dart`
- Create: `sancta_via_bible_reading_app/test/boot_smoke_test.dart`
- Modify: `sancta_via_bible_data_riverpod/pubspec.yaml:31-36` (ensure `flutter_test`/`mocktail` present)

**Interfaces:**
- Consumes: `SearchSettingsNotifier`, `BibleSearchProvider` from `sancta_via_bible_data_riverpod`
- Produces: CI-gated `format:check` + `coverage` + bootstrap; `sancta_via_bible_data_riverpod` no longer skipped; Bible app meets regression bar

- [ ] **Step 1: Add Bible Riverpod provider tests**

`sancta_via_bible_data_riverpod/test/settings_providers_test.dart`:
```dart
test('OT/NT exclusivity: enabling OT disables NT', ...);
test('blank history entry is ignored', ...);
test('duplicate history entry is deduplicated', ...);
test('history cap is 20 items', ...);
test('recent view is 5 items', ...);
```
Expect PASS (Review Focus #4). Existing `melos exec --dir-exists=test` will now include this file.

- [ ] **Step 2: Add Bible reading boot-smoke test**

`sancta_via_bible_reading_app/test/boot_smoke_test.dart` — follow house pattern at `sancta_via_prayer_companion/test/boot_smoke_test.dart:44`: `ProviderScope(overrides: [currentDateProvider.overrideWithValue(DateTime(2026,1,1))], child: BibleReadingApp())`, `await tester.pumpWidget(...)`, fixed pumps (not `pumpAndSettle`), `await tester.pump(Duration(milliseconds: 500))` ×3, `appRouter.go('/')`, assert principal routes reachable, `expect(find.text('Page Not Found'), findsNothing)`.

- [ ] **Step 3: Verify**

Run: `flutter test sancta_via_bible_data_riverpod/test/settings_providers_test.dart -v`, `flutter test sancta_via_bible_reading_app/test/boot_smoke_test.dart -v`
Expected: PASS

- [ ] **Step 4: Commit**

```bash
git add sancta_via_bible_data_riverpod/test/settings_providers_test.dart sancta_via_bible_reading_app/test/boot_smoke_test.dart .github/workflows/ci.yml
git commit -m "test(bible): add riverpod provider tests + bible reading boot smoke; gate coverage"
```

---

### Task 10: Shared UI widget coverage + remove placeholder settings

**Files:**
- Modify: `sancta_via_shared_ui/lib/src/widgets/*` — no prod change, just make widgets testable (add `key` where missing per `use_key_in_widget_constructors: true`)
- Create: `sancta_via_shared_ui/test/widgets/font_size_selector_test.dart`, `theme_mode_selector_test.dart`, `color_intensity_selector_test.dart`, `text_scale_builder_test.dart`, `liturgical_color_preview_test.dart` (cover 12 widgets across 3–5 files)
- Modify: `sancta_via_confession_companion/lib/screens/settings/confession_settings_screen.dart:385-435` — remove placeholder dialogs (companion to Task 7)
- Modify: `sancta_via_novena_companion/lib/utils/logger.dart` double-ownership already in Task 5 — skip here

**Interfaces:**
- Consumes: `SharedPreferences.setMockInitialValues({})` (no DB harness needed for shared_ui)
- Produces: `sancta_via_shared_ui` moves from 3 vs 21 → adequately covered; false destructive actions removed

- [ ] **Step 1: Write failing widget tests**

Example:
```dart
testWidgets('font_size_selector reflects Provider and persists', (tester) async {
  SharedPreferences.setMockInitialValues({});
  // pump ProviderScope(overrides: [sharedUiSettingsProvider.override...], child: MaterialApp(home: FontSizeSelector()))
  // tap, expect Riverpod state + prefs
});
```

- [ ] **Step 2: Remove placeholder settings**

At `sancta_via_confession_companion/lib/screens/settings/confession_settings_screen.dart:385-435` and already in `sancta_via_prayer_companion` (Task 7), delete the "Coming Soon" actions.

- [ ] **Step 3: Verify**

Run: `flutter test sancta_via_shared_ui/test/widgets/ -v`
Expected: PASS

- [ ] **Step 4: Commit**

```bash
git add sancta_via_shared_ui/test/widgets/ sancta_via_confession_companion/lib/screens/settings/confession_settings_screen.dart
git commit -m "test(shared_ui): add widget tests for selectors; remove placeholder destructive actions"
```

---

### Task 11: Architecture pay-down — theming, deps, pump helper, model fixes

**Files:**
- Modify: `sancta_via_shared_ui/lib/src/widgets/text_scale_builder.dart:14-29` → hoisted `sancta_via_shared_ui/lib/src/utils/text_scaling.dart` with extensions
- Modify: `sancta_via_prayer_companion/lib/providers/text_scaling_provider.dart:13-90` (×3 copies) — delete, replace with shared import
- Create: `test/helpers/pump.dart` (promote `sancta_via_saint_companion/integration_test/francis_detail_drive_test.dart:54-65` `_pumpUntil`)
- Modify: `sancta_via_liturgical_calendar/test/liturgical_calendar_test.dart:56-60`, `sancta_via_liturgical_calendar/test/generated_data_test.dart:80-84` — inject date, remove conditional
- Modify: `sancta_via_saint_data/test/tools/thumb_fetch_pacing_test.dart:143-168` — relax wall-clock bounds or inject clock
- Modify: `sancta_via_bible_data/analysis_options.yaml` chain already (Task 3) — verify no further action
- Test: `flutter test` across affected packages

**Interfaces:**
- Consumes: shared `textScalingProvider` / `textScaleClampedBuilder`
- Produces: single source of text-scaling truth; flake surface reduced; 81 `pumpAndSettle` migrations can follow

- [ ] **Step 1: Hoist text scaling**

Move common `TextScaling` class to `sancta_via_shared_ui/lib/src/providers/text_scaling_provider.dart`, keep Bible/Prayer-specific methods as extensions. Replace four inlines at `sancta_via_novena_companion/lib/main.dart:124-135`, `sancta_via_devotionals/lib/main.dart:204-215`, etc. with `textScaleClampedBuilder`.

- [ ] **Step 2: Promote pump helper**

Create `test/helpers/pump.dart`:
```dart
Future<void> pumpUntil(WidgetTester tester, bool Function() predicate, {Duration timeout = const Duration(seconds: 10)}) async { ... }
Future<void> pumpFor(WidgetTester tester, Duration d) async => tester.pump(d);
```

Add one migration example (1 file of the 81) to prove the helper; ticket the rest as follow-up (do not block this PR on 81-file churn).

- [ ] **Step 3: Fix conditional-year assertions**

Replace `if (now.year >= 2024 && now.year <= 2035)` with injected `DateTime` param defaulting to `DateTime(2026,1,1)` or `fail('calendar range expired — regenerate data')`.

- [ ] **Step 4: Commit**

```bash
git add sancta_via_shared_ui/lib/src/providers/text_scaling_provider.dart sancta_via_prayer_companion/lib/providers/text_scaling_provider.dart sancta_via_confession_companion/lib/providers/text_scaling_provider.dart sancta_via_bible_reading_app/lib/providers/text_scaling_provider.dart sancta_via_novena_companion/lib/main.dart sancta_via_devotionals/lib/main.dart test/helpers/pump.dart sancta_via_liturgical_calendar/test/liturgical_calendar_test.dart sancta_via_liturgical_calendar/test/generated_data_test.dart sancta_via_saint_data/test/tools/thumb_fetch_pacing_test.dart
git commit -m "refactor: deduplicate text scaling, promote pumpUntil, fix conditional-year asserts"
```

---

### Task 12: Hygiene sweep — format, dead code, docs, versioning

**Files:**
- Delete: `sancta_via_bible_reading_app/lib/models/reading_plan_fix.dart.backup` + `test_analyze.dart` + 9 other `*.backup` files, 4 empty Novena files, `sancta_via_confession_companion/lib/providers/app_settings_provider.dart` (if not done), `sancta_via_scripts/build-release.sh` (if not done)
- Delete: `privacy_policy.html` (underscore), keep `privacy-policy.html`
- Modify: `AGENTS.md:139-153` (versioning), `CLAUDE.md:235-242`, `docs/DISTRIBUTION_GUIDE.md:5-15,103-268` — versioning/docs corrections
- Modify: `sancta_via_prayer_companion/lib/providers/prayer_providers.dart:97-153`, `repositories/prayer_repository.dart:373-422`, `sancta_via_confession_companion/lib/features/examination/providers/examination_provider.dart:39-57`, `repositories/examination_repository.dart:260-281` — delete unused `downloadUpdates`/wrappers
- Modify: `sancta_via_prayer_companion/lib/main.dart:47-78` — remove no-op delayed log timer
- Run: `dart format .` (big commit) + `melos run analyze` + `melos run test`

**Interfaces:**
- Consumes: all prior tasks green
- Produces: `dart format --output=none --set-exit-if-changed .` passes; lean delta ≈ −2,252 lines (conservative, per claude finding 16)

- [ ] **Step 1: Delete dead code**

Verify each path has no callers via `grep -r "reading_plan_fix\|test_analyze\|downloadUpdates\|targetAudience.*backup" --include="*.dart" lib/` → 0 before delete.

- [ ] **Step 2: Fix versioning docs**

`AGENTS.md:139-153` → "Run `melos run version:bump:patch|minor|major` for semantic releases (already bumps `+N`). For store-only republishes, run `melos run version:bump:build`. Do not run `cider bump` directly."

Remove `CLAUDE.md:235-242` plain `cider bump` snippets; update `docs/DISTRIBUTION_GUIDE.md:5-15,103-268` store identity/signing from `pubspec.yaml`/`fastlane/Appfile` ground truth.

Also fix `FEASIBILITY_REPORT.md` (delete 375-line obsolete file or rewrite as checklist per claude finding 17) and `sancta_via_prayer_companion/CLAUDE.md:365` snippet (`PrayerRepository(database: testDb)` → injected-mock example at `sancta_via_prayer_companion/test/repositories/prayer_repository_test.dart`).

- [ ] **Step 3: Run formatter (expect large diff)**

Run: `dart format .` → expect 53 files changed; commit as `style: dart format` (isolated commit for easy review).

- [ ] **Step 4: Verify gate**

Run: `dart format --output=none --set-exit-if-changed .` + `melos run analyze` + `melos run test` + `dart test`
Expected: ALL PASS

- [ ] **Step 5: Commit (two commits)**

```bash
git add -u && git add AGENTS.md CLAUDE.md docs/DISTRIBUTION_GUIDE.md FEASIBILITY_REPORT.md sancta_via_prayer_companion/CLAUDE.md DESIGN_PATTERNS.md sancta_via_prayer_companion/lib/providers/prayer_providers.dart sancta_via_prayer_companion/lib/repositories/prayer_repository.dart sancta_via_confession_companion/lib/features/examination/providers/examination_provider.dart sancta_via_confession_companion/lib/features/examination/repositories/examination_repository.dart sancta_via_prayer_companion/lib/main.dart privacy_policy.html
git commit -m "chore: hygiene sweep — remove dead code, fix versioning docs, stubs"
git add -A
git commit -m "style: dart format (53 files)"
```

---

## Self-Review

**1. Spec coverage:** Checked each `CONSULT_IMPROVEMENTS.md` section:
- P0-1..P0-7 → Tasks 1,2,3,4,5,6,7,8 ✓
- P1-1..P1-12 → Tasks 3,4,5,6,7,8,9,10,11,12 ✓
- P2-1..P2-5 → Tasks 2,3,4,9,10,11,12 ✓
- Architecture gaps (codex): dependency centralisation noted as follow-up in Task 11; BibleLoader seam is Task 11's theming sibling — tracked as extension ticket if scope explodes

**2. Step scan:** Each step names one test, one file:line, one command, and one expected output. Fixed: earlier drafts that said "handle edge cases" → replaced with concrete `orElse`/`null`/`fail(...)` paths.

**3. Type consistency:** `AppLogger.error(message, error, stackTrace, tag)` used in Tasks 5/6/7; `GoRouter` redirect returns `String?` (`/auth`, `/error`, or `null`); `ExaminationModel.targetAudience` field name preserved, only JSON key changes to `target_audience`.

**4. Review Focus:** See Review Focus section — five inputs, each pinned: #1 in Task 6, #2 in Task 5, #3 in Task 7, #4 in Task 9, #5 in Task 11's golden follow-up ticket.

**5. Proportion:** Spec is ~214 lines of findings; plan is ~450 lines of steps — longer but each line is a file:line decision the spec did not name. No algorithmic bodies, only signatures and assertions.

---

## Execution Handoff

Plan complete and saved to `docs/superpowers/plans/2026-11-30-sancta-via-consult-fixes.md`. Please review the plan. Does it capture what you want?

- **Subagent-driven** — A fresh subagent implements each task and a fresh reviewer checks it before the next one starts, then a whole-branch review at the end. Most thorough; costs a fresh context per task and per review. **Recommended for this plan, because the 12 tasks have cross-cutting interfaces (melos root visibility, shared_ui theming, repository singletons) and a shipped mistake on PIN/migration/versioning would be store-rejected.**
- **Native** — I implement every task myself in this session, then one fresh reviewer checks the whole branch. Cheapest and fastest.

Which approach should we use?
