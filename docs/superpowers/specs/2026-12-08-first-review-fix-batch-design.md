# First Review Fix Batch Design

## Intent

Repair the correctness and accessibility defects that block the Sancta Via apps from being trustworthy, testable releases.

## Goals

- Restore a green Novena test suite and a deterministic auth smoke test.
- Make Bible reading plans use canonical book names and per-translation chapter counts, with monotonic progress.
- Make Devotionals session finalization retryable and idempotent.
- Make Confession history settings authoritative and summary navigation route-driven.
- Make text scaling compose with the platform and load the bundled Crimson font correctly.
- Add regression tests and the five planned widget previews.

## Non-goals

- Broad widget decomposition or visual redesign.
- Shared-settings source-of-truth consolidation.
- Novena notification scheduling or PIN lifecycle changes.
- Android/iOS deep-link platform configuration.

## Constraints

- Work in the isolated worktree on `fix/first-review-batch`.
- Use the existing Flutter, Riverpod, and package architecture.
- Preserve public APIs where practical; add optional parameters instead of breaking callers.
- Every behavior change starts with a failing test.
- Run `dart format`, package tests, `melos run test`, and `flutter analyze` before completion.

## Approaches considered

1. Patch each reported symptom independently. Fast locally, but leaves duplicate metadata, scaling rules, and persistence assumptions in place.
2. Centralize the failing policies while preserving their consumers. This is the selected approach: canonical Bible chapter metadata, one text-scale composition, idempotent session completion, and policy-aware repository calls.
3. Rewrite the affected features around new architecture. Too broad for this batch and would obscure the targeted regression tests.

## Builder decisions

- `BibleChapterCatalog` lives in `sancta_via_bible_data`; plans persist their chapter-count snapshot so existing plans remain serializable.
- `TextScaling.scaled*` returns theme-based styles; app-wide scaling owns the user factor. `scaleFactor` remains available for layout decisions only.
- `ProgressState` gains an optional completion id so retries are idempotent; the session snapshot retains its id across restarts.
- Confession completion receives a save/retention policy from the notifier; the repository owns persistence and pruning.
- Preview definitions live beside each app/package and use the Flutter SDK's `package:flutter/widget_previews.dart`.

## Approval

The user approved the reviewed first batch and selected an isolated worktree for implementation.
