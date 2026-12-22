# Prayer Library Wave 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the prayer ingest pipeline and ship Wave 1 (~130 curated prayers + 12 orphan adoption + new categories) to the prayer companion, through full repo gates.

**Architecture:** A Dart pipeline (`bin/prayer_ingest.dart` + stages in `lib/src/ingest/`) reads the two sibling datasets, runs normalize → dedupe → quality gate → provenance, and renders a **curation manifest** (hand-checked YAML) into `assets/prayers/*.json` + a regenerated `prayers_metadata.json`. The pipeline is idempotent; `prayers_metadata.json` is pipeline-emitted (never hand-edited after Wave 0 adoption). The app consumes it unchanged except `_databaseVersion` 2→3 and `expectedCatalogSize` 84→216.

**Tech Stack:** Dart (pipeline reuses app parsers; run via `dart run bin/prayer_ingest.dart`), existing sqflite import path, existing metadata schema (`version`/`generatedAt`/`categoryGroups`/`categories`/`prayers`).

**Spec:** `docs/superpowers/specs/2026-12-22-prayer-library-design.md` (decisions there bind this plan; read both).

## Global Constraints

- Metadata schema unchanged: top-level keys `version`(string), `generatedAt`, `categoryGroups`(6→9), `categories`(8→13), `prayers`(84→216). Entries: `id,title,categories,tags,fileName,description,isLiturgical,liturgicalPriority,liturgicalSeason`.
- Total category slugs ≤ 14; new slugs: `stations`, `purgatory`, `family`, `mercy`, `eucharistic` (plus existing: essential, morning, evening, saints, marian, litany, liturgical, mass, confession).
- Every ingested prayer: hand-quality `description` (1–2 sentences), `tags` (3–6), `provenance` extra key (`traditional`|`classic-modern`; never `unknown`), `attribution` where applicable, `translation.latin` for traditional canon only, `isLiturgical: false`, `liturgicalPriority` 1–10, `liturgicalSeason: null`, `timeOfDay: 'anytime'`.
- Exclusions per spec: deliverance/prayer-war category, novenas, Mass-response duplicates, `en Espańol`, non-English content, all `unknown` provenance.
- Asset JSON shape: match existing prayer asset keys exactly (`id,title,text,translation?,attribution?,notes?,categories,description,tags,isLiturgical,liturgicalPriority,liturgicalSeason,timeOfDay`).
- Full gates before every commit: `melos run analyze`, `melos run test`, `dart format` clean (workspace).
- Datasets are read-only inputs: `../catholic_prayers/{prayers.json,bible_prayers.json}`.

## Review Focus

1. **Orphan adoption duplicates** — adopting the 12 orphans must not create two entries for one prayer (asset-id vs fileName drift). Expect: `metadata length == asset count`, test in Task 7.
2. **Favorites survive the DB reset** — wave delivery bumps `_databaseVersion` (drop-and-reimport). Favorites live in `prayerAppSettingsProvider` (SharedPreferences), never in the prayer DB. Expect: a test proving favorites persist across a version-bumped re-open, Task 7.
3. **Broken text artifacts reaching shipped assets** — `text` fields must contain no `<br>`/`&amp;`-style residue or runs of 3+ blank lines post-normalize. Expect: normalize property test on wave-1 manifest render, Task 2.
4. **`expectedCatalogSize` drift** — hardcode must equal real metadata `prayers.length`; a stale constant silently rejects upgrades. Expect: const-vs-metadata equality test, Task 7.
5. **Latin translations malformed** — Latin block must be a non-empty object with string values and match the canonical text's structure (newline counts within ±2). Expect: emitter-side validation test, Task 6.

---

### Task 1: Ingest data model + dataset extractor

**Files:**
- Create: `sancta_via_prayer_companion/lib/src/ingest/raw_prayer.dart`
- Create: `sancta_via_prayer_companion/lib/src/ingest/dataset_extractor.dart`
- Test: `sancta_via_prayer_companion/test/ingest/dataset_extractor_test.dart`

**Interfaces:**
- Produces: `class RawPrayer { final String id; final String title; final String text; final String sourceCategory; final String sourceFile; }`, `class DatasetExtractor { static Future<List<RawPrayer>> extract(String datasetsDir); }` — flattens both JSONs (12-category + 111-category), skips entries with blank `text`, ids `bp<numeric>` stay, `prayers.json` entries get ids `${catId}_${p.id}` like the source's `cat1_p1`.

