# Prayer Library Expansion — Design

**Status:** approved approach (A: pipeline + curation waves), 2026-12-22
**Scope:** multi-wave content ingest into `sancta_via_prayer_companion`
**Source datasets:** `/Users/jason/Repos/catholic_prayers/{prayers.json,bible_prayers.json}`

## Intent and Why

Turn the prayer companion into "a prayer book for everything": a large,
trustworthy Catholic prayer library, while keeping the app's existing quality
standard. The user values breadth ("prayer book for everything") provided a
quality bar holds. The app currently ships an 84-prayer metadata catalog
(96 JSON assets exist on disk; 12 are orphaned — present but not indexed —
and wave 1 adopts them into the index: Te Deum, Magnificat, Confiteor, et al.
are all classics); the datasets offer ~3,300 raw entries.

## Decisions Made in Conversation (2026-12-22)

- **Approach A** (pipeline + curation waves).
- **Editorial depth: full curation.** Every ingested prayer ships with a
  hand-quality description, tags, and (for the traditional canon) a Latin
  translation, matching the existing library's standard. Waves 2–3 use
  pipeline-drafted descriptions revised by the human partner in batches.
- **Delivery to installed builds: DB version bump → drop and re-import**
  (the existing one-time migration only runs on empty DBs; `_databaseVersion`
  — currently 2 — bumps per wave; favorites/settings live in app settings,
  not the prayer DB). Each wave also bumps `expectedCatalogSize`
  (currently hardcoded 84 in `prayer_database.dart`).
- **Category mapping: curated and capped** — total slugs ≤ ~14 (existing 8
  plus ~5 new: stations, purgatory, family, mercy/chaplet, eucharistic).
  Source categories map onto these; new slugs get icons in the categories
  screen's icon switch.
- **Languages: English library only.** Waves 1–3 ship English content;
  the ~120 es/fr entries stay pipeline-ready but unpublished. No language
  field reaches the app.
