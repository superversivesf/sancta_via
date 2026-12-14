# Journey Goldens — Design (Widget Journeys + Golden Snapshots)

**Intent:** Give a solo maintainer confidence that 7 offline Catholic apps work *and* look right on user paths he never takes himself (Prayer category tap with empty query, Novena PIN fail-open, Saint type-ahead). Prove whole-task flows, not just unit boot-smoke.

**Why now:** 15-commit consult sweep (`4b345c3..be956c2`) made `melos run analyze` + `melos run test` green and `build-release.sh:1` gated, but field bugs still land in non-dogfooded paths. Deep journeys catch what dogfooding can’t, before Play 12×14 closed-testing review and F-Droid 7-MR queue (`!58973..!58979` `success` on fork, `no-pipeline` on target).

## Goals
- 3–5 widget journeys per app (21–35 total) that pump the real `ProviderScope` app with `currentDateProvider` override + `SharedPreferences.setMockInitialValues` + `sqflite_common_ffi` + `saintRepositoryProvider.overrideWithValue(fixtureDb)`, drive `go_router` through a full task, assert state + navigation + error surface.
- One golden per journey screen (light + `ColorIntensity.vibrant` + `ThemeMode.dark` triplet where liturgical theming applies) via `matchesGoldenFile('goldens/<screen>_<variant>.png')` — contemplative padding, `RationaleBadge`, `SaintImage 56×112`, overflow 112px guard.
- Runs as `flutter test` on Ubuntu in CI (`melos run test` + `dart format --set-exit-if-changed`), no device, no `pumpAndSettle` hang (use canonical `test/helpers/pump.dart:1` `pumpUntil`).

## Non-goals
- `integration_test` on device/emulator (approach 3) — most realistic but 10× slower, needs `fastlane` emulator lane, flaky for PRs.
- One-app mega suite only — must cover all 7 `sancta_via_*` apps (Bible, Confession, Prayer, Saint, Devotionals, Liturgical Calendar, Novena) even if some get fewer journeys.
- Re-testing library units already covered by `sancta_via_bible_data`, `sancta_via_saint_data` etc.

## Anti-goals
- `flutter pub run` — use `dart run`.
- New runtime dependencies; no `golden_toolkit` if `matchesGoldenFile` suffices.
- Breaking `GoRouter` `redirect` contract (`/error` vs `null`) or `AppLogger.error 4-arity`.

## Constraints
Single quotes, trailing commas, `sort_pub_dependencies`, `implicit-casts: false`, `implicit-dynamic: false`, `prefer_final_*`, `prefer_const_*`, `use_key_in_widget_constructors`, `AppLogger.error(message, e, stackTrace, tag)`, repository `instance` + nullable `_cachedData`, `pubspec +N` monotonic, `set -euo pipefail` for `build-release.sh`.

## Approaches Considered
- **1 Widget journeys only** — fast, CI-friendly, proves works not looks.
- **2 Widget journeys + goldens (chosen)** — same journeys plus `matchesGoldenFile` for “looks right”; stays `flutter test`, catches theming overflow; needs `flutter test --update-goldens` workflow. *Why chosen:* user asked for both, and existing `sancta_via_shared_ui/test/widgets/liturgical_color_preview_test.dart:1` + `pumpUntil` already prove harness.
- **3 integration_test on device** — most realistic, covers `flutter_secure_storage` + `flutter_timezone` wall-clock, but slow/flaky, rejected for PR gate.

## How They Decided
- Goldens: `matchesGoldenFile` (Flutter SDK) not `golden_toolkit` — keeps CI on vanilla `flutter test`.
- Journeys: `test/journeys/<app>_<flow>_test.dart` under each app’s `test/` (mirrors `lib/` + `test/journeys` for discoverability), each file owns its `ProviderScope` wiring and re-uses `test/helpers/saint_fixture_db.dart` / `platform_mocks.dart`.
- Variant matrix: light + vibrant + dark where `liturgicalColorPreview` or `colorIntensity` applies; else light only.

## Builder Decisions (your call, per check)
- **Pump bound:** Full `MyApp` via `ProviderScope` + `GoRouter` + `test/helpers/platform_mocks.dart` (`path_provider`, `SharedPreferences.setMockInitialValues`, `sqflite_common_ffi` `databaseFactoryFfi` + `sqfliteFfiInit()`); secure_storage/timezone mocked via `flutter_secure_storage` `setMockMethodCallHandler` and `fake_async` with `currentDateProvider` override — not device. Reason: harness must prove `redirect`/`LoadErrorCard` without `integration_test` flake.
- **Overflow guard:** Golden at `textScaleFactor: 1.12` + small viewport `360×640` plus `pumpUntil` assertion that `RenderFlex overflowed` never appears — both, not one.
- **Fixture data:** Saint via `test/helpers/saint_fixture_db.dart:1`; Bible/Prayer/Devotionals/etc. via existing `assets/` DBs + `sqflite_common_ffi` in-memory seed (no new curated fixtures needed for V1; builder mines `sancta_via_bible_data/assets/` if needed).
- **Novena PIN:** Canonical is `fail-closed` (`sancta_via_novena_companion/lib/config/routes.dart:153` `PinStatus.error → /error`, `auth_screen` `go('/error')`) — not fail-open. Intent line fixed.

## What's Left to Builder
Exact flow list per app (e.g., `saint: search farmers → tap → detail patronages → back filtered`, `prayer: search + category empty → category results`, `novena: PIN fail-closed redirect`), golden file naming under `goldens/`, and `melos.yaml` `test:goldens` script alias.

---
**Customer decisions 2026-12-15:**
- Goldens: **blocking PR gate** on same `melos run test` job (easy fix is `flutter test --update-goldens` + commit; branch protection requires gate; `build-release.sh:1` also gates on goldens)
- V1 scope: **proof-of-concept with Saint + Prayer + Bible (3 apps, 9–15 journeys + goldens) as reference, CI gate enforced immediately, then expand to remaining 4 apps as quickly as possible** (not atomic 7-app big-bang)
- Goldens verbosity: **verbose — per route visited inside each journey × light/vibrant/dark** (e.g., 3 screens × 3 variants = 9 PNGs/journey ≈ 90–135 PNGs for V1, storage cheap)

Approved by: Jason 2026-12-15

**Calls I made (check while reading):**
- Pump bound: full `MyApp` via `ProviderScope` + `GoRouter` + `platform_mocks.dart` (not harness)
- Overflow guard: golden at 360×640 + `pumpUntil` assertion (both)
- Fixture data: reuse `assets/` DBs + `sqflite_common_ffi` in-memory, no new curated fixtures for V1
- Novena PIN: fail-closed canonical (intent line fixed)
