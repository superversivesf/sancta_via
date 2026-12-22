# Prayer Curation Manifests

Wave manifests for the prayer ingest pipeline (`bin/prayer_ingest.dart`);

## Schema (per `include` entry)

| key | required | meaning |
|-----|----------|---------|
| `sourceCategory` | yes | category of the prayer in the source dataset |
| `sourceTitle` | yes | exact title of the prayer in the source dataset |
| `id` | yes | unique asset id (snake_case; becomes `<id>.json`) |
| `title` | yes | display title in the app |
| `description` | yes | 1–2 sentence hand-crafted description |
| `tags` | yes | 3–6 tags |
| `categories` | yes | slugs from the allowed ≤14 set |
| `provenance` | yes | `traditional` or `classic-modern` (never `unknown`) |
| `attribution` | no | author/source string |
| `latin` | no | latin text block (only when verbatim-certain) |
| `notes` | no | longer historical/devotional note |
| `stationNumber` | no | for Stations entries (0 = opening) |
| `allowPlaceholderTitle` | no | exempts `Prayer N` pattern in the gate |

## Editing rules

- Latin text: only verbatim-certain canonical forms. Never reconstruct from
  memory. If uncertain, omit the key.
- `provenance: classic-modern` requires a known author/attribution.
- Descriptions are hand-written; avoid marketing tone ("powerful!",
  "amazing"); state what the prayer is and where it comes from.
