# First Review Fix Batch Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the five approved Sancta Via correctness/accessibility workstreams releasable with regression coverage.

**Architecture:** Preserve the current Riverpod/repository structure. Centralize policy at the existing data boundaries: Bible canonical metadata, Devotionals progress writes, Confession repository completion, and shared text/theme construction. Keep each task independently testable.

**Tech Stack:** Flutter 3.50, Dart 3.14, Riverpod 2.x, GoRouter 15, sqflite_common_ffi tests, Flutter widget previews.

**Spec:** `docs/superpowers/specs/2026-12-08-first-review-fix-batch-design.md`

## Global Constraints

- Single quotes and trailing commas in all Dart code.
- No new runtime dependencies.
- Tests use real code; fakes only replace platform/storage boundaries.
- Do not edit generated liturgical data.
- Commit after each task.

## Review Focus

- Every collection book resolves in every bundled translation and chapter counts match the DB.
- Progress never decreases across book boundaries and never exceeds 1.0.
- A completion write failure survives restart and can be retried exactly once.
- Summary deep links with missing or mismatched sessions show a real destination, not a spinner.
- Platform text scale 1.0/1.5/2.0 composes with app scale and clamps correctly.

---

### Task 1: Restore the Novena test gate

**Files:**
- Modify: `sancta_via_novena_companion/test/helpers/pump.dart`
- Modify: `sancta_via_novena_companion/test/widget_test.dart`
- Test: `sancta_via_novena_companion/test/boot_smoke_test.dart`

**Interfaces:**
- Produces: local `pumpUntil(WidgetTester, bool Function(), {Duration timeout, Duration step})` helper.

- [ ] Replace the cross-package `test/` export with a local `pumpUntil` implementation copied from shared UI's test helper.
- [ ] Make `widget_test.dart` install the Novena platform mocks, clear SharedPreferences, and assert the actual home title.
- [ ] Run `flutter test test/widget_test.dart test/boot_smoke_test.dart`; expect all pass.
- [ ] Run the full Novena suite; expect all pass.
- [ ] Commit `fix: restore Novena test gate`.

### Task 2: Canonical Bible metadata and monotonic progress

**Files:**
- Create: `sancta_via_bible_data/lib/src/utils/bible_chapter_catalog.dart`
- Modify: `sancta_via_bible_data/lib/bible_data.dart`
- Modify: `sancta_via_bible_reading_app/lib/models/reading_plan.dart`
- Modify: `sancta_via_bible_reading_app/lib/providers/reading_plan_provider.dart`
- Test: `sancta_via_bible_data/test/bible_chapter_catalog_test.dart`
- Test: `sancta_via_bible_reading_app/test/reading_plan_metadata_test.dart`

**Interfaces:**
- Produces: `BibleChapterCatalog.forTranslation(BibleTranslation) -> Map<String, int>`, `BibleChapterCatalog.hasBook(String) -> bool`, `BibleChapterCatalog.chapterCount(String, BibleTranslation) -> int?`.
- Produces: `ReadingProgress.chapterCounts` persisted in JSON and `ReadingPlan.progressPercentage` based on completed chapters.

- [ ] Write failing catalog tests: `Song of Songs` absent, `Song of Solomon` present, Daniel 14, Esther cpdv 15/drc 16/engwebc 10.
- [ ] Write failing progress tests: start 0%, Genesis 1 completion >0, Psalms 150 to Proverbs 1 does not decrease, Proverbs 31 <=100%.
- [ ] Run the tests and confirm the expected failures.
- [ ] Implement the catalog, correct `BookCollection` names, persist plan chapter counts, use them in advancement, and calculate progress from completed chapters.
- [ ] Run Bible data and Bible app tests; expect all pass.
- [ ] Commit `fix: use canonical Bible plan metadata`.

### Task 3: Retryable, idempotent Devotionals finalization

**Files:**
- Modify: `sancta_via_devotional_engine/lib/src/models/progress_state.dart`
- Modify: `sancta_via_devotionals/lib/services/progress_service.dart`
- Modify: `sancta_via_devotionals/lib/providers/session_player_provider.dart`
- Modify: `sancta_via_devotionals/lib/screens/session/session_player_screen.dart`
- Test: `sancta_via_devotionals/test/services/progress_service_test.dart`
- Test: `sancta_via_devotionals/test/providers/session_player_provider_test.dart`
- Test: `sancta_via_devotionals/test/screens/session_player_screen_test.dart`

