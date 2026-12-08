# Consult-leftovers design (2026-12-08)

## Problem

The 2026-11-30 consult flagged release-integrity issues; the intervening
batches fixed several. The remaining live defects are user-facing lies in
the Prayer settings screen (controls that do nothing while promising
future features) and migration contracts whose correctness now rests on
untested code paths.

## Approach

Preserve the existing architecture. Remove the placeholder controls rather
than implementing notification scheduling (out of scope; the shared
`NotificationsSettings` master toggle is already backed by persisted
settings). For the migration contract, a FFI-backed test states the
behavior: partial catalogs are re-migrated, full catalogs skipped.

## Decisions

- Deletion over re-implementation: the two `CatholicNotificationOptions`
  placeholders in Prayer settings go away; no new notification scheduling
  API is introduced. If `AppInfo.onFeedback` still routes to
  `_showComingSoon`, that affordance stays for a future batch (it is
  non-destructive feedback, not a fake toggle).
- The migration test uses the existing sqflite-ffi pattern
  (`test/flutter_test_config.dart`, asset-loader injection).
- Confession single-store: if verification finds a legacy dual write, fix
  it; otherwise the task's deliverable is the verification verdict in the
  ledger.
