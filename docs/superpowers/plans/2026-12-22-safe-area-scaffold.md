# SafeAreaScaffold Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace all 69 `Scaffold` call sites across the seven Sancta Via apps with one shared `SafeAreaScaffold` that applies safe-area insets by default.

**Architecture:** A single `StatelessWidget` facade in `sancta_via_shared_ui` that composes a real `Scaffold` and wraps `body` in a plain `SafeArea()`. Correctness comes from `Scaffold` already removing from the body's `MediaQuery` whatever an `AppBar` or `bottomNavigationBar` consumes, so `SafeArea` adds exactly the uncovered edges without any caller-supplied flags. All seven apps already depend on `sancta_via_shared_ui`; no pubspec changes.

**Tech Stack:** Flutter, Dart 3.9 (workspace SDK `^3.9.2`), `flutter_test`, melos workspace.

**Spec:** `docs/superpowers/specs/2026-12-22-safe-area-scaffold-design.md`

## Global Constraints

- Dart style per `analysis_options.yaml`: single quotes, trailing commas on every call, explicit types (no `var`, no implicit dynamic), `super.key`, `const` constructors where possible.
- Import order: SDK, then packages, then relative; blank line between groups.
- No new package dependencies. No pubspec edits anywhere.
- Do NOT touch any `lib/previews/` file in any app.
- Do NOT touch `sancta_via_prayer_companion/bin/`, `lib/src/ingest/`, `lib/database/`, `assets/`, or `test/ingest/` — those hold unrelated uncommitted work.
- Do NOT fix the two pre-existing reds: the unused import in `prayer_companion/bin/prayer_ingest.dart`, and `devotionals/test/content/routine_packs_test.dart` mapping drift. They are out of scope and must be left failing exactly as they are.
- Modal bottom sheets (`showModalBottomSheet`) are out of scope and keep their current `SafeArea`.
- Commit style matches the existing log: conventional commits with a scope, e.g. `refactor(shared-ui): add SafeAreaScaffold`.

## Migration Recipe

Every migration task applies this recipe. Tasks name the files; they do not repeat the recipe.

1. Add `import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';` if the file does not already import the barrel. If it already imports it with `hide AppLogger`, leave that form alone.
2. Change the constructor call `Scaffold(` to `SafeAreaScaffold(`.
3. Unwrap a manual `SafeArea(...)` or `SafeArea(top: false, ...)` **only when its child chain leads directly to the `body:` widget**. Delete the `SafeArea` and its `top:`/`bottom:` arguments; the wrapper now owns that inset. Also delete any comment that explained the removed flags.
4. Leave alone any `SafeArea` that wraps an **inner** widget: an action bar inside the body `Column`, a sheet child, a dialog child. Those add zero padding once the outer inset is consumed and are not part of this idiom.
5. `safeArea: false` is used by exactly two screens, both in `novena_companion`: `lib/features/auth/views/pin_auth_screen.dart` and `lib/features/settings/views/pin_setup_screen.dart`. Both paint a full-screen `LinearGradient`; insetting them would leave the edge unpainted. Add a one-line comment saying so.
6. After editing, in that package: `flutter analyze --no-fatal-infos lib` must exit 0, and `flutter test` must be as green as it was before the task. Run `dart format` on the files edited.
7. `grep -n "SafeArea(" <edited files>` and confirm every remaining hit wraps an inner widget, per step 4.

## Review Focus

Inputs and conditions the spec implies but that no single task's tests fully cover, most likely to bite a user first:

1. **`bottomNavigationBar` plus an explicit scroll padding** (devotionals onboarding, devotional `_AppShell`) — must not double-inset. Pinned by a test in Task 1.
2. **Keyboard open on a search screen** (prayer, calendar, bible search) — body must shrink above the keyboard rather than hide behind it. Pinned by a `viewInsets` test in Task 1.
3. **Null `body`** — a `Scaffold` used only for its `appBar` must not throw. Pinned by a test in Task 1.
4. **Landscape with a side notch** — left/right insets must reach the body. Pinned by a test in Task 1; all seven apps declare landscape in `Info.plist`.
5. **A leftover nested `SafeArea` after migration** — silently doubles one screen's inset. Caught by recipe step 7 in every migration task.

---

### Task 1: `SafeAreaScaffold` widget, tests, and barrel export

**Files:**
- Create: `sancta_via_shared_ui/lib/src/widgets/safe_area_scaffold.dart`
- Create: `sancta_via_shared_ui/test/widgets/safe_area_scaffold_test.dart`
- Modify: `sancta_via_shared_ui/lib/sancta_via_shared_ui.dart` (add one export line under the existing widgets block)

