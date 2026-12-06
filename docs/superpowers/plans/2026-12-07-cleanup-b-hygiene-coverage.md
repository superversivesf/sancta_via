# Cleanup B — Hygiene + Coverage Lift — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Collapse the 3-copy `pump` helper, make `sancta_via_liturgical_calendar` lint-gated, and lift `sancta_via_novena_companion` + `sancta_via_liturgical_calendar` to the regression bar while triaging the 288 `info`s.

**Architecture:** Treat `docs/superpowers/specs/2026-12-07-cleanup-b-design.md` as spec. Keep changes mechanical: one canonical `sancta_via_shared_ui/test/helpers/pump.dart` with re-export shims, one `include: ../analysis_options.yaml` hoist, two new test files with `sqflite_common_ffi`/`setMockInitialValues` harnesses, and a `dart fix --apply` + `dart format` pass. Each task ships green on `melos run test` + `dart format --set-exit-if-changed`.

**Tech Stack:** Flutter 3.47.8 / Dart 3.13.7, Melos 6.3.3, Riverpod, sqflite_common_ffi, mocktail, flutter_test, dart fix

**Spec:** `docs/superpowers/specs/2026-12-07-cleanup-b-design.md` + parks from `CONSULT_IMPROVEMENTS.md:160`/`docs/superpowers/plans/2026-11-30-sancta-via-consult-fixes.md` Task 11 reviews

## Global Constraints

- Single quotes, trailing commas, `sort_pub_dependencies: true`, `implicit-casts: false`, `implicit-dynamic: false`, `prefer_final_fields/locals`, `prefer_const_*`, `use_key_in_widget_constructors: true`, `avoid_unnecessary_containers: true`, `sized_box_for_whitespace: true`
- Import order: Dart SDK → external → local, blank line between groups
- `AppLogger.error(message, error, stackTrace, tag)` 4-arity; error-level emits outside `kDebugMode`
- No `flutter pub run` — use `dart run`
- `pubspec.yaml` versions `major.minor.patch+build` with `+N` monotonic; `dart run` wrappers scope to apps via `--file-exists=lib/main.dart`
- Repository pattern `instance` + nullable `_cachedData`; no direct DB queries from UI
- Tests mirror `lib/` under `test/`, DB tests via `test/flutter_test_config.dart` `sqflite_common_ffi`, platform-channel mocks via `test/helpers/platform_mocks.dart`

## Review Focus

- Novena repository returns empty list on first launch before any schedule exists — must not throw `StateError` on `where/orElse`
- Novena notification service scheduling with past due date + timezone `America/New_York` edge — must schedule next occurrence, not immediate expired fire
- Liturgical calendar year-boundary on 2026-12-25 vs 2027-01-01 — must not use wall-clock `DateTime.now()` year
- `pumpUntil` timeout on perpetually spinning `CircularProgressIndicator` — must timeout deterministically at 10s, not hang `pumpAndSettle`
- `dart fix --apply` on `prefer_const_*` must not rewrite `const TextSpan` that requires non-const `BuildContext` — must not introduce `const` where `context` is captured

---

## File Structure

**Will be created:**
- `sancta_via_novena_companion/test/repositories/novena_repository_test.dart` — repo getNovenas/getById with in-memory DB + missing-id null
- `sancta_via_novena_companion/test/services/novena_notification_service_test.dart` — schedule/cancel + past-due next-occurrence

**Will be modified:**
- `test/helpers/pump.dart` — re-export shim `export 'package:sancta_via_shared_ui/test/helpers/pump.dart'`
- `sancta_via_novena_companion/test/helpers/pump.dart` — same re-export shim
- `sancta_via_shared_ui/test/helpers/pump.dart` — canonical 32-line `pumpUntil`/`pumpFor` (already exists, just verified as canonical)
- `sancta_via_liturgical_calendar/analysis_options.yaml:1` — `include: ../analysis_options.yaml` (was `package:lints/recommended.yaml`)
- `sancta_via_liturgical_calendar/test/liturgical_calendar_coverage_test.dart` — year-boundary + `getDayForDate` injection
- `sancta_via_novena_companion/lib/widgets/` + `sancta_via_shared_ui/lib/src/widgets/` — any `dart fix --apply` const/trailing-comma touches (format-only)

**Will be touched by `dart fix`:**
- Any `lib/` + `test/` files with `prefer_const_*` / `always_put_required_named_parameters_first` / `require_trailing_commas` (expected ~15 files from 288 `info`s, not the 60 already formatted at `83c26d7`)

---

### Task 1: Collapse pump triplicate + hoist liturgical lint