- [ ] **Step 1: Write the failing test** — fixture: two minimal category JSON files (one from each dataset shape) in test fixtures; assert extractor yields their prayers with correct `id`, `sourceCategory`, skipping the one blank-text fixture entry.

- [ ] **Step 2: Run** `flutter test test/ingest/dataset_extractor_test.dart -r expanded` — expect FAIL (no such class).

- [ ] **Step 3: Implement** `raw_prayer.dart` (const constructor, final fields) + `dataset_extractor.dart` (loads `prayers.json`, `bible_prayers.json`; tolerant `prayers` list access).

- [ ] **Step 4: Run** test again — PASS; also `flutter analyze sancta_via_prayer_companion` clean.

- [ ] **Step 5: Commit** `feat(ingest): dataset extractor + raw prayer model`.

### Task 2: Normalizer (text hygiene)

**Files:**
- Create: `sancta_via_prayer_companion/lib/src/ingest/normalizer.dart`
- Test: `sancta_via_prayer_companion/test/ingest/normalizer_test.dart`

**Interfaces:**
- Consumes: `RawPrayer`.
- Produces: `class NormalizedPrayer extends RawPrayer { final String cleanText; final String language; }`, `Normalizer.normalize(RawPrayer)`.

- [ ] **Step 1: Write failing tests**: strips `<br>`→`\n` leftovers, HTML entities (`&amp;`→`&`), `\r`; collapses 3+ `\n`→2; trims trailing spaces per line; language tags `en` (default) / `es` / `fr` per the design's heuristic (title+first-80-chars keyword scan: `Dios|María|Señor` etc.).

- [ ] **Step 2: Run** — expect FAIL.

