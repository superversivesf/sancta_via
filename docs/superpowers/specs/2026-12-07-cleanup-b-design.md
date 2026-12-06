# Cleanup B — Hygiene + Coverage Lift — Design

**Intent:** Finish the 7 parked fast-follows from the 15-commit consult sweep (`4b345c3..0dd3b74`) that didn't block release but leave the workspace inconsistently gated. Make `melos run analyze` uniformly strict, collapse duplicated test helpers, and lift the two weakest packages to the regression bar.

**Why now:** P0s are green (suite `+271`, CI `.github/workflows/ci.yml:1`, PIN fail-closed `sancta_via_novena_companion/lib/config/routes.dart:153`, Prayer atomic `lib/database/database_migration_service.dart:63`). Remaining parks are the difference between “passes today” and “stays clean.” B is the half-day middle path; A leaves coverage holes, C reopens visual infra.

## Goals
- Collapse triplicate `test/helpers/pump.dart:1` + `sancta_via_shared_ui/test/helpers/pump.dart:1` + `sancta_via_novena_companion/test/helpers/pump.dart:1` to one canonical export (keep `sancta_via_shared_ui/test/helpers/pump.dart:1`, re-export from `tool/test_utils` or root `test/helpers/pump.dart:1` shim).
- Hoist `sancta_via_liturgical_calendar/analysis_options.yaml:1` from `package:lints/recommended.yaml` to `include: ../analysis_options.yaml` (same as `sancta_via_bible_data`, `sancta_via_saint_data`, `sancta_via_devotional_engine` after Task 3).
- Add coverage for weakest packages: `sancta_via_novena_companion` `lib/features/novenas/repositories/novena_repository.dart:1` + `lib/features/novenas/services/novena_notification_service.dart:1` + `lib/services/secure_storage_service.dart:1` + `lib/services/auth_service.dart:1` (PIN-unrelated paths), and `sancta_via_liturgical_calendar` 23 lib vs 2 tests (liturgical year edge cases, `getDayForDate` injection already used in T11).
- Triage `melos run analyze` 288 `info`s — explicitly set `analyzer: errors: { ...: ignore }` baseline or fix `prefer_const_*`/`always_put_required_named_parameters_first` batch, so gate is intentionally green rather than `--no-fatal-infos` accidental green.

## Non-goals
- Golden `goldens/` for liturgical theming `green/purple/white/red/gold × vibrant/muted` (C).
- Full 80-site `pumpAndSettle` → `pumpUntil` migration (only 1 proof in `sancta_via_novena_companion/test/boot_smoke_test.dart:37`; rest deferred).
- `melos 6.3.3 → 8.10.1` + `useRootAsPackage` (C).
- Dependency centralisation `dependency_overrides` / `BibleLoader` seam (P1-9, C).

## Anti-goals
- No new runtime dependencies; no breaking API (keep `NovenaCompanionApp(router:)` shim, `ExaminationModel` `target_audience` key, `PrayerRepository` statics).
- No `flutter pub run` — `dart run`.

## Constraints
Single quotes, trailing commas, `sort_pub_dependencies: true`, `implicit-casts: false`, `implicit-dynamic: false`, `prefer_final_*`, `prefer_const_*`, `use_key_in_widget_constructors: true`, AppLogger 4-arity, repository `instance` + nullable `_cachedData`, `pubspec.yaml` `+N` monotonic, `set -euo pipefail` for `build-release.sh`.

## Approaches Considered
- **A — Quick hygiene** (30 min): pump collapse + liturgical `include` + double-quote fix. Leaves 52 vs 9 coverage gap and 288-info ambiguity.
- **B — Hygiene + coverage lift (chosen)** (half day): A + novena repo/notification + liturgical calendar coverage + analyze baseline. Closes weakest package and makes gate intentional. Cost: ~5 files, ~40 new tests.
- **C — Full polish** (2 days): B + goldens + 80-site `pumpAndSettle` + melos 8. Rejected: reopens device-matrix infra, biggest churn for visual-only payoff.

**Why B:** finishes consistency work from this branch (Task 3 parked dual-lints/liturgical drift, Task 11 triplicate pump) and the two packages the auditor called “weakest” (`CONSULT_IMPROVEMENTS.md:160` novena 52 vs 6+3, liturgical 23 vs 2), without committing to goldens.

## How They Decided
- Pump canonical: `sancta_via_shared_ui/test/helpers/pump.dart:1` as source (already package-local, no `test/` root discovery issue), `test/helpers/pump.dart:1` and `sancta_via_novena_companion/test/helpers/pump.dart:1` become `export` shims.
- Liturgical `include`: `include: ../analysis_options.yaml` (same relative as `sancta_via_bible_data/analysis_options.yaml:1`).
- Novena test scope: repository `getNovenas`/`getNovenaById`, notification `schedule`/`cancel`, secure_storage read/write, auth `hasPinCode` failure path (not PIN redirect — Task 5 covered). Use `sqflite_common_ffi` + `SharedPreferences.setMockInitialValues`.
- Liturgical test scope: `sancta_via_liturgical_calendar/lib/src/liturgical_calendar.dart:1` year-boundary `getDayForDate(DateTime(2026,12,25))` etc., with injected date (Task 11 pattern).
- Analyze: create `analysis_options.yaml:1` `analyzer: errors: { invalid_annotation_target: ignore }` style baseline for 288 infos is rejected; instead fix `prefer_const` batch via `dart fix --apply` and keep `--fatal-infos` off intentionally documented as “infos tracked, not fatal” (matches `melos.yaml:1406` `analyze: ... --no-fatal-infos`).

## What's Left to Builder
Exact test names/assertions for novena repo/notification (mock `NovenaRepository`, fake `FlutterLocalNotificationsPlugin`, in-memory `SecureStorageService`), liturgical calendar year fixtures, and the `analysis_options.yaml` baseline list. Builder picks file splits (one file per repo/service vs combined) as long as `sancta_via_liturgical_calendar/test/:1` and `sancta_via_novena_companion/test/:1` each gain coverage and `melos run analyze` stays gated as designed.

---
Approved by: (awaiting)
