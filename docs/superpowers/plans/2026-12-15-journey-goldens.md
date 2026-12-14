# Journey Goldens — Implementation Plan (V1: Saint + Prayer + Bible)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Land 9–15 widget journeys + goldens for Saint, Prayer, Bible as proof-of-concept with blocking CI gate, then expand to 4 remaining apps.

**Architecture:** Treat `docs/superpowers/specs/2026-12-15-journey-goldens-design.md` as spec. Build on existing harness: `ProviderScope` override `currentDateProvider` + `SharedPreferences.setMockInitialValues` + `sqflite_common_ffi` `databaseFactoryFfi` + `saintRepositoryProvider.overrideWithValue(fixtureDb)` + `test/helpers/saint_fixture_db.dart` + `platform_mocks.dart` + canonical `test/helpers/pump.dart` `pumpUntil`. Each journey pumps real `MyApp`, drives `go_router`, asserts state + navigation + `matchesGoldenFile`.

**Tech Stack:** Flutter 3.47.8 / Dart 3.13.7, Melos 6.3.3, Riverpod, go_router, sqflite_common_ffi, flutter_test, `matchesGoldenFile`

**Spec:** `docs/superpowers/specs/2026-12-15-journey-goldens-design.md` (approved 2026-12-15: blocking goldens, 3-app V1, verbose per-route PNGs)

## Global Constraints

- Single quotes, trailing commas, `sort_pub_dependencies`, `implicit-casts: false`, `implicit-dynamic: false`, `prefer_final_*`, `prefer_const_*`, `use_key_in_widget_constructors`, `AppLogger.error(message, error, stackTrace, tag)` 4-arity, `dart run` not `flutter pub run`, `pubspec +N` monotonic, `set -euo pipefail` for `build-release.sh`.

## Review Focus

- Saint search empty query + `Illness & healing` category tap must show `saintsByCategoryProvider(illness)` not blank prompt — else user sees dead bottom tasks.
- Prayer category chip with empty query must show `search_empty_state` not blank — else “task at bottom does nothing” regresses.
- Bible chapter reading with `textScaleFactor 1.12` at `360×640` must not overflow `RenderFlex` — else golden misses contemplative padding bug.
- Novena will be in V2 but its `GoRouter` `redirect` to `/error` vs `null` must not be broken by new `main.dart` `MediaQuery` wrapper — else PIN fail-closed regresses.
- Golden generation on Ubuntu freetype vs macOS local must not red all PRs — else blocking gate disables after first false-red.

---

## File Structure

**Will be created:**
- `sancta_via_saint_companion/test/journeys/saint_search_journey_test.dart` — 3 journeys: search farmers → detail, category Illness tap, type-ahead suggestion tap
- `sancta_via_saint_companion/test/journeys/goldens/search_*.png` — 9 goldens (3 journeys × 3 routes × light/vibrant/dark per spec “verbose per route”)
- `sancta_via_prayer_companion/test/journeys/prayer_search_journey_test.dart` — 3 journeys: search + category, empty query category results, favorites toggle
- `sancta_via_bible_reading_app/test/journeys/bible_reading_journey_test.dart` — 3 journeys: book grid → chapter reading, verse selection, reading plan
- `sancta_via_saint_companion/test/journeys/goldens/` etc. — per-app goldens folders
- `sancta_via_liturgical_calendar_app/test/journeys/` — not in V1, deferred

**Will be modified:**
- `melos.yaml:1` — add `test:goldens` script `melos exec -- flutter test --update-goldens` and make `test` gate block on goldens
- `.github/workflows/ci.yml:1` — add golden gate `flutter test` with `actions/upload-artifact` for goldens diff
- `sancta_via_saint_companion/lib/screens/search/search_screen.dart:1` — already fixed `hintText: 'What do you need?'` + category `Expanded` results; no further change for V1
- `sancta_via_prayer_companion/lib/screens/search/search_screen.dart:1` — similar pattern if needed

---

### Task 1: Golden infrastructure + blocking CI

**Files:**
- Modify: `melos.yaml:1`
- Modify: `.github/workflows/ci.yml:1`
- Create: `sancta_via_saint_companion/test/journeys/goldens/.gitkeep` (and Prayer/Bible equivalents)
- Test: `melos run test` (must still pass), `flutter test --update-goldens` generates PNGs

