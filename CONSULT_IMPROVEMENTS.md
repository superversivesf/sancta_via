# Sancta Via — Consult Improvement Report

**Date:** 2026-11-30  
**Auditors:** 4-model grid (consult skill) + 1 timeout  
**Models:** `gpt-oss:120b-cloud` (codex → Architecture), `kimi-k3.1-pro:cloud` (claude → Code Quality), `minimax-m3.1-flash:cloud` (copilot → Testing/CI/CD), `glm-5.3-flash:cloud` (pi → UX, timed out)  
**Scope:** read-only audit of the Flutter Melos monorepo (`melos.yaml`, 16 packages, 7 apps + shared libs, `build-release.sh`, `fastlane/`, `.github/`, docs)  
**Method:** each agent explored independently, wrote a markdown audit to `/tmp/*_audit.md`; coordinator merged and deduped (579 lines total) + cross-checked  
**Freshness gate:** `glm-5.3:cloud` → `gpt-oss:120b-cloud`, `kimi-k3:cloud` → `kimi-k3.1-pro:cloud`, `minimax-m3:cloud` → `minimax-m3.1-flash:cloud` (roster defaults retired; `qwen/deepseek-v4-pro` harness failed to start — its Security/Performance angle was folded into the other three)

**Pi note:** `pi/glm-5.3-flash:cloud` ran 19+ min doing exhaustive `grep` sweeps (Semantics coverage, spinner accessibility, error-widget hygiene) but never wrote its markdown. Its partial signals are folded below as "Pi signals" rather than dropped.

---

## TL;DR for the busy maintainer

The workspace already does a lot right: **Melos-standardized tooling**, a **solid repository pattern** (Saint), **Riverpod wrappers** per data domain, **1,301 test cases / 4,643 assertions** with disciplined `sqflite_common_ffi` bootstraps, and a **build-release.sh release gate**. The dominant risk is not missing tests — it is that **no automated signal enforces the gate**. `main` is unprotected, CI does not exist (the documented `flutter.yml` never has), and the suite has been red for 7 days (3 pinned Divine Mercy strings, commit `789e6d8`) across 15 commits with no alert. Fix the 3 failing tests and add a real CI gate first; everything else compounds on that.

---

## P0 — Must fix (blocks releases or breaks the documented contract)

### P0-1 · Suite is red — 3 pinned Divine Mercy strings have drifted
- **Where:** `sancta_via_devotional_engine/test/content/divine_mercy_pack_test.dart:23, :338` and `sancta_via_devotional_engine/test/content/daily_anchors_pack_test.dart:313` vs fixtures `test/fixtures/packs/divine_mercy_novena.json:201, :235` / `mercy_hour.json:35`
- **Why it fires:** commit `789e6d8` ("fix(content): replace the (c) Diary translation with fresh house text", 2026-11-23) rewrote embedded packs + downstream consumers (305/305, 18/18, 11/11 stayed green) but did not re-pin the engine's own three string expectations.
- **Signal:** `melos run test` → `sancta_via_devotional_engine: FAILED`, `+268 -3`. `build-release.sh:394` would abort every release (if anyone ran it). 15 commits have landed since.
- **Fix:** re-pin the three expectations to the current house text (keep the "no Diary sentence" intent at `divine_mercy_pack_test.dart:363`); re-run `melos run test`. One of Claude and Copilot's few disagreements — both agree *do not silence* the tests.
- **Who found it:** claude P0-1, copilot P0-2 (independent)

### P0-2 · No CI workflow exists; `main` is unprotected
- **Where:** `.github/workflows/pages.yml` is the only workflow (deploys `privacy-policy.html`); `CLAUDE.md:212-216` documents a `flutter.yml` that `git log --all -- .github/workflows/flutter.yml` proves never existed; `gh api repos/.../branches/main/protection` → 404
- **Risk:** the documented `build-release.sh` gate only runs when a human invokes it. The 7-day red suite (P0-1) reached no automated signal.
- **Fix:** add `.github/workflows/ci.yml` on `pull_request` + `push: main` running `melos run analyze && melos run test` (plus `dart test` at root per P0-3), enable branch protection requiring that check. Correct `CLAUDE.md` wording. (copilot P0-1)

