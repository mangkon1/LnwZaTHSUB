# Language pack format (schema 1)

All JSON files are UTF-8 (no BOM). All TSV files are UTF-8 (no BOM), tab-separated, CRLF.

## `packs/index.json` (catalog read by LnwZaTH)

```json
{
  "schema": 1,
  "repo": "mangkon1/LnwZaTHSUB",
  "branch": "main",
  "baseUrl": "https://raw.githubusercontent.com/mangkon1/LnwZaTHSUB/main",
  "packs": [
    {
      "id": "th-menu",
      "kind": "menu",
      "lang": "th",
      "level": 0,
      "name": "Thai menu / UI",
      "version": "0.1.0",
      "entries": 213,
      "path": "packs/th-menu",
      "manifestSize": 810,
      "manifestSha256": "<sha256 of pack.json>",
      "files": [
        { "path": "packs/th-menu/overlay.tsv", "size": 15672, "sha256": "<sha256>" }
      ]
    }
  ]
}
```

- `id`: `^[a-z0-9][a-z0-9-]{1,31}$` — `th-menu` (menu/UI), `th-sub-l1|th-sub-l2|th-sub-l3` (dialogue subtitles by level) or `th-story-l1|th-story-l2|th-story-l3` (story000.rpf subtitles by level).
- `kind`: `menu` | `subtitle`. `lang`: BCP-47-ish tag (`th`). `level`: 0 for menu, 1–3 for subtitle tone levels.
- Source TSVs: `th-menu` <- `translation/menu_ui.tsv`; `th-sub-l*` <- `translation/subtitles_th.tsv`; `th-story-l*` <- `translation/story_th.tsv`.
- `entries`: number of rows in `overlay.tsv`.
- Every file referenced by the catalog is pinned by byte `size` and lower-case hex `sha256`.
  The launcher refuses anything that does not match the catalog.

## `packs/<id>/pack.json` (manifest, mirrored in the catalog)

| field | meaning |
|---|---|
| `schema` | 1 |
| `id`, `kind`, `lang`, `level`, `name`, `version` | identity (ASCII only; the launcher shows Thai labels from its own locale files) |
| `gameBuild` | `any` (overlays are keyed by table + label hash, not by offsets) |
| `format` | `overlay-tsv-v1` |
| `containsOriginalText` | must be `false` (checked by `lp-verify.ps1`) |
| `entries` | row count |
| `overlay` | `{ path, size, sha256, rows }` for `overlay.tsv` |
| `coverage` | `{ translated, total, percent }` |
| `notes` | free text (ASCII/English) |

## `packs/<id>/overlay.tsv`

```
# comments allowed; blank lines ignored; optional header "table<TAB>hash<TAB>text" skipped
<16 hex chars>.zldbmt<TAB>0x<8 upper hex><TAB>Thai text
```

- Column 1 = localization table file name inside the game's text archive (`global` table = `0691181643bace08.zldbmt`).
- Column 2 = 32-bit label hash (normalized to `0x` + 8 upper-case hex digits).
- Column 3 = translated text, one line, no tabs/newlines. Placeholders (`{0}`, `~x~`, `$x`) must match the original.
- Rows are sorted by table then hash; no duplicate keys.
- The overlay patches the single-line `msgstr "..."` of the key in a PO export (`lp-build-po.ps1`).

## Size limits

GitHub blocks files > 100 MB in regular git history. Packs here are small (a full translation of
all ~324k lines in one TSV would be ~15–25 MB — still fine as a single file, or split per batch).
A rebuilt game archive (~481 MB) is **never** stored here; if it is ever published it must go to
GitHub Releases / external storage, not to the repo.
