# Consult brief: settings-screens redundancy audit — Sancta Via

Repo: /Users/jason/Repos/sancta_via (you are in it). 7 Flutter apps
(`sancta_via_<app>`), one shared package `sancta_via_shared_ui`.

## Goal

Find settings screens / settings machinery that are REDUNDANT and can be
cleaned up. Report concrete, actionable findings — not general advice.

## Where to look

- Settings screens: `sancta_via_*/lib/screens/settings/**` (some apps name
  it differently — trace via each app's router `/settings`).
- Shared settings widgets: `sancta_via_shared_ui/lib/src/widgets/**`
  (AccessibilitySettings, NotificationsSettings, FontSizeSelector,
  selectors), `sancta_via_shared_ui/lib/src/providers/**`,
  `sancta_via_shared_ui/lib/src/models/base_settings_model.dart`.
- Per-app settings providers: `sancta_via_*/lib/providers/**`.

## Known recent context (do not re-report these as bugs)

- Prayer settings: the two fake notification toggles were REMOVED; the
  shared master toggle is the real control.
- All apps now scale text through one `textScaleClampedBuilder` builder;
  per-screen scale wrappers were removed.

## What counts as a finding

1. Two controls on one screen backed by the same setting (or one control
   that overrides another).
2. The same control shipped twice via different widgets.
3. A screen duplicating a `sancta_via_shared_ui` widget with app-local code
   instead of reusing it.
4. Settings/toggles/providers that are dead: no reader, no effect, or
   written but never read.
5. Duplicated settings notifiers/providers/keys across apps that could be
   one shared implementation.
6. Legacy/migration cruft that can now be deleted.
7. Controls that contradict each other's effect (e.g. two different
   text-scaling surfaces).

## Deliverable (round 1)

Write your findings as Markdown to `/tmp/consult-settings-<yourname>.md`,
each finding as:

- `FILE:LINE` + what it is
- why redundant (what duplicates it / what is missing)
- proposed action: DELETE | MERGE | WIRE | INVESTIGATE (with target)

Order: strongest case first. End with `DONE` in your chat.

## Rules

- Read-only: do NOT modify the repo. Writing your report file is your only
  write.
- Cite exact file paths and line numbers. If unsure it is redundant, mark
  INVESTIGATE instead of DELETE.