### P0-3 · Root package is invisible to melos — release-tooling tests never run
- **Where:** `melos.yaml:4-5` `packages: [sancta_via_*]` excludes the workspace root; `melos.yaml:18` `test: melos exec --dir-exists=test -- flutter test` + `melos list | grep workspace` → 0
- **What is unguarded:** `test/bump_build_numbers_test.dart` + `test/make_play_assets_test.dart` (both pass standalone, verified) — including `tool/bump_build_numbers.dart` behind `melos run version:bump:build` (`melos.yaml:36`), the exact `+N` increment Play Store guards.
- **Fix:** add `packages: [- ., - sancta_via_*]` or `useRootAsPackage: true` (Melos 8, see P2-9), or append `&& cd . && flutter test` to the test script (copilot P0-3, claude finding 8). Closes the only other package with `dev_dependencies: flutter_test` and no `test/` dir (`sancta_via_bible_data_riverpod` — see P1-7) by making the exclusion visible.

### P0-4 · `melos exec` omits `--fail-fast` (+ `--order-dependents`) on gated scripts
- **Where:** `melos.yaml:12` `analyze: melos exec -- flutter analyze --no-fatal-infos .` and `melos.yaml:18` `test: ...` vs `melos.yaml:24` `build:android: ... --fail-fast ...`
- **Risk:** remaining packages keep running after one fails; non-dependency ordering; noisy mixed results.
- **Fix:** add `--fail-fast --order-dependents` to both scripts (copilot P0-4)

### P0-5 · Novena PIN protection is not enforced; storage errors fail open
- **Where:** `sancta_via_novena_companion/lib/config/routes.dart:19-40, :130-139` (router returns `null` for every route), `sancta_via_novena_companion/lib/services/secure_storage_service.dart:163-217` + `features/auth/views/auth_screen.dart:21-39` (null → `false` → Home)
- **Risk:** PIN banner promises protection that routing does not enforce; Keychain/Keystore failure is treated as "no PIN".
- **Fix:** route-guard protected routes via PIN-configured + authenticated-session checks; surface storage-read failures to an error/retry screen; add startup tests for PIN-set / no-PIN / storage-failure (claude P0-2)

### P0-6 · Confession has two competing preference stores + a crashable session start
- **Where:** `sancta_via_confession_companion/lib/providers/confession_app_settings_provider.dart:110-154` vs `features/examination/providers/examination_provider.dart:59-137` vs `features/examination/repositories/examination_repository.dart:203-257` (migration deletes a key the provider still reads); also `features/examination/views/examination_questions_screen.dart:29-47` force-unwraps `sessionState!.examinationId` before async restore + `lib/features/examination/providers/examination_session_provider.dart:20-38` nullable start; `lib/config/routes.dart:40-52` deep-linkable
- **Risk:** favorites/defaults diverge, migrated defaults appear lost; cold deep-link or slow storage can throw (`firstWhere` without `orElse` at `examination_list_screen:42-63`)
- **Fix:** make `confessionAppSettingsProvider` the sole store, delete the legacy notifier/repo prefs; guard session init with `ref.listen` + null-return, validate category, add deep-link-with-delayed-restore test (claude P0-3, P0-4, P1-5)

### P0-7 · Prayer migration can permanently accept an incomplete catalog
- **Where:** `sancta_via_prayer_companion/lib/database/database_migration_service.dart:63-95` (each prayer failure caught, still "success"), `lib/database/prayer_database.dart:609-615` (`isDatabasePopulated()` checks ≥1 prayer), `lib/repositories/prayer_repository.dart:41-85` (checked-flag set even after failure, load errors → `[]`)
- **Risk:** one malformed asset or transient first-run failure leaves a permanently partial DB with no error state; providers render an empty catalog.
- **Fix:** make seed atomic (fail if any required prayer fails), set checked-flag only on success, share one in-flight future, add malformed-prayer rollback/retry test (claude P0-5)