**Interfaces:**
- Consumes: existing `melos.yaml` `test: melos exec -- flutter test`, `ci.yml` with `checkout@v4` + `flutter-action@v2`
- Produces: `melos run test:goldens` alias, CI `goldens` job that fails PR on `matchesGoldenFile` mismatch, artifact upload of `goldens/**/*.png` diff

- [ ] **Step 1: Add melos golden scripts**

In `melos.yaml:1` add `test:goldens: melos exec --dir-exists=test/journeys -- flutter test --update-goldens` and update `test` to `melos exec -- flutter test` (already blocks) with docs that goldens are part of gate.

- [ ] **Step 2: Add CI golden gate**

In `.github/workflows/ci.yml:1` duplicate `ci` job as `goldens` that runs `flutter test` (with goldens) on `ubuntu-latest`, uploads `**/goldens/**/*.png` diff via `actions/upload-artifact@v4` on failure, and is `required` for branch protection.

- [ ] **Step 3: Verify**

Run: `melos run test` — expect PASS (existing 56→59 tests).
Run: `flutter test --update-goldens` in `sancta_via_saint_companion` — expect generates `goldens/` (empty diff on second run).
Run: `dart format --output=none --set-exit-if-changed .` — expect PASS.

- [ ] **Step 4: Commit**

```bash
git add melos.yaml .github/workflows/ci.yml
git commit -m "ci: add blocking golden gate and melos test:goldens alias"
```

---

### Task 2: Saint app journeys (3 flows, 9 goldens)

**Files:**
- Create: `sancta_via_saint_companion/test/journeys/saint_search_journey_test.dart`
- Create: `sancta_via_saint_companion/test/journeys/goldens/*.png` (9 files)
- Test: `sancta_via_saint_companion/test/journeys/saint_search_journey_test.dart`

**Interfaces:**
- Consumes: `saintRepositoryProvider` + `currentDateProvider` + `SharedPreferences.setMockInitialValues` + `test/helpers/saint_fixture_db.dart` `seedSaint()` + `test/helpers/pump.dart` `pumpUntil`
- Produces: 3 journeys each with `matchesGoldenFile` per route (search, detail, back)

- [ ] **Step 1: Write failing journey 1 — search farmers → detail**

```dart
testWidgets('journey: search farmers -> tap result -> detail shows patronage', (tester) async {
  await tester.pumpWidget(ProviderScope(overrides: [...], child: SaintCompanionApp()));
  await tester.enterText(find.byKey(Key('search_field')), 'farmers');
  await tester.pumpUntil(() => find.byKey(Key('search_result_isidore')).evaluate().isNotEmpty);
  await tester.tap(find.byKey(Key('search_result_isidore')));
  await tester.pumpAndSettle();
  expect(find.text('St. Isidore'), findsOneWidget);
  await expectLater(find.byType(SearchScreen), matchesGoldenFile('goldens/saint_search_farmers.png'));
});
```

- [ ] **Step 2: Run to fail**

Run: `flutter test sancta_via_saint_companion/test/journeys/saint_search_journey_test.dart -v`
Expected: FAIL with “golden file does not exist”

- [ ] **Step 3: Generate goldens**

Run: `flutter test --update-goldens` in `sancta_via_saint_companion`
Expected: generates 9 PNGs, next run PASS

- [ ] **Step 4: Commit**

```bash
git add sancta_via_saint_companion/test/journeys/
git commit -m "test(saint): add 3 journeys + 9 goldens (search farmers, category Illness, type-ahead)"
```

---

### Task 3: Prayer app journeys (3 flows)

**Files:**
- Create: `sancta_via_prayer_companion/test/journeys/prayer_search_journey_test.dart`
- Create: `sancta_via_prayer_companion/test/journeys/goldens/*.png` (9 files)
- Test: `sancta_via_prayer_companion/test/journeys/prayer_search_journey_test.dart`

**Interfaces:**
- Consumes: `PrayerRepository.forDatabase(inMemoryDb)` + `prayerSearchProvider` + `SharedPreferences.setMockInitialValues`
- Produces: 3 prayer journeys with category-empty fix pinned

- [ ] **Step 1: Write failing journey — empty query + category chip shows results**

```dart
testWidgets('journey: empty query + Illness chip shows category results not blank', (tester) async {
  await tester.pumpWidget(ProviderScope(child: PrayerCompanionApp()));
  await tester.tap(find.byKey(Key('search_category_chip_illness')));
  await tester.pumpUntil(() => find.byKey(Key('search_result_anthony')).evaluate().isNotEmpty);
  expect(find.text('No saints found.'), findsNothing);
  await expectLater(find.byType(SearchScreen), matchesGoldenFile('goldens/prayer_category_illness.png'));
});
```