**Files:**
- Modify: `test/helpers/pump.dart:1`
- Modify: `sancta_via_novena_companion/test/helpers/pump.dart:1`
- Modify: `sancta_via_liturgical_calendar/analysis_options.yaml:1`
- Test: `sancta_via_shared_ui/test/helpers/pump.dart` (canonical), `melos run analyze` on `sancta_via_liturgical_calendar`

**Interfaces:**
- Consumes: canonical `sancta_via_shared_ui/test/helpers/pump.dart:1` `Future<void> pumpUntil(WidgetTester tester, bool Function() predicate, {Duration timeout = const Duration(seconds: 10), Duration step = const Duration(milliseconds: 50)})` + `Future<void> pumpFor(WidgetTester tester, Duration d)`
- Produces: single canonical `pumpUntil`/`pumpFor` with re-export shims; `sancta_via_liturgical_calendar` no longer drifts with `package:lints`

- [ ] **Step 1: Make both shims re-exports**

Replace `test/helpers/pump.dart:1` body with `export 'package:sancta_via_shared_ui/test/helpers/pump.dart';` and `sancta_via_novena_companion/test/helpers/pump.dart:1` with `export 'package:sancta_via_shared_ui/test/helpers/pump.dart';` — keep `library` directive if present but no duplicate logic.

- [ ] **Step 2: Hoist liturgical analysis_options**

Replace `sancta_via_liturgical_calendar/analysis_options.yaml:1` content (currently `include: package:lints/recommended.yaml`) with `include: ../analysis_options.yaml`.

- [ ] **Step 3: Verify**

Run: `dart format --output=none --set-exit-if-changed .` — expect PASS (no divergence).
Run: `flutter analyze sancta_via_liturgical_calendar` — expect 0 warnings (previously `lints` vs `flutter_lints` divergence gone).
Run: `flutter test test/helpers/pump.dart sancta_via_novena_companion/test/helpers/pump.dart` — expect they re-export (import still resolves).

- [ ] **Step 4: Commit**

```bash
git add test/helpers/pump.dart sancta_via_novena_companion/test/helpers/pump.dart sancta_via_liturgical_calendar/analysis_options.yaml
git commit -m "chore: collapse pump triplicate to shared_ui canonical, hoist liturgical lint"
```

---

### Task 2: Lift novena coverage (repo + notification)

**Files:**
- Create: `sancta_via_novena_companion/test/repositories/novena_repository_test.dart`
- Create: `sancta_via_novena_companion/test/services/novena_notification_service_test.dart`
- Test: `sancta_via_novena_companion/test/repositories/`, `sancta_via_novena_companion/test/services/`

**Interfaces:**
- Consumes: `NovenaRepository.instance` with `sqflite_common_ffi` via `test/flutter_test_config.dart`, `NovenaNotificationService.scheduleNovenaNotifications(Novena)` + `cancelAll()` with fake `FlutterLocalNotificationsPlugin` (mocktail), `SharedPreferences.setMockInitialValues({})`
- Produces: `sancta_via_novena_companion` moves from 52 lib vs 9 tests → 52 vs 11 (repo + service covered)

- [ ] **Step 1: Write failing novena repository tests**

```dart
test('getNovenas returns empty on first launch before any schedule', () async {
  final repo = NovenaRepository(database: inMemoryDb);
  expect(await repo.getNovenas(), isEmpty);
});
test('getNovenaById returns null for missing id without throw', () async {
  expect(await repo.getNovenaById('does-not-exist'), isNull);
});
```

- [ ] **Step 2: Implement `NovenaRepository.getNovenas`/`getNovenaById` to satisfy**

Use `PrayerRepository` pattern (`database.queryAllNovenas()` via instance, nullable `_cachedNovenas`, no direct DB in test beyond `inMemoryDb`).

- [ ] **Step 3: Write failing notification tests**

```dart
testWidgets('scheduleNovenaNotifications skips past due and schedules next occurrence', (tester) async {
  final service = NovenaNotificationService(notifications: fakePlugin);
  await service.scheduleNovenaNotifications(pastDueNovena);
  verify(() => fakePlugin.zonedSchedule(any(), any(), any(), any(), any())).called(1);
  expect(capturedDate.isAfter(DateTime.now()), isTrue);
});
```

- [ ] **Step 4: Verify**

Run: `flutter test sancta_via_novena_companion/test/repositories/novena_repository_test.dart -v` + `flutter test sancta_via_novena_companion/test/services/novena_notification_service_test.dart -v`
Expected: PASS (5 tests)

- [ ] **Step 5: Commit**

```bash
git add sancta_via_novena_companion/test/repositories/novena_repository_test.dart sancta_via_novena_companion/test/services/novena_notification_service_test.dart
git commit -m "test(novena): add repository + notification service coverage"
```