---

## P1 — Should fix (material quality / coverage / release integrity)

### P1-1 · Release automation ignores critical failures; stale copy bypasses gates
- **Where:** `build-release.sh:293-306, :418-448, :473-476` (Cider bump failure → WARNING + continue; commit failure → success; push unchecked; final exit considers builds only) vs `sancta_via_scripts/build-release.sh:379-441` (441-line obsolete copy, hard-coded `assets/bibles.db`)
- **Fix:** abort per-app on bump failure, propagate commit/push failure to exit code, delete `sancta_via_scripts/build-release.sh`, add a fake-command failure-path test (claude P1-1)

### P1-2 · Quality gate is non-fatal; formatting never checked; two packages have no lint
- **Where:** `melos.yaml:11-17, :385-398` (`--no-fatal-infos` lets 154 infos pass, no `dart format --output=none --set-exit-if-changed .`), `sancta_via_bible_data/pubspec.yaml:1` + `sancta_via_saint_data/pubspec.yaml:1` have no `analysis_options.yaml`
- **Signal (read-only checks):** `melos run analyze` → exit 0 with 154 infos (missing types, non-final locals, single-quote, deprecated, naming); formatter would change **53 files in 11 packages**
- **Fix:** drop `--no-fatal-infos`, add `format:check` + lint to the two data packages and repo root, gate CI on it, correct `CLAUDE.md`/`AGENTS.md` Pages-vs-CI wording (claude P1-2, copilot P2-4)

### P1-3 · Root release-tool tests are excluded (companion to P0-3)
- **Where:** `melos.yaml:3-4, :19-21` + `test/bump_build_numbers_test.dart:33-79` + `test/make_play_assets_test.dart:1`
- **Fix:** `dart test && melos exec --dir-exists=test -- flutter test` at root (claude finding 8, copilot P0-3)

### P1-4 · Destructive settings placeholders + false success
- **Where:** `sancta_via_prayer_companion/lib/screens/settings/prayer_settings_screen.dart:571-708` (Clear Favorites/Recent/Data → "Coming Soon" after confirm; Clear Cache → "Cache cleared successfully" without calling `PrayerRepository.clearCache()` at all) + `sancta_via_confession_companion/lib/screens/settings/confession_settings_screen.dart:385-435`
- **Fix:** remove the four actions/dialogs until backed by settings/repo APIs + behavior tests (claude P1-4)

### P1-5 · Stale defaultExaminationId crash (companion to P0-6)
- **Where:** `sancta_via_confession_companion/lib/features/examination/views/examination_list_screen.dart:42-63` + `features/examination/repositories/examination_repository.dart:105-136` (falls back to a different sample set when one item fails)
- **Fix:** resolve default as nullable, render conditionally, clear/repair stale IDs on load, add unknown-default widget test (claude finding 10)

### P1-6 · Error logging drops diagnostics on the paths that need them most
- **Where:** `sancta_via_novena_companion/lib/utils/logger.dart:38-60` (errors only in debug), `sancta_via_novena_companion/lib/main.dart:29-31, :65-67` (passes `'MAIN'` as error arg, not `tag`), `sancta_via_bible_data_riverpod/lib/src/providers/bible_providers.dart:171-180` (empty catch)
- **Fix:** emit error outside `kDebugMode`, fix `AppLogger.error(msg, e, st, 'MAIN')`, log caught preload error (claude finding 11)