- [ ] **Step 3: Implement `Normalizer`** (pure functions; regex pipeline mirrors `catholic_prarsers extract_*.py`'s `clean()`).

- [ ] **Step 4: Run** — PASS.

- [ ] **Step 5: Commit** `feat(ingest): text normalizer with language tagging`.

### Task 3: Quality gate

**Files:**
- Create: `sancta_via_prayer_companion/lib/src/ingest/quality_gate.dart`
- Test: `sancta_via_prayer_companion/test/ingest/quality_gate_test.dart`

**Interfaces:**
- Consumes: `NormalizedPrayer`.
- Produces: `enum GateReason { tooShort, htmlResidue, placeholderTitle, lineTooLong, allCapsBlock }`, `class GateResult { final bool pass; final List<GateReason> reasons; }`, `QualityGate.evaluate(NormalizedPrayer, {int minChars = 40, int maxLineLen = 120})`.

- [ ] **Step 1: Write failing tests** — one per flag: 39-char text fails `tooShort`; `<b>` residue fails; title matching `^Prayer \d+$` with generic text fails `placeholderTitle` (Stations entries are exempt via flag param `allowPlaceholderTitles: true`); a 121-char single line fails `lineTooLong`; a 4-line ALL-CAPS block fails `allCapsBlock`; a normal 300-char prayer passes.

- [ ] **Step 2: Run** — FAIL.

- [ ] **Step 3: Implement** `quality_gate.dart`.

- [ ] **Step 4: Run** — PASS.

- [ ] **Step 5: Commit** `feat(ingest): quality gate`.

### Task 4: Dedupe matcher

**Files:**
- Create: `sancta_via_prayer_companion/lib/src/ingest/deduper.dart`
- Test: `sancta_via_prayer_companion/test/ingest/deduper_test.dart`

**Interfaces:**
- Consumes: `NormalizedPrayer`.
- Produces: `class DedupeResult { final NormalizedPrayer canonical; final List<NormalizedPrayer> variants; final String? existingAssetId; }`, `Deduper.dedupe(List<NormalizedPrayer> prayers, Map<String,String> existingTitlesNormalized)`, and top-level `String dedupTitle(String s)` (lowercase, punctuation stripped, whitespace collapsed — reused by tests and by the metadata match below). Grouping rule: `dedupTitle` exact match OR body-shingle Jaccard ≥ 0.75 → longest-clean-text member is canonical. `existingTitlesNormalized` = the 84 existing metadata titles keyed through the same `dedupTitle`, so dataset entries matching the app come back tagged `existingAssetId` and are dropped from emission.

- [ ] **Step 1: Failing tests**: five "Prayer to the Holy Trinity" variants → one canonical + 4 variants; "Hail Holy Queen" vs existing metadata title → `existingAssetId` set; two distinct litanies (Jaccard < 0.75) stay separate.

- [ ] **Step 2: Run** — FAIL.

- [ ] **Step 3: Implement** `deduper.dart`.

- [ ] **Step 4: Run** — PASS.

- [ ] **Step 5: Commit** `feat(ingest): dedupe with variant grouping`.

### Task 5: Wave-1 curation manifest (editorial)

**Files:**
- Create: `sancta_via_prayer_companion/tool/prayer_curation/wave1_manifest.yaml`
- Create: `sancta_via_prayer_companion/tool/prayer_curation/README.md` (manifest schema doc: id/title/exclude/categories/provenance/attribution/latin/description/tags/notes, `exclude:` with reason)

**Interfaces:**
- Consumes: Tasks 2–4 run output (the gate/dedupe report lives at `tool/prayer_curation/wave1_report.md`, auto-written by the CLI's `review` stage).
- Produces: manifest listing ~130 inclusions + exclusions-with-reasons. Per-inclusion: `description` (1–2 sentences), `tags` (3–6), `categories` (from the ≤14 slug set), `provenance`, `attribution`, optional `latin`. Stations block: 15 entries with proper titles per the spec, `categories: [stations, liturgical]`, `allowPlaceholder: true`.

- [ ] **Step 1: Run `dart run bin/prayer_ingest.dart review > wave1_report.md`** (CLI exists after Task 6 is skeloted? NO — reorder: build manifest first as pure YAML against known dataset ids; validate it loads via a tiny script in Task 6's Step 1). Write the full manifest per spec Wave-1 Contents: Divine Mercy set (8), Acts (3, separate canonicals), litanies (Humility, Holy Spirit, Precious Blood), family set (7), Guardian Angel + Marian remainder, saints (Aquinas merged, Benedict, Columba, Gregory, Augustine, Ignatius), Holy Face, Eucharistic thanksgiving, Adoration, Stations 15, plus `purgatory` category entries pointing at existing `eternal_rest` + `st_gertrude_holy_souls` (category-add only, no new text). DROP with reasons: deliverance (20), novenas (15), `en Espańol`, duplicates.
- [ ] **Step 2: Verify manifest completeness**: `python3 -c`-style count check documented in README (target 120–140 inclusions; every inclusion has description+tags+categories+provenance).
- [ ] **Step 3: Commit** `docs(ingest): wave-1 curation manifest` (human partner reviews this manifest as the Wave-1 review deliverable before Task 7 emits assets).

### Task 6: Catalog emitter + CLI

**Files:**
- Create: `sancta_via_prayer_companion/lib/src/ingest/catalog_emitter.dart`
- Create: `sancta_via_prayer_companion/bin/prayer_ingest.dart` (subcommands: `review`, `emit`, `orphans`)
- Create: `sancta_via_prayer_companion/lib/src/ingest/orphan_adoption.dart`
- Test: `sancta_via_prayer_companion/test/ingest/catalog_emitter_test.dart`

**Interfaces:**
- Consumes: manifest (Task 5), stages (Tasks 2–4), existing `assets/prayers/prayers_metadata.json`.
- Produces: `class CatalogEmitter { static Future<void> emitWave(Directory assetsDir, File manifest, File metadataFile, {String generatedAt}); }` — writes asset JSONs + emits full metadata (existing 84 preserved verbatim; 12 orphans adopted into index with drafted descriptions; new entries appended; `version` stays `'5'`; `categoryGroups` gains 3 new groups: `stations` (order 7), `family` (8), `saints-mercy`→existing `mercy` group? — exact group set: add `stations` (7), `family` (8), `mercy` (9) so slugs stay ≤14; categories list gains `stations`,`purgatory`,`family`,`mercy`,`eucharistic`). Idempotent: second run with same manifest byte-identifies the metadata (`generatedAt` excluded from comparison).
- `OrphanAdoption.list` returns the 12 fixed filenames (hardcoded list from the audit, in code as `kOrphanAssets`).

- [ ] **Step 1: Failing test**: fixture assetsDir with copied 84-metadata + 3 fixture asset JSONs; manifest with 2 entries; emit → asset files exist with exact key set (Global Constraint list), JSON-parse, Latin block validated (Review Focus 5: non-empty string values, newline-count ±2 vs English text), metadata prayers.length == 84+3, existing entries byte-identical, categories/groups lists updated; run `emit` twice → second run no-op (idempotent).
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement** emitter + orphans list + CLI (`review` writes the wave report; `emit` renders assets+metadata to `assets/prayers/`).
- [ ] **Step 4: Run** — PASS.
- [ ] **Step 5: Commit** `feat(ingest): catalog emitter, orphan adoption, CLI`.

### Task 7: Wave-1 content rendered into assets + app delivery

**Files:**
- Modify (generated): `sancta_via_prayer_companion/assets/prayers/*` (emitted by pipeline — ~130 new assets + metadata)
- Modify: `sancta_via_prayer_companion/lib/database/prayer_database.dart:21` (`_databaseVersion = 3`), `:611` (`expectedCatalogSize = 216`)
- Test: `sancta_via_prayer_companion/test/database/wave1_migration_test.dart`
- Test: `sancta_via_prayer_companion/test/ingest/metadata_consistency_test.dart`

**Interfaces:**
- Consumes: Task 6 emitter; existing `DatabaseMigrationService` (one-time import) + `PrayerDatabase._onUpgrade` drop-re-import path.
- Produces: shipped Wave 1 catalog; constants `_databaseVersion=3`, `expectedCatalogSize = <metadata prayers.length>`.

- [ ] **Step 1: Failing tests**: (a) consistency — `metadata prayers.length == asset JSON count == expectedCatalogSize`; every metadata `fileName` exists; every asset `categories` ⊆ categories list; every entry has non-empty `description`+`tags`+`categories`; `provenance` ∈ {traditional, classic-modern} (Review Focus 1, 4). (b) migration — with `sqflite_common_ffi`, open populated DB at fake v2, bump to v3, re-run migration service: table counts == expected and `favoritePrayerIds` preserved (favorites come from `prayerAppSettingsProvider`; assert the provider's IDs survive — they never touched the DB).
- [ ] **Step 2: Run** — FAIL (metadata count still 84; version 2).
- [ ] **Step 3: Emit real Wave 1**: `dart run bin/prayer_ingest.dart emit`; update the two constants to the real emitted count.
- [ ] **Step 4: Run** — PASS; `flutter test` (whole app) PASS.
- [ ] **Step 5: Commit** `feat(prayers): wave 1 content + db v3`.

### Task 8: Category UI (icons for new slugs)

**Files:**
- Modify: `sancta_via_prayer_companion/lib/screens/categories/categories_screen.dart:293-324` (icon switch)
- Test: extend existing categories screen test (find file under `test/` covering `categories_screen`)

**Interfaces:**
- Consumes: new category slugs from Task 7 metadata.
- Produces: icon mapping `"stations"→Icons.church, "purgatory"→Icons.auto_awesome, "family"→Icons.family_restroom (verify material name on Flutter 3.47: use Icons.home_rounded if absent), "mercy"→Icons.favorite_border, "eucharistic"→Icons.bakery_dining (verify; fallback Icons.local_dining)`.

- [ ] **Step 1: Failing test**: pump CategoriesScreen with new metadata fixture; assert each new category tile renders (finds by its title text) without falling into a crash/default path.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement** switch cases + icon picks (verify each `Icons.*` name compiles — `flutter analyze` catches bad names).
- [ ] **Step 4: Run** — PASS.
- [ ] **Step 5: Commit** `feat(ui): icons for new prayer categories`.

### Task 9: Wave-1 review doc + full gates + push

**Files:**
- Create: `docs/superpowers/reviews/2026-12-22-prayer-wave-1.md` (auto-generated by `dart run bin/prayer_ingest.dart review`: per-category inclusion list w/ first-200-chars, provenance class, drop log)
- Modify: none

- [ ] **Step 1: Generate review doc** for the human partner's sample check (≥15% + 100% of `classic-modern` entries).
- [ ] **Step 2: Run full gates**: `dart format .` (workspace via `melos run format`), `melos run analyze`, `melos run test` — all green, zero new analyzer infos.
- [ ] **Step 3: Commit** `docs: wave-1 prayer review document` (or fold into Task 8's commit if empty-diff discipline allows) and push `main`.
- [ ] **Step 4: Human review sign-off** — the partner samples the review doc; then ship via the established fastlane lanes in a separate release session (bump to +12 line per spec rollout).

---

**Out of scope (future plans):** Wave 2 (bible_prayers best-per-category), Wave 3 (long tail + language-tagged content), store upload automation for this catalog (`expectedCatalogSize`/`_databaseVersion` are the only app-side constants; waves 2+ repeat Tasks 5, 7, 9 with content deltas).