- **Metadata ownership: the pipeline is the source of truth** going forward;
  it emits the full `prayers_metadata.json` every run, merging hand-curated
  editorial state (the existing 84 entries' descriptions/tags/Latin) from a
  committed curation sidecar that the sidecar's hand edits are folded into
  at wave boundaries. The pipeline must be idempotent.
- **Attribution/provenance sourcing: a curated whitelist** table
  (prayer → attribution + class) maintained in the source repo; anything
  not matchable defaults to `unknown` and is excluded. Provenance class is
  emitted into metadata as an extra key (parser tolerates unknowns) so
  F-Droid reviewers can see it.

## Goals

- Bulk content capability: pipeline stages that ingest, normalize, dedupe,
  classify, and batch-review prayers far beyond hand-curation scale.
- Wave-based shipping: every increment ships through the normal repo gates
  (tests, analyze, format, CI) and a store upload, never as a raw data dump.
- Provenance and license hygiene for every ingested prayer (F-Droid reviewers
  and Play listings both care).
- Preserve the existing app experience: no schema migration required;
  search and category model must stay correct at ~10x scale.

## Non-goals

- No new app or platform; no redesign of the prayer screens.
- No novena content: those belong in `sancta_via_novena_companion`
  (15 novenas in the source datasets are out of scope here).
- No liturgical-time integration changes; existing `isLiturgical` fields keep
  working as-is for the new content (mostly `false`).

## Anti-goals (failure even if technically working)

- Modern compositions of unclear authorship entering the published library
  (deliverance/prayer-war category, unattributed novenas-era devotions).
- Duplicate prayer entries presented as separate library items to users
  (e.g. five "Prayer to the Holy Trinity" variants as five entries).
- Wave 3 "long tail" content that renders badly (broken line-break artifacts,
  HTML residue, placeholder text) reaching a shipped build.

## Constraints

- Data format must remain the existing one: `assets/prayers/<id>.json` +
  `assets/prayers/prayers_metadata.json` + build-time DB import via
  `database_migration_service.dart`. Delivered to populated installs via
  `_databaseVersion` bump → drop-and-re-import (see decisions above).
- prayers.db / prayers_metadata.json counts must match the JSON asset set
  (existing migration-rejection checks stay in force). Wave 1 fixes the
  current 84-vs-96 drift by adopting the 12 orphaned assets into the index.
- `expectedCatalogSize` (prayer_database.dart) is bumped per wave and must
  equal the metadata count; verified by the consistency test.
- Text content provenance: both datasets were extracted from decompiled
  Android prayer apps (`catholic_prayers/apk`, `bible_prayers_apk`), so
  licensing must be treated as *unknown per prayer*. Texts are mostly
  traditional/public-domain prayers in the public commons; modern
  compositions are the risk class and are excluded or flagged.
- Store builds already in the field (9/10) plus in-review F-Droid metadata
  (build tags v*+10/v*+11) describe 97 prayers; wave 1 must ship with a
  bumped build so versionCodes stay monotonic (next: +12 line).
- CI is currently pinned to Flutter 3.47.x; the app must keep passing
  `melos run analyze` / `melos run test`.

## Approaches Considered

- **A. Pipeline + curation waves (CHOSEN).** Build the ingest pipeline once;
  ship curated waves: wave 1 (~130 vetted candidates from the main dataset,
  minus exclusions), wave 2 (best-per-category of bible_prayers), wave 3
  (long tail, machine-gated + sampled review). Balances breadth with a
  quality gate per wave; each wave is independently shippable and
  reviewable.
- **B. Canonical-only now, rest later (rejected).** Abandons the stated
  breadth goal; the "later" has no forcing function.
- **C. Bulk dump, triage in-app (rejected).** Quality problems surface in
  users' hands; store reviewers may reject unclear-authorship content; the
  app's trust position (fully offline, curated) is worth protecting.

## The Pipeline (once, then reused per wave)

Source → stages → wave output → repo commit. All stages run offline from
the local datasets; the pipeline lives in `bin/` of the prayer companion
package (Dart, so the app's own tooling runs it) or as a small script in
`tool/` — implementer's pick, prefer Dart for reuse of the app's parsers.

1. **Extract** — load `catholic_prayers/{prayers,bible_prayers}.json`,
   flatten category → prayer.
2. **Normalize** — clean line breaks (HTML `<br>` → newlines is already done
   by `extract_*.py`; here: collapse `\r`, 3+ blank lines, stray tags,
   entity leftovers), trim, unify smart quotes for display text but keep the
   Latin source content untouched.
3. **Language tag** — `en` / `es` / `fr` (heuristic on title+body; the
   datasets already show ~3,040 en, ~105 es, ~14 fr). Wave 3 may include
   `es`; wave 1–2 are English-only.
4. **Dedupe** — key on normalized title *and* body shingle similarity;
   variants of one prayer (5× "Prayer to the Holy Trinity") merge into one
   canonical entry with `variants:` metadata retaining the alternates.
   Cross-check against the 97 existing assets (the compare script's 33
   matches prove the harness works; extend its matcher).
5. **Quality gate** — pass/fail flags: non-empty text ≥ 40 chars; no HTML/
   entity residue; no "Prayer N" placeholder-only titles without body
   substance; line-length sanity (≤ ~120 chars post-normalize); no ALL-CAPS
   blocks > 3 lines. Failed entries are dropped with a log, not shipped.
6. **Provenance class** — `traditional` (canonical texts: Rosary prayers,
   Mass parts, well-known classics), `classic-modern` (identifiable authors:
   St. Francis Peace Prayer, St. Thérèse offerings — attribution required),
   `unknown` (extracted without attribution — **excluded by default**;
   exceptions require metadata justification, e.g. liturgical source text
   like the Mass responses, which are RCC copyright but standard).
7. **Batch review output** — for each wave, a review file
   (`docs/superpowers/reviews/<date>-prayer-wave-N.md`) listing included
   prayers with first 200 chars + provenance class, and the drop log.
   The human partner reviews a sample (≥ 15%) plus 100% of
   `classic-modern`.

## Wave Contents

**Wave 1 (~120 prayers, from `catholic_prayers/prayers.json`):**

- KEEP: Divine Mercy chaplet set (8), Acts (Faith/Hope/Love; the app already
  has the combined one — dedupe to separate canonicals), Litany of Humility,
  Litany of the Holy Spirit, Litany of the Precious Blood, Holy Family set
  (7), Guardian Angel + Marian set remaining after dedupe, St Patrick's
  Breastplate, saints' prayers (Aquinas ×2 merged, Benedict, Columba,
  Gregory, Augustine, Ignatius), Holy Face, Eucharistic thanksgiving
  classics, Adoration.
- CURATED-REBUILD: Stations of the Cross — not the numbered stubs; build the
  15 stations from the dataset's prayers 0–15 but with proper titles
  (e.g. "Jesus is condemned to death") and the standard stanza structure.
  Ships as its own category `stations`.
- DROP: Deliverance/prayer-war category (20 items, modern/unclear),
  novenas (15, out of app), Mass prayers already present, duplicate
  variants (title-suffix "2"), "en Espańol" section (defer to wave 3 or
  later per language tagging).
- Note: St. Gertrude for the Holy Souls is **already in the app** (asset +
  metadata since Nov). Wave 1 additionally groups `eternal_rest` +
  `st_gertrude_holy_souls` under a visible `purgatory` category so the
  intent the user asked about is fulfilled at the UI level.

**Wave 2 (~300–500 prayers, from `bible_prayers.json`):** best available
entry per bible_prayers category (222 Basic, 277 Marian, 119 Jesus Christ,
134 Saint, 102 Biblical, etc.), deduped against waves, quality-gated.
Selection rule: per category, take the longest-clean variant per unique
title; skip categories that are pure dupes of wave 1.

**Wave 3 (remainder ~1,500):** machine-gated flow-through, same class rules;
`unknown`-provenance excluded; `es`/`fr` content included with language
tags if review capacity allows.

## App-Side Changes

- Category model: no schema change; new categories (`stations`,
  `purgatory`, `family`, `mercy`, `eucharistic`, …) come free via metadata.
  Category screen icons: extend the existing icon switch (`categories_screen`
  icon switcher) for the new slugs.
- Search: verify FTS/index behavior at ~1,500+ entries (the DB import is
  one-time at first launch; add a migration-scale test with 2,000-entry
  synthetic metadata).
- Prayers metadata ordering: `liturgicalPriority` semantics unchanged; non-
  liturgical prayers keep `isLiturgical: false` so the existing screens
  don't reorder.
- Translation of the app UI itself is out of scope.

## What's Left to the Builder

- Where the pipeline lives and its exact CLI shape (`bin/` vs `tool/`).
- Dedupe matcher implementation details (shingle/normalized-title scoring;
  extend `catholic_prayers/compare_sancta_via.py`'s matcher concept).
- Exact per-category icon choices and any copy polish for review files.
- Wave 2/3 selection heuristics beyond "longest-clean variant per title".
- The precise thresholds of quality-gate flags (defaults proposed above).
- Curation-sidecar file format and merge semantics (hand edits fold in at
  wave boundaries; pipeline output is idempotent).
- The description-drafting approach for waves 2–3 (model-drafted, then
  batch-revised by the human partner during each wave's review).

## Testing

- Pipeline stages: unit tests (normalize cases, gate cases, dedupe cases,
  provenance classifier) fed by fixture subsets of the datasets.
- App: existing boot smoke + screen tests; add a metadata-consistency test
  wave-agnostic (counts match, all `fileName`s exist, JSON parses, provenance
  class present); migration test with 2,000-entry synthetic set; search
  smoke test after bulk import.
- Each wave: full `melos run analyze` + `melos run test` + format gate, then
  store upload through the established fastlane lanes.

## Rollout

Wave 1 → review → build (+12 bump) → internal/TestFlight upload (existing
lanes) → user spot-check → Play/TestFlight/production promotion is unchanged
(manual console actions). Waves 2 and 3 repeat with content-only deltas.
F-Droid metadata: version bumps flow through the existing
`releases/<app>/v<ver>+<build>` tag scheme; because UpdateCheckMode is None,
metadata ymls are updated per release as established.