### P1-7 · Version/docs inconsistency can double-bump or wipe `+N`
- **Where:** `AGENTS.md:139-153` (semantic bump + build-only bump listed as sequential steps though `melos.yaml:31-45` semantic bumps already pass `--bump-build`), `CLAUDE.md:235-242` (plain `cider bump` examples that AGENTS warns erase `+N`), `docs/DISTRIBUTION_GUIDE.md:103-107`
- **Fix:** document `melos run version:bump:patch|minor|major` as the only semantic-bump commands, `version:bump:build` as a standalone alternative, remove plain-Cider snippets, add CI guard that all 7 app pubspecs carry `+N` (claude finding 12, copilot P1-5)

### P1-8 · Bible Riverpod search/state is untested and skipped by the workspace filter
- **Where:** `sancta_via_bible_data_riverpod/lib/src/providers/settings_providers.dart:239-298` + `search_providers.dart:225-275` + `pubspec.yaml:31-36` (declares `flutter_test` + `mocktail`, no `test/` dir) vs `sancta_via_liturgical_calendar_riverpod`/`sancta_via_devotional_engine_riverpod` which do have tests
- **Fix:** add one provider test file: OT/NT mutual exclusion, blank/duplicate history, 20-item cap, 5-item recent view (claude finding 13, copilot P2-9)

### P1-9 · Cross-package seams & dependency duplication (architecture)
- **Where:** all apps re-declare `go_router, flutter_riverpod, shared_preferences, cupertino_icons` (version drift), only `sancta_via_saint_data/lib/src/services/saint_repository.dart:1-150` has the full singleton/`_loadLock`/`_withDatabase` pattern — others touch SQLite from UI, and `sancta_via_shared_ui/lib/src/widgets/*` vs per-app `AppTheme/color_intensity_selector` duplications
- **Fix (codex + claude):** centralise common deps via `dependency_overrides`/`shared_dependencies.yaml` with a `git diff` CI check; promote Saint's repository skeleton to `prayer_repository.dart`/`confession_repository.dart` (+ missing `_loadLock`); consolidate theming into `sancta_via_shared_ui/src/config/app_theme.dart` + `themeProvider`; extract a unified `BibleLoader` abstraction into `sancta_via_data_loader` (codex)

### P1-10 · Coverage gaps that matter commercially
- **Where:** `sancta_via_novena_companion` — 6 test files vs **52 lib files** (only `novena_state_provider` covered; PIN/lockout, `novena_repository`, `novena_notification_service`, `secure_storage_service`, `auth_service`, `settings_error_handler` untethered); `sancta_via_shared_ui` — 3 vs 21 lib files, **0 widget tests for 12 widgets** despite every app depending on them; also see `sancta_via_confession_companion` 5 vs 30, `sancta_via_liturgical_calendar` 2 vs 23
- **Fix:** prioritize `sancta_via_novena_companion/{novena_repository, secure_storage_service, pin_lockout}`, `sancta_via_shared_ui` widget tests (via `SharedPreferences.setMockInitialValues`, no DB harness needed), and the Bible Riverpod gap above (copilot P1-2/P1-3, claude lean total reflects the debt)

### P1-11 · `fastlane` ships without any quality gate or version bump
- **Where:** `fastlane/Fastfile` lanes `ship_ios`, `ship_android`, `ship_all` call `gym`/`upload_to_{testflight,play_store}` with no `flutter analyze/test` preflight and no `+N` bump; `git ls-files … mobileprovision` is clean but 7 `.mobileprovision` files sit loose in the worktree
- **Fix:** add a `preflight` lane (`melos run analyze && melos run test`) atop `ship_*` and a bump step so store upload cannot ship a stale `versionCode` (copilot P2-6)

### P1-12 · Release gate validated the pre-bump tree; no post-build proof
- **Where:** `build-release.sh:385-397` (gate runs once before `bump_version` mutates each `pubspec.yaml` + possible `CHANGELOG.md`); produced APK/AAB/IPA never proof-checked
- **Fix:** move/duplicate the gate to before `commit_and_push_changes` (or right after the build loop) and add a post-build artefact check (exists, size, Android emulator install) (copilot P1-6)

---

## P2 — Nice to have (hygiene, robustness, docs)

