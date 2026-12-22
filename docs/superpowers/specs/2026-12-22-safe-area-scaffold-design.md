# SafeAreaScaffold: one safe-area idiom across the seven apps

## Intent

A safe-area audit of all seven apps found 29 screens drawing content under the
status bar, the notch, or the home indicator. All 29 are fixed, but the fixes
are four different local conventions (`SafeArea()`, `SafeArea(top: false)`,
manual `MediaQuery.padding.bottom`, nothing). Without a shared widget the same
four mistakes will come back on the next screen anyone writes.

The goal is not to add a feature. It is to make the safe thing the thing people
type by habit.

## Goals

- One widget, in `sancta_via_shared_ui`, that every screen uses instead of
  `Scaffold`.
- Every screen in all seven apps converted, so there is exactly one idiom.
- A widget test that fails if the insets stop being applied.

## Non-goals

- Changing modal bottom sheets. They are not `Scaffold`s; the eight sheet call
  sites keep their existing `SafeArea` and are out of scope here.
- Touching previews (`lib/previews/widget_previews.dart` in each app).
- Adding a lint rule or custom analyzer plugin.

## Anti-goals

- A second, parallel `Scaffold` API that drifts from the real one.
- A `SafeArea` that insets full-bleed artwork, leaving an unpainted strip.
- A migration that changes any screen's layout beyond adding insets.

## Approaches considered

**A. `SafeAreaScaffold` — a drop-in `Scaffold` facade.** Chosen. Call sites
read exactly like `Scaffold`, so someone who knows Flutter already knows how to
use it. It also repairs failure mode 3 from the outside: a scrollable's explicit
`padding:` discards the view inset, but the wrapper's `SafeArea` restores it,
so authors no longer have to reason about that at all.

**B. `SafeAreaBody` — a body-only wrapper.** Rejected. Smaller and more honest,
but `Scaffold(` stays in the file, and that line is precisely what people write
from memory without thinking. It works only on the honour system.

**C. A lint rule that flags a bare `Scaffold`.** Rejected. It catches the
mistake late, needs `custom_lint` plus an analyzer plugin in fifteen packages,
and costs far more than one widget.

## Design

New file `sancta_via_shared_ui/lib/src/widgets/safe_area_scaffold.dart`,
exported from `sancta_via_shared_ui.dart` next to the other widgets.

```dart
SafeAreaScaffold(
  appBar: AppBar(title: const Text('Prayer Categories')),
  body: ListView.builder(padding: const EdgeInsets.all(16), ...),
  floatingActionButton: FloatingActionButton(...),
)
```

It exposes only the `Scaffold` slots the apps actually use, measured across all
69 current call sites: `appBar`, `body`, `bottomNavigationBar`,
`floatingActionButton`, `backgroundColor`, plus `key`.

### How the inset is decided

`body` is wrapped in a plain `SafeArea()` — no flags.

This is correct in every combination without asking the caller anything,
because `Scaffold` has already removed from the body's `MediaQuery` whatever an
`AppBar` or `bottomNavigationBar` consumes
(`scaffold.dart` `_addIfNonNull(..., removeTopPadding: widget.appBar != null,
removeBottomPadding: widget.bottomNavigationBar != null)`). So the `SafeArea`
sees a top inset of zero under an `AppBar`, and zero bottom inset above a
navigation bar, and adds only what is genuinely uncovered. This is why the
existing `SafeArea(top: false)` spellings are redundant, and why the wrapper
does not need an `top:`/`bottom:` API at all.

### The escape hatch

One `bool safeArea = true` parameter. `safeArea: false` leaves `body` alone.

Needed by exactly two screens, both full-screen gradients that must paint
under the status bar: `novena_companion`'s `pin_auth_screen.dart`
(no `AppBar`, gradient behind everything) and `pin_setup_screen.dart` (gradient
body). Insetting either would leave a strip at the edge unpainted by the
gradient. An explicit `safeArea: false` at the call site states the intent;
a bare `Scaffold` looks like the oversight this whole change exists to remove.

`floatingActionButton` and `bottomNavigationBar` are passed straight through.
Scaffold positions and insets both slots itself, so they need no wrapping.

## Migration

Mechanical, 69 `Scaffold(` sites across 26 files in seven apps:

1. Add the widget.
2. Convert every screen, including the ones already correct.
3. Where a screen already has a manual `SafeArea` wrapping its whole `body:`,
   delete it — the wrapper now owns that, and two nesting levels is how the
   idiom drifted in the first place. `SafeArea`s that wrap an *inner* widget
   (an action bar inside the body, a bottom sheet) stay.
4. Leave `lib/previews/` alone.

All seven apps already depend on `sancta_via_shared_ui`, so no pubspec churn.

## Verification

- `test/widgets/safe_area_scaffold_test.dart`: pump the widget with a synthetic
  `MediaQuery` carrying bottom and lateral insets and assert the body's content
  is pushed clear of them; a second case with a `bottomNavigationBar` asserting
  the bar, not the body, takes the bottom inset; a third with `safeArea: false`
  asserting no padding is added.
- `melos run analyze` clean and each app's suite green, plus the format gate.
- Known pre-existing reds, not caused by this change and not to be fixed here:
  `prayer_companion`'s unused import in `bin/prayer_ingest.dart`, and
  `devotionals`' `content/routine_packs_test.dart` mapping drift.

## What is left to the builder

Naming of the file and the widget is as given; ordering inside the constructor
should match `Scaffold`'s for familiarity. Whether to also give it
`resizeToAvoidBottomInset` is deferred until a screen needs it — none does
today.
