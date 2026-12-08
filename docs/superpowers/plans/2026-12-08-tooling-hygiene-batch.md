# Batch: tooling hygiene (2026-12-08)

## Intent

Resolve the one open Dependabot alert, migrate melos to the current major,
and clear the cheap analyzer-infos debt — without touching user-facing
code.

## Goals

1. Close the `moment` path-traversal alert (GHSA-4p3w-j4w9-5jqw, moderate)
   by pinning the transitive npm dependency at ^2.31.0 in the romcal
   integration tool.
2. Migrate `melos` ^6.0.0 → ^8.10.2 (dependabot's own bump, replayed here)
   and prove every workspace script still runs.
3. Analyzer-infos sweep: all lints EXCEPT the `flutter/material.dart` →
   `material_ui` deprecation (hundreds of mechanical edits — deferred to
   its own batch).
4. Checked-in pre-commit hook enforcing `dart format` on staged files.

## Non-goals

- The material_ui deprecation sweep.
- Any behavior change in apps/packages.

## Notes

- The config/tooling changes are TDD-exempt (configuration files);
  verification is the full workspace gates plus tool self-checks.
- The alert is server-side-only and reachability is "disabled", but the
  cheap correct fix is the version bump, not a dismissal.