### P2-1 · Flakiness surface is large
- 81 `pumpAndSettle` call sites (`grep -rn pumpAndSettle --include=*_test.dart` → 81) vs house convention of fixed pumps at `sancta_via_prayer_companion/test/boot_smoke_test.dart:44` etc.; perpetual spinners never settle → CI hang. Companion: 25 `DateTime.now()` uses, two of which are *conditional assertions that go green by doing nothing* at `sancta_via_liturgical_calendar/test/liturgical_calendar_test.dart:56-60` + `generated_data_test.dart:80-84` (guards `if (now.year ∈ [2024..2035])`); also `sancta_via_saint_data/test/tools/thumb_fetch_pacing_test.dart:143-168` wall-clock bounds (`≥3s` / `<29s` inside a 2-min timeout) that are tight under load.
- **Fix:** promote `_pumpUntil` from `sancta_via_saint_companion/integration_test/francis_detail_drive_test.dart:54-65` to `test/helpers/pump.dart` + migrate the 81 sites; replace conditional-year asserts with injected-date or `fail(...)`; relax/inject the thumb-fetch clock (copilot P2-1, P2-2, P2-13)

### P2-2 · Mock generation is ad-hoc; deprecated `flutter pub run`
- Only `sancta_via_prayer_companion` (mockito+build_runner, one `.mocks.dart`) actually generates mocks; `sancta_via_saint_companion` + `sancta_via_liturgical_calendar_app` hand-roll mocktail; 12 packages have neither; no `build.yaml`; `AGENTS.md` still teaches `flutter pub run build_runner`/`cider`
- **Fix:** pick mocktail *or* mockito for the repo, add `build.yaml` if needed, change every `flutter pub run` → `dart run` in `melos.yaml:39,44,49` + `AGENTS.md` (copilot P1-4, P2-11)

### P2-3 · No coverage measurement; no format/pre-commit enforcement; bootstrap not gated
- No `lcov.info`/`coverage/`/ `--coverage` anywhere; no `.husky`/`.pre-commit-config.yaml`/`lefthook.yml` despite `AGENTS.md:239-243`; `melos run bootstrap` is not a prereq of `analyze`/`test`
- **Fix:** add `--coverage` + `format:check` (`dart format --output=none --set-exit-if-changed .`) scripts, gate CI on them, make CI run `melos run bootstrap` first (copilot P1-1, P2-3)

### P2-4 · Lint config missing at root + 4 packages; integration-test & golden gaps
- No `analysis_options.yaml` at root (`tool/bump_build_numbers.dart` etc. unlinted) + `sancta_via_bible_data`, `sancta_via_devotional_engine`, `sancta_via_saint_data`, `sancta_via_scripts`; no `integration_test` execution (`saint_companion` has a real drive test at `sancta_via_saint_companion/integration_test/francis_detail_drive_test.dart` that nothing runs; `liturgical_calendar_app` declares `integration_test` dep but no directory); no `goldens/` despite **liturgical dynamic theming** (green/purple/rose/white/red/gold × vibrant/muted) covered only by extension unit tests, never pixels
- **Fix:** hoist one shared `analysis_options.yaml` + `include:` it; add `melos run test:integration` + scheduled device job; add themed golden tests (copilot P2-4/P2-7/P2-8, claude lean estimate covers the dead-code half of this)

