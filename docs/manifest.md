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
      "version": "0.4.0",
      "entries": 36027,
      "path": "packs/th-menu",
      "manifestSize": 726,
      "manifestSha256": "<sha256 of pack.json>",
      "files": [
        { "path": "packs/th-menu/overlay.tsv", "size": 6005249, "sha256": "<sha256>" }
      ]
    }
  ]
}
```

- `id`: `^[a-z0-9][a-z0-9-]{1,31}$` — four ids exist: `th-menu` (menu/UI),
  `th-sub-l1` (dialogue subtitles), `th-story-l1` (story000.rpf subtitles) and `th-mod`
  (in-game mod bundle: loader + Thai font + string table installed into `<LnwZaTH>\mods\`).
  L1 only — `th-sub-l2/l3` and `th-story-l2/l3` were removed.
- `kind`: `menu` | `subtitle` | `mod`. `lang`: BCP-47-ish tag (`th`). `level`: 0 for menu and
  mod, 1 for subtitle (single tone, L1).
- Source TSVs: `th-menu` <- `translation/menu_ui.tsv`; `th-sub-l1` <- `translation/subtitles_th.tsv`;
  `th-story-l1` <- `translation/story_th.tsv`; `th-mod` is built from all three plus the local
  mod loader/font assets.
- `entries`: number of rows in `overlay.tsv` (or strings in the `th-mod` table).
- `mod` packs have no `overlay`; their manifest carries a `files` array:
  `{ path, size, sha256, dest }` where `path` is the file inside `packs/th-mod/` and `dest` is
  the install path relative to `<LnwZaTH>\` (all under `mods/`). The catalog lists every file
  with `path: packs/<id>/<leaf>`, `size`, `sha256`.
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
| `coverage` | `{ translated, total, percent }` — counts translatable entries (non-linguistic markup/empty/named entries excluded) |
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

GitHub blocks files > 100 MB in regular git history. Packs here stay small: the current three
overlays are ~6.0 MB (`th-menu`), ~39.4 MB (`th-sub-l1`) and ~30.3 MB (`th-story-l1`).
A rebuilt game archive (~481 MB) is **never** stored here; if it is ever published it must go to
GitHub Releases / external storage, not to the repo.