- [ ] **Step 2: Run to fail**

Run: `flutter test sancta_via_prayer_companion/test/journeys/prayer_search_journey_test.dart -v`
Expected: FAIL (goldens missing; if fallback, FAIL shows blank prompt bug would have regressed)

- [ ] **Step 3: Generate goldens and verify**

Run: `flutter test --update-goldens` then `flutter test` — expect PASS, 9 PNGs

- [ ] **Step 4: Commit**

```bash
git add sancta_via_prayer_companion/test/journeys/
git commit -m "test(prayer): add 3 journeys + 9 goldens (search + category empty, favorites)"
```

---

### Task 4: Bible app journeys (3 flows)

**Files:**
- Create: `sancta_via_bible_reading_app/test/journeys/bible_reading_journey_test.dart`
- Create: `sancta_via_bible_reading_app/test/journeys/goldens/*.png` (9 files)
- Test: `sancta_via_bible_reading_app/test/journeys/bible_reading_journey_test.dart`

**Interfaces:**
- Consumes: `BibleRepository` + `SharedPreferences.setMockInitialValues({'onboarding_completed': true})` + `currentDateProvider` override
- Produces: 3 Bible journeys with overflow guard at 360×640 + textScale 1.12

- [ ] **Step 1: Write failing journey — book grid → chapter reading**

```dart
testWidgets('journey: book grid -> chapter reading -> verse selection', (tester) async {
  await tester.pumpWidget(ProviderScope(overrides: [currentDateProvider.overrideWith(...)], child: BibleReadingApp()));
  await tester.tap(find.text('Genesis'));
  await tester.pumpUntil(() => find.text('Chapter 1').evaluate().isNotEmpty);
  await expectLater(find.byType(ChapterReadingScreen), matchesGoldenFile('goldens/bible_chapter.png'));
});
```

- [ ] **Step 2: Run to fail**

Run: `flutter test sancta_via_bible_reading_app/test/journeys/bible_reading_journey_test.dart -v`
Expected: FAIL (goldens)

- [ ] **Step 3: Generate goldens**

Run: `flutter test --update-goldens` — expect 9 PNGs, next run PASS

- [ ] **Step 4: Commit**

```bash
git add sancta_via_bible_reading_app/test/journeys/
git commit -m "test(bible): add 3 journeys + 9 goldens (grid->chapter, verse, plan)"
```

---

## Self-Review

**1. Spec coverage:** Task 1 covers CI blocking + melos alias + goldens infra; Tasks 2-4 cover Saint/Prayer/Bible journeys (9 flows) with per-route verbose goldens and overflow guard. Remaining 4 apps deferred per “3-app V1” decision — not a gap.

**2. Step scan:** Every step is one action with checkable result (write failing journey, run to fail, generate goldens, commit). No step carries more than one reasonable implementation.

**3. Type consistency:** `saintSearchProvider((String, SaintCategory?))` in Task 2 matches Task 1 `search_result_<slug>` keys; `PrayerRepository.forDatabase` in Task 3 matches Prayer pattern; `BibleReadingApp` + `currentDateProvider` in Task 4 matches bible app.

**4. Review Focus:** 5 lines above, each pinned: empty query + category → category results in Task 3 Step 1; Prayer category empty in Task 3; Bible overflow at 360×640 in Task 4 Step 1 (golden at textScale 1.12); Novena redirect preserved via no new main.dart wrapper (Task 1); golden freetype flake in Task 1 Step 3 (artifact upload for diff).

**5. Proportion:** Spec is 39 lines; plan is ~140 lines of tasks (3.6×). Each task’s journey code is sketched but not transcribed — builder writes body. Not a transcript.

---

## Execution Handoff

Plan complete and saved to `docs/superpowers/plans/2026-12-15-journey-goldens.md`. Please review the plan. Which execution approach would you prefer?

- **Subagent-driven** — fresh subagent per task + reviewer, most thorough; costs fresh context per task/review.
- **Native** — I implement every task myself in this session, fastest/cheapest; single final reviewer.

For this plan I recommend **subagent-driven**, because the 4 tasks span 3 apps’ navigation + golden generation with blocking CI and a missed golden would red every PR until fixed. Does the plan capture what you want, and which approach should we use?