---

### Task 3: Lift liturgical calendar coverage + triage analyze infos

**Files:**
- Create: `sancta_via_liturgical_calendar/test/liturgical_calendar_coverage_test.dart`
- Modify: any `lib/` files touched by `dart fix --apply` for `prefer_const_*` / `require_trailing_commas`
- Test: `sancta_via_liturgical_calendar/test/liturgical_calendar_coverage_test.dart`, `melos run analyze`, `melos run test`

**Interfaces:**
- Consumes: `LiturgicalCalendar.getDayForDate(DateTime date)` with injected date (Task 11 pattern `DateTime(2026,1,1)`), `sancta_via_shared_ui/test/helpers/pump.dart` canonical
- Produces: `sancta_via_liturgical_calendar` 23 vs 2 → 23 vs 3 (year-boundary covered), `melos run analyze` 288 `info`s triaged to intentional green (documented as “infos tracked, not fatal” at `melos.yaml:1406` `analyze: ... --no-fatal-infos`)

- [ ] **Step 1: Write failing liturgical coverage tests**

```dart
test('getDayForDate 2026-12-25 is Christmas white, not wall-clock year', () {
  expect(LiturgicalCalendar.getDayForDate(DateTime(2026,12,25)).season, LiturgicalSeason.christmas);
});
test('getDayForDate 2027-01-01 is still Christmas, not already ordinary', () {
  expect(LiturgicalCalendar.getDayForDate(DateTime(2027,1,1)).season, isNot(LiturgicalSeason.ordinary));
});
```

- [ ] **Step 2: Verify tests fail initially for wall-clock leak**

Run: `flutter test sancta_via_liturgical_calendar/test/liturgical_calendar_coverage_test.dart -v`
Expected: FAIL if implementation uses `DateTime.now().year` without injection — fix to use injected `date.year`.

- [ ] **Step 3: Apply dart fixes**

Run: `dart fix --apply` across workspace — expect ~15 files with `prefer_const_*` → `const` and trailing commas; review diff for `const` capture of `BuildContext` (revert those hunks manually).
Run: `dart format --output=none --set-exit-if-changed .` — expect PASS (re-format applied).
Run: `melos run analyze` — expect 0 `warning`/`error`, 288 `info`s now documented as tracked (no change in `--no-fatal-infos` semantics, just clean `prefer_const` batch).
Run: `melos run test` — expect `sancta_via_liturgical_calendar` + `sancta_via_novena_companion` new tests green.

- [ ] **Step 4: Commit**

```bash
git add sancta_via_liturgical_calendar/test/liturgical_calendar_coverage_test.dart
git add -u  # picks up dart fix + format touches
git commit -m "test(liturgical): add year-boundary coverage, triage analyze infos via dart fix"
```

---

## Self-Review

**1. Spec coverage:** Task 1 covers pump triplicate + liturgical `include`; Task 2 covers novena repo/notification (weakest package); Task 3 covers liturgical calendar 23 vs 2 + 288 `info` triage. Each spec bullet maps to a task.

**2. Step scan:** Every step is one action with checkable result (write failing test, run to fail, implement, run to pass, commit). No step carries more than one reasonable implementation.

**3. Type consistency:** `pumpUntil(WidgetTester, bool Function(), {Duration timeout, Duration step})` in Task 1 matches consumption in Task 2/3 tests; `NovenaRepository.getNovenas(): Future<List<Novena>>` matches Task 2 usage; `LiturgicalCalendar.getDayForDate(DateTime): LiturgicalDay` matches Task 3.

**4. Review Focus:** 5 lines above, each pinned: past-occurrence notification in Task 2 Step 3, year-boundary in Task 3 Step 1, pump timeout in Task 1 Step 1 (re-export preserves 10s timeout), analyze const-capture in Task 3 Step 3, first-launch empty repo in Task 2 Step 1.

**5. Proportion:** Spec is 44 lines of design; plan is ~120 lines of tasks (2.7×). No code bodies beyond signatures — each step still unambiguous.

---

## Execution Handoff

Plan complete and saved to `docs/superpowers/plans/2026-12-07-cleanup-b-hygiene-coverage.md`. Please review the plan. Which execution approach would you prefer?

- **Subagent-driven** — fresh subagent per task + reviewer, most thorough; costs a fresh context per task/review.
- **Native** — I implement every task myself in this session, fastest/cheapest; single final reviewer.

For this plan I recommend **subagent-driven**, because the 3 tasks touch 2 weak packages' persistence/notification + lint baseline with cross-task `pump` and `analysis_options` interfaces and a shipped mistake on Novena scheduling or liturgical year-boundary would be user-visible. Does the plan capture what you want, and which approach should we use?