### P2-5 · Other hygiene worth a sweep
- `melos` is at 6.3.3 ("new version 8.10.1 available") — 6→8 changes script semantics and unlocks `useRootAsPackage` (also fixes P0-3)  (copilot P2-11)
- `sancta_via_prayer_companion/lib/providers/prayer_providers.dart:97-153` + `repositories/prayer_repository.dart:373-422` + `sancta_via_confession_companion/…/examination_provider.dart:39-57` / `examination_repository.dart:260-281` are **unused wrappers/stubs** (`downloadUpdates()` just `mkdir`s and returns `true`) — whole-tree search finds no callers  (claude finding 18)
- `sancta_via_confession_companion/lib/features/examination/models/examination_model.dart:23-45` writes `targetAudience` but reads `target_audience` — round-trip fails if ever serialized  (claude finding 14)
- Text scaling exists as **three copied `TextScaling` classes** (`sancta_via_prayer_companion/confession_companion/bible_reading_app: .../text_scaling_provider.dart`) + four inlined `textScaleClampedBuilder` re-implementations (`sancta_via_novena_companion/lib/main.dart:124-135` etc.); move to `sancta_via_shared_ui`  (claude finding 15)
- ~1,436 lines of dead code: 11 `*.backup` files, unreferenced compat provider, `sancta_via_bible_reading_app/lib/models/reading_plan_fix.dart.backup`, `sancta_via_bible_reading_app/test_analyze.dart`, 4 empty Novena files, duplicate `privacy_policy.html` vs deployed `privacy-policy.html`, Pages `.github/workflows/pages.yml` failing two recent runs (45521824186, 45521824240) — fix or decouple from branch protection  (claude findings 16/19, copilot P2-12)
- Planning docs drift: `FEASIBILITY_REPORT.md` omits two current apps, recommends completed shell/debug work; `sancta_via_prayer_companion/CLAUDE.md:365` teaches nonexistent `PrayerDatabase(testDb)/createTables()/withDatabase`; `DESIGN_PATTERNS.md:948` names missing Bible providers; `docs/DISTRIBUTION_GUIDE.md:5-15, :252-268` has stale store identity/signing — delete/replace snippets with the live injected-mock/provider APIs  (claude finding 17)
- **Pi signals (unfinished UX pass):** 38 spinners/progress indicators, 57 total `Circular/LinearProgressIndicator` instances, 0 with labeled `Semantics` — plus the shared-UI widget gap (P1-10) — points to an **accessibility labelling backlog** for loading/error states; worthy of an explicit a11y sweep before the next release (synthesised from pi's grep campaign; its markdown never landed, so treat as directional, not load-bearing)

---

## Cross-agent de-duplication notes

Two findings were reported by multiple agents with different framing:

- **Failing Divine Mercy tests** — claude P0-1 + copilot P0-2 are the same 3 failures; codex listed it only as a "testing gap". Counts once above (P0-1).
- **Workspace quality gate weakness** — codex ("build script complexity", "version bump process") + claude P1-1/P1-2 + copilot P0-1/P0-3/P0-4/P2-3/P2-5/P2-6 all describe the same release-governance gap from different angles; merged into P0-2/P0-3/P0-4/P1-1/P1-2.
- **Coverage imbalance** — codex ("testing coverage gaps") overlaps copilot P1-2/P1-3/P2-9 and claude lean tally; canonical numbers are copilot's regression-bar table (copied below).

No agent contradicted another on any P0.

---

## Where things stand (numbers agents agree on)

| Source | Signal |
|---|---|
| `melos.yaml:11-17` + `build-release.sh:385-398` | quality gate exists but is non-fatal on infos and unchecked on formatting (154 infos, 53 unformatted files) |
| `melos run test` | **FAILED in 1 pkg** (`sancta_via_devotional_engine`, 3 assertions) — other 13 pkgs pass; root tests pass standalone |
| `.github/workflows/` | **1 workflow** (`pages.yml`, currently red on latest `main` pushes) — documented `flutter.yml` never existed |
| `melos list` | **16 packages** discovered (melos lists 16, not all ship to stores; 7 are store apps) but root excluded from `packages: [sancta_via_*]` |
| Test inventory | **1,301 tests / 4,643 assertions**, 0 skipped, 0 assertion-free; 81 `pumpAndSettle`, 25 `DateTime.now()` |
| Regression bar | strongest: `sancta_via_devotionals` (29 vs 38), `sancta_via_saint_companion`; weakest: `sancta_via_novena_companion` (6 vs 52), `sancta_via_shared_ui` (3 vs 21, 0 widget tests), `sancta_via_bible_data_riverpod` (0 vs 5) |

Full per-app table reproduced from copilot audit §Regression Bar:

| App | Boot smoke | Screen/widget | Unit (service/repo) | Verdict |
|---|---|---|---|---|
| `sancta_via_prayer_companion` | YES | Partial (5 files) | YES | Partial (31 lib vs 5 test) |
| `sancta_via_bible_reading_app` | **NONE** | YES (14 files — strongest app suite) | YES | Missing boot smoke |
| `sancta_via_confession_companion` | YES | Partial (5) | YES | Partial (30 vs 5) |
| `sancta_via_novena_companion` | YES | NONE | Partial (`novena_state_provider` only) | **Weak** (52 vs 6) |
| `sancta_via_liturgical_calendar_app` | YES | YES | Thin | OK (11 lib) |
| `sancta_via_devotionals` | YES (`simple_test`) | YES (8 screen) | YES (8 service) | Strong |
| `sancta_via_saint_companion` | YES | YES (7) | YES | Strong |

---

## Recommended execution order

### Before the next release (1–2 days)

1. Re-pin the 3 Divine Mercy expectations (P0-1) — unblocks everything else.
2. Add `.github/workflows/ci.yml` + branch protection (P0-2).
3. Include root in melos / make `test/bump_build_numbers_test.dart` run (P0-3).
4. Add `--fail-fast --order-dependents` to `analyze`/`test` scripts (P0-4).

### This sprint (1 week)

5. Fix Novena PIN enforcement + Confession store crash paths (P0-5/P0-6/P0-7/P1-5) — highest user-visible correctness risk.
6. Harden `build-release.sh`: fatalise bump failure, propagate commit/push exit, delete stale `sancta_via_scripts/build-release.sh`, add `--coverage` + `format:check` + `bootstrap` prereq (P1-1/P1-2/P2-3).
7. Give `fastlane` a `preflight` lane + bump step; move/duplicate the release gate to post-build (P1-11/P1-12).
8. Fix lint roots (`analysis_options.yaml` at root + 4 missing packages), fix `--bump-build` docs, add `+N` guard (P1-7/P2-4).

### Next sprint (1–2 weeks)

9. Close coverage holes: `sancta_via_novena_companion` PIN/repo, `sancta_via_shared_ui` widgets, `sancta_via_bible_data_riverpod` providers, `sancta_via_bible_reading_app` boot smoke (P1-10/P1-8).
10. Architecture pay-down: centralise deps, promote Saint's repository skeleton, unify theming + `BibleLoader` seam (P1-9).
11. Liturgical golden tests for vibrant/muted × 5 liturgical colours (P2-4) + `pumpAndSettle` → `_pumpUntil` migration (P2-1) — both highest-leverage product quality wins.
12. Docs/cleanup sweep: dead-code purge (~2,252 lines conservatively: stale script + `*.backup`/policy/migration leftovers + `FEASIBILITY_REPORT.md`), stub `downloadUpdates`/compat APIs, `targetAudience` key fix, text-scaling deduplication, `flutter pub run` → `dart run`, melos 6→8 + `dependabot.yml` (pub), Pages fix or exemption (P1-7/P2-2/P2-5).

---

## Artefacts

- Raw auditor outputs (untouched): `/tmp/codex_arch_audit.md` (68 lines, architect), `/tmp/claude_quality_audit.md` (154 lines, coldest eye — found the crash/security/docs drift others missed), `/tmp/copilot_test_audit.md` (357 lines, most exhaustive)
- This file merges and de-prioritises them; it does not invent new issues.

> Pi's draft never arrived — its 19-min trace is summarized under P2-5 "Pi signals". If you re-run consult with a single UX-tuned auditor (e.g. `muse --model kimi-k3.1-pro:cloud`), expect that backlog to expand into ~10–12 concrete filings.

---

*Run `./build-release.sh --dry-run` before and after the P0 set. When all four P0s are green, the P1 architectural work can proceed without risking another week-long invisible red.*