**Interfaces:**
- Consumes: nothing from earlier tasks.
- Produces: `class SafeAreaScaffold extends StatelessWidget` with the const constructor `SafeAreaScaffold({Key? key, PreferredSizeWidget? appBar, Widget? body, Widget? bottomNavigationBar, Widget? floatingActionButton, Color? backgroundColor, bool safeArea = true})`, exported from the package barrel. Every later task uses only this.

- [ ] **Step 1: Write the failing tests**

In `sancta_via_shared_ui/test/widgets/safe_area_scaffold_test.dart`, five `testWidgets` cases. Use a fixed surface by pumping `MaterialApp(home: MediaQuery(data: ..., child: ...))` with `size: const Size(800, 600)` and the insets each case names; give the body `key: const Key('body')` so its rect can be read with `tester.getRect`.

Assertions, exactly:

1. `'body clears the bottom and lateral insets'` — `padding: EdgeInsets.only(left: 44, right: 44, bottom: 34)`; expect `rect.left == 44.0`, `rect.right == 756.0`, `rect.bottom == 566.0`.
2. `'a bottom navigation bar takes the bottom inset, not the body'` — same padding plus `bottomNavigationBar: SizedBox(height: 56)`; expect `rect.bottom == 544.0` (Scaffold zeroes the body's bottom padding when a bar is present, so the SafeArea adds nothing).
3. `'a null body does not throw'` — `SafeAreaScaffold(appBar: AppBar(title: const Text('x')))`; expect `tester.takeException()` is null and `find.text('x')` is found.
4. `'a keyboard inset shrinks the body'` — `padding: EdgeInsets.only(bottom: 34)` and `viewInsets: EdgeInsets.only(bottom: 300)`; expect `rect.bottom == 300.0`.
5. `'safeArea: false leaves the body uninset'` — same padding as case 1 with `safeArea: false`; expect `rect.left == 0.0`, `rect.bottom == 600.0`.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `cd sancta_via_shared_ui && flutter test test/widgets/safe_area_scaffold_test.dart`
Expected: FAIL — `SafeAreaScaffold` is not defined.

- [ ] **Step 3: Implement the widget**

In `sancta_via_shared_ui/lib/src/widgets/safe_area_scaffold.dart`:

```dart
class SafeAreaScaffold extends StatelessWidget {
  const SafeAreaScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.backgroundColor,
    this.safeArea = true,
  });
```

`build` returns a `Scaffold` passing all five slots through, with `body` wrapped as `safeArea && body != null ? SafeArea(child: body!) : body`. Document the class with a two-line doc comment stating that `Scaffold` already strips the insets an `AppBar` or `bottomNavigationBar` consumes, so no `top:`/`bottom:` flags are needed. Do not forward `resizeToAvoidBottomInset`; nothing uses it.

- [ ] **Step 4: Add the barrel export**

In `sancta_via_shared_ui/lib/sancta_via_shared_ui.dart`, add `export 'src/widgets/safe_area_scaffold.dart';` inside the existing `// Shared UI components - Settings` neighbourhood of widget exports.

- [ ] **Step 5: Run the tests to verify they pass**

Run: `cd sancta_via_shared_ui && flutter test test/widgets/safe_area_scaffold_test.dart`
Expected: PASS, 5 tests.

- [ ] **Step 6: Analyze and format**

Run: `cd sancta_via_shared_ui && dart format lib/src/widgets/safe_area_scaffold.dart test/widgets/safe_area_scaffold_test.dart lib/sancta_via_shared_ui.dart && flutter analyze --no-fatal-infos lib test`
Expected: exit 0. Pre-existing infos in this package (RadioListTile deprecations, `Color.alpha`) are tolerated; new ones are not.

- [ ] **Step 7: Commit**

```bash
git add sancta_via_shared_ui/lib/src/widgets/safe_area_scaffold.dart sancta_via_shared_ui/test/widgets/safe_area_scaffold_test.dart sancta_via_shared_ui/lib/sancta_via_shared_ui.dart
git commit -m "feat(shared-ui): add SafeAreaScaffold and its tests"
```

---

### Task 2: Migrate `sancta_via_shared_ui`'s own screens

**Files:**
- Modify: `sancta_via_shared_ui/lib/components/privacy_policy_screen.dart` (1 site)
- Modify: `sancta_via_shared_ui/lib/components/support_screen.dart` (1 site)
- Modify: `sancta_via_shared_ui/lib/src/examples/unified_settings_screen.dart` (2 sites)

**Interfaces:**
- Consumes: `SafeAreaScaffold` from Task 1, via a relative import (`../src/widgets/safe_area_scaffold.dart` or `safe_area_scaffold.dart` from `src/examples/`) — inside the package, not the barrel.
- Produces: nothing later tasks depend on.

- [ ] **Step 1: Apply the Migration Recipe to all four sites**

`privacy_policy_screen.dart` and `support_screen.dart` each currently have `body: SafeArea(top: false, child: SingleChildScrollView(...))` — recipe step 3 removes that `SafeArea`. `unified_settings_screen.dart` already has `SafeArea(top: false)` around a `ListView`.

- [ ] **Step 2: Verify**

Run: `cd sancta_via_shared_ui && flutter analyze --no-fatal-infos lib test` → exit 0, and `flutter test` → green.

- [ ] **Step 3: Commit**

```bash
git commit -m "refactor(shared-ui): route shared screens through SafeAreaScaffold"
```

---

### Task 3: Migrate `sancta_via_saint_companion` (9 sites, 8 files)

**Files:** `lib/config/routes.dart`, `lib/screens/settings/settings_screen.dart`, `lib/screens/home/home_screen.dart`, `lib/screens/favorites/favorites_screen.dart`, `lib/screens/saint_detail/saint_detail_screen.dart`, `lib/screens/search/search_screen.dart`, `lib/screens/categories/category_detail_screen.dart` (2 sites), `lib/screens/categories/categories_screen.dart`

**Interfaces:**
- Consumes: `SafeAreaScaffold` via `import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';`.
- Produces: the pattern every later app copies; if the recipe needs amending, amend it here.

- [ ] **Step 1: Apply the Migration Recipe to all 9 sites**

Six of these already carry `SafeArea(top: false)`; recipe step 3 removes those wrappers. `saint_detail_screen.dart`'s `SafeArea` wraps a `.when(...)` covering all branches — unwrap it the same way.

- [ ] **Step 2: Verify**

Run: `cd sancta_via_saint_companion && flutter analyze --no-fatal-infos lib` → exit 0; `flutter test` → green (was green before this task).

- [ ] **Step 3: Commit**

```bash
git commit -m "refactor(saint): use SafeAreaScaffold on every screen"
```

---

### Task 4: Migrate `sancta_via_liturgical_calendar_app` (5 sites, 5 files)

**Files:** `lib/config/routes.dart`, `lib/screens/settings/settings_screen.dart`, `lib/screens/day_detail/day_detail_screen.dart`, `lib/screens/calendar/calendar_screen.dart`, `lib/screens/search/search_screen.dart`

**Interfaces:**
- Consumes: `SafeAreaScaffold` via the barrel.
- Produces: nothing later tasks depend on.

- [ ] **Step 1: Apply the Migration Recipe to all 5 sites**

Two carry `SafeArea(top: false)`; remove those. `settings_screen.dart` has two pre-existing `prefer_const` infos at line ~116 — leave them; do not opportunistically fix.

- [ ] **Step 2: Verify**

Run: `cd sancta_via_liturgical_calendar_app && flutter analyze --no-fatal-infos lib` → exit 0; `flutter test` → green.

- [ ] **Step 3: Commit**

```bash
git commit -m "refactor(calendar): use SafeAreaScaffold on every screen"
```

---

### Task 5: Migrate `sancta_via_prayer_companion` (7 sites, 7 files)

**Files:** `lib/config/routes.dart`, `lib/screens/settings/prayer_settings_screen.dart`, `lib/screens/home/home_screen.dart`, `lib/screens/prayer/prayer_list_screen.dart`, `lib/screens/prayer/prayer_detail_screen.dart`, `lib/screens/search/search_screen.dart`, `lib/screens/categories/categories_screen.dart`

**Interfaces:**
- Consumes: `SafeAreaScaffold` via the barrel.
- Produces: nothing later tasks depend on.

- [ ] **Step 1: Apply the Migration Recipe to all 7 sites**

`home_screen.dart`, `prayer_detail_screen.dart` and `prayer_settings_screen.dart` already carry `SafeArea(top: false)`; remove those. The `showModalBottomSheet` filter sheet in `prayer_list_screen.dart` keeps its `SafeArea` — it is not a scaffold.

**Warning:** do not run `dart format` across the package. It holds uncommitted ingest work; format only the seven files listed.

- [ ] **Step 2: Verify**

Run: `cd sancta_via_prayer_companion && flutter analyze --no-fatal-infos lib` → exit 0. Do NOT run `flutter analyze .` (it fails on the pre-existing `bin/` warning) and do not treat that failure as this task's problem. Run `flutter test`; the ingest tests are part of the uncommitted work and may fail for their own reasons — record what fails and confirm it is unchanged from before the task.

- [ ] **Step 3: Commit**

```bash
git commit -m "refactor(prayer): use SafeAreaScaffold on every screen"
```

---

### Task 6: Migrate `sancta_via_devotionals` (9 sites, 7 files)

**Files:** `lib/config/routes.dart` (2 sites), `lib/screens/home/today_screen.dart`, `lib/screens/progress/progress_screen.dart`, `lib/screens/practice/practice_screen.dart`, `lib/screens/practice/program_detail_screen.dart`, `lib/screens/practice/enroll_screen.dart`, `lib/screens/onboarding/onboarding_screen.dart`, `lib/screens/session/session_player_screen.dart`

**Interfaces:**
- Consumes: `SafeAreaScaffold` via the barrel.
- Produces: nothing later tasks depend on.

- [ ] **Step 1: Apply the Migration Recipe to all 9 sites**

`_AppShell` in `config/routes.dart` has a `bottomNavigationBar` and must stay `bottom`-safe: the wrapper handles that, so pass the bar through unchanged. `onboarding_screen.dart` currently has `SafeArea(top: false, bottom: false, child: Stack(...))` plus a comment block explaining it — recipe step 3 removes the `SafeArea` and that comment. `session_player_screen.dart` has `SafeArea(top: false, child: switch (...))` — remove it.

- [ ] **Step 2: Verify**

Run: `cd sancta_via_devotionals && flutter analyze --no-fatal-infos lib` → exit 0. Run `flutter test`; `test/content/routine_packs_test.dart` fails for the pre-existing mapping drift — confirm that is the only failure and that it is unchanged.

- [ ] **Step 3: Commit**

```bash
git commit -m "refactor(devotionals): use SafeAreaScaffold on every screen"
```

---

### Task 7: Migrate `sancta_via_confession_companion` (10 sites, 8 files)

**Files:** `lib/config/routes.dart`, `lib/features/examination/views/examination_list_screen.dart`, `lib/features/examination/views/examination_intro_screen.dart`, `lib/features/examination/views/examination_summary_screen.dart` (2 sites), `lib/features/examination/views/completed_examinations_screen.dart`, `lib/features/examination/views/examination_questions_screen.dart` (2 sites), `lib/features/examination/views/completed_examination_detail_screen.dart`, `lib/screens/home/home_screen.dart`

**Interfaces:**
- Consumes: `SafeAreaScaffold` via the barrel.
- Produces: nothing later tasks depend on.

- [ ] **Step 1: Apply the Migration Recipe to all 10 sites**

`examination_questions_screen.dart` and `examination_summary_screen.dart` each have a *second* `SafeArea` around their bottom action bar inside the body. That is an inner wrap: leave it, per recipe step 4. Only the outer body-level `SafeArea(top: false)` is removed. `examination_questions_screen.dart` also has a bare `const Scaffold(body: Center(child: CircularProgressIndicator()))` loading branch at line ~124 — convert it too; the wrapper's `SafeArea` is harmless around a spinner.

- [ ] **Step 2: Verify**

Run: `cd sancta_via_confession_companion && flutter analyze --no-fatal-infos lib` → exit 0; `flutter test` → green.

- [ ] **Step 3: Commit**

```bash
git commit -m "refactor(confession): use SafeAreaScaffold on every screen"
```

---

### Task 8: Migrate `sancta_via_bible_reading_app` (10 sites, 10 files)

**Files:** `lib/config/routes.dart`, `lib/screens/continue_reading/continue_reading_screen.dart`, `lib/screens/home/home_screen.dart`, `lib/screens/verse_selection/verse_selection_screen.dart`, `lib/screens/bible_search/bible_search_screen.dart`, `lib/screens/chapter/chapter_reading_screen.dart`, `lib/screens/bible_lookup/bible_lookup_screen.dart`, `lib/screens/chapter_selection/chapter_selection_screen.dart`, `lib/screens/reading_plan/reading_plan_screen.dart`, `lib/screens/onboarding/onboarding_screen.dart`

**Interfaces:**
- Consumes: `SafeAreaScaffold` via the barrel.
- Produces: nothing later tasks depend on.

- [ ] **Step 1: Apply the Migration Recipe to all 10 sites**

Nine of these already carry `SafeArea(top: false)`, some with the comment `// Let AppBar handle top` — remove both the wrapper and the comment. `chapter_reading_screen.dart` has the `SafeArea(top: false)` around a `GestureDetector`, not directly around a scroll view; unwrap it and let the wrapper own the inset. `onboarding_screen.dart` passes `backgroundColor:` — pass it through. `chapter_selection_screen.dart` and `verse_selection_screen.dart` have bottom action bars *inside* the `SafeArea` they currently have; after removing the outer wrapper, check whether each bar still sits inside a `SafeArea` of its own and add one **only** if the bar is the last thing in the body, per recipe step 4.

- [ ] **Step 2: Verify**

Run: `cd sancta_via_bible_reading_app && flutter analyze --no-fatal-infos lib` → exit 0; `flutter test` → green.

- [ ] **Step 3: Commit**

```bash
git commit -m "refactor(bible): use SafeAreaScaffold on every screen"
```

---

### Task 9: Migrate `sancta_via_novena_companion` (15 sites, 12 files)

**Files:** `lib/config/routes.dart` (2 sites), `lib/features/settings/views/privacy_policy_screen.dart`, `lib/features/settings/views/pin_setup_screen.dart`, `lib/features/settings/views/theme_preview_screen.dart`, `lib/features/home/views/home_screen.dart`, `lib/features/auth/views/pin_auth_screen.dart`, `lib/features/auth/views/auth_screen.dart`, `lib/features/novenas/views/active_novena_dashboard.dart` (2 sites), `lib/features/novenas/views/daily_novena_screen.dart` (2 sites), `lib/features/novenas/views/novena_detail_screen.dart`, `lib/features/novenas/views/novena_configuration_screen.dart`, `lib/features/novenas/views/novena_list_screen.dart`

**Interfaces:**
- Consumes: `SafeAreaScaffold` via the barrel.
- Produces: nothing later tasks depend on.

- [ ] **Step 1: Apply the Migration Recipe to all 15 sites**

Two opt out with `safeArea: false` and a one-line comment: `pin_auth_screen.dart` (no `appBar`, full-screen gradient) and `pin_setup_screen.dart` (gradient body). `privacy_policy_screen.dart` and `home_screen.dart` already have a full `SafeArea()` — remove it. `auth_screen.dart` and `pin_setup_screen.dart`'s loading branch are bare spinner bodies; convert them like any other. The `_PinLockoutBottomSheet` in `lib/widgets/pin_lockout_widget.dart` is a bottom sheet, not a scaffold — do not touch it.

- [ ] **Step 2: Verify**

Run: `cd sancta_via_novena_companion && flutter analyze --no-fatal-infos lib` → exit 0 (ignore the 6 pre-existing `Color.red/.green/.blue` deprecations in `test/color_intensity_test.dart`, which is not in `lib`). `flutter test` → green.

- [ ] **Step 3: Commit**

```bash
git commit -m "refactor(novena): use SafeAreaScaffold on every screen"
```

---

### Task 10: Document the idiom and run the whole-workspace gate

**Files:**
- Modify: `DESIGN_PATTERNS.md` (one short subsection under the UI/widgets material)

**Interfaces:**
- Consumes: everything above.
- Produces: nothing.

- [ ] **Step 1: Document the idiom**

Add a subsection titled `### Screen shells` stating: every screen uses `SafeAreaScaffold` from `sancta_via_shared_ui` instead of `Scaffold`; it applies the safe-area inset to `body` automatically, so do not add a manual `SafeArea` around `body`; the only opt-out is `safeArea: false` for a screen whose background must paint under the status bar; modal bottom sheets still need their own `SafeArea`.

- [ ] **Step 2: Confirm no bare Scaffold is left in app code**

Run: `grep -rn "Scaffold(" --include=*.dart sancta_via_*/lib | grep -v previews | grep -v "SafeAreaScaffold" | grep -v safe_area_scaffold.dart`
Expected: no output except the `Scaffold(` inside `safe_area_scaffold.dart` itself.

- [ ] **Step 3: Run the workspace gate**

Run: `cd /Users/jason/Repos/sancta_via && melos run analyze`
Expected: everything SUCCESS except `prayer_companion`, which fails on the pre-existing unused import in `bin/prayer_ingest.dart`. Confirm that is still the only failure.

Run: `melos run test`
Expected: everything green except `devotionals`' `content/routine_packs_test.dart`, unchanged from before this work.

Run: `dart format --output=none --set-exit-if-changed .`
Expected: the only reported files are the four in `sancta_via_prayer_companion`'s uncommitted ingest work.

- [ ] **Step 4: Commit**

```bash
git add DESIGN_PATTERNS.md
git commit -m "docs: record the SafeAreaScaffold screen-shell idiom"
```