**Interfaces:**
- Produces: `ProgressState.lastCompletionId`, `persistCompletion(completionId: String)`, `SessionPlayerController.retryFinalization()`.
- Consumes: a completion id generated once per fresh session and persisted in the active snapshot.

- [ ] Write failing tests: repeated `persistCompletion` with the same id writes once; a failed completion leaves a retryable error and snapshot; resume retries safely; the UI shows a retry action.
- [ ] Run the tests and confirm the expected failures.
- [ ] Implement completion-id idempotency, persisted session id, error state, resume retry, and UI retry banner.
- [ ] Run Devotionals tests; expect all pass.
- [ ] Commit `fix: make session finalization retryable`.

### Task 4: Confession history policy and summary routing

**Files:**
- Modify: `sancta_via_confession_companion/lib/features/examination/repositories/examination_repository.dart`
- Modify: `sancta_via_confession_companion/lib/features/examination/providers/examination_session_provider.dart`
- Modify: `sancta_via_confession_companion/lib/features/examination/providers/examination_provider.dart`
- Modify: `sancta_via_confession_companion/lib/features/examination/views/examination_summary_screen.dart`
- Modify: `sancta_via_confession_companion/lib/features/examination/views/examination_questions_screen.dart`
- Test: `sancta_via_confession_companion/test/providers/examination_session_provider_test.dart`
- Test: `sancta_via_confession_companion/test/features/examination/examination_summary_screen_test.dart`

**Interfaces:**
- Produces: `completeSession(session, {bool saveToHistory, int? historyRetentionDays})`, retention-aware completed-session reads.
- Consumes: `saveExaminationHistoryProvider`, `historyRetentionDaysProvider`, `showProgressProvider`.

- [ ] Write failing tests: save-off writes no archive but clears active; retention removes expired sessions; summary missing/mismatched session renders an explicit error and Home action; progress visibility follows settings.
- [ ] Run the tests and confirm the expected failures.
- [ ] Implement the policy parameters, pruning, settings wiring, summary validation, and `go('/')` completion navigation.
- [ ] Run Confession tests; expect all pass.
- [ ] Commit `fix: enforce confession history and routing policy`.

### Task 5: Shared text/theme accessibility and previews

**Files:**
- Modify: `sancta_via_shared_ui/lib/src/widgets/text_scale_builder.dart`
- Modify: `sancta_via_shared_ui/lib/src/providers/text_scaling_provider.dart`
- Modify: `sancta_via_shared_ui/lib/src/config/app_theme.dart`
- Modify: `sancta_via_bible_reading_app/lib/providers/text_scaling_provider.dart`
- Modify: `sancta_via_prayer_companion/lib/providers/text_scaling_provider.dart`
- Create: `sancta_via_shared_ui/lib/src/previews/widget_previews.dart`
- Create: `sancta_via_bible_reading_app/lib/previews/widget_previews.dart`
- Create: `sancta_via_devotionals/lib/previews/widget_previews.dart`
- Create: `sancta_via_prayer_companion/lib/previews/widget_previews.dart`
- Create: `sancta_via_confession_companion/lib/previews/widget_previews.dart`
- Create: `sancta_via_liturgical_calendar_app/lib/previews/widget_previews.dart`
- Test: `sancta_via_shared_ui/test/widgets/text_scale_builder_test.dart`
- Test: `sancta_via_shared_ui/test/config/app_theme_test.dart`

**Interfaces:**
- Produces: one `TextScaler.linear((platformScale * effectiveScale).clamp(0.8, 2.0))`; theme-based `scaled*` styles; `packages/sancta_via_shared_ui/Crimson`.

- [ ] Write failing tests: platform 1.5 x app 1.2 = 1.8; platform 1.5 x app 1.5 clamps to 2.0; `scaledTitleLarge` does not multiply by app scale; AppTheme resolves the package font.
- [ ] Run the tests and confirm the expected failures.
- [ ] Implement scaler composition, theme-based text styles, app-specific body styles, and package font prefix.
- [ ] Add preview definitions for ReadingPlanScreen, sessionStepView, EnhancedPrayerText, ExaminationQuestionsScreen, and UpcomingFeastsList.
- [ ] Run Shared UI, Bible, Prayer, Confession, Devotionals, and Calendar tests plus `flutter analyze`; expect no new failures.
- [ ] Commit `fix: compose accessibility scaling and package typography`.

## Final Verification

- [ ] Run `dart format --output=none --set-exit-if-changed .` on changed files.
- [ ] Run `melos run test`; expect all packages pass.
- [ ] Run `flutter analyze`; expect no errors (infos may remain).
- [ ] Perform the whole-branch review and address Critical/Important findings with TDD.
