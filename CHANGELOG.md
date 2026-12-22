# Changelog

## 0.6.0 — 2026-12-23

- `th-sub-l1` / `l2` / `l3` v0.6.0: 1,803 -> 2,281 lines (0.70% of 323,915).
  - `00f5f55f50efb45a.zldbmt`: 0 -> 478/478 lines (table complete; no placeholder tokens in this table).
  - Other tables unchanged (480 + 203 + 308 + 462 + 325 + 25 global prompt lines).
  - 6 dialogue tables touched out of 1,114; 1,108 still at 0%.

## 0.5.0 — 2026-12-23

- `th-sub-l1` / `l2` / `l3` v0.5.0: 1,016 -> 1,803 lines (0.56% of 323,915).
  - `003631a1446a7cb8.zldbmt`: 0 -> 462 lines (worklist of 462 rows translated; table has 468 entries).
  - `00a6c933686942c9.zldbmt`: 0 -> 325/325 lines (table complete).
  - global prompt lines: 25 (unchanged); 3 dialogue tables remain complete (480 + 203 + 308).
- New story packs `th-story-l1` / `th-story-l2` / `th-story-l3` v0.1.0 from
  `translation/story_th.tsv`: 175 lines (0.07% of 253,811) covering 7 story000.rpf tables at
  3 levels. Kept separate from `th-sub-*` because story keys are not in the `american` PO.
- New tool `tools/lp-check-story.ps1`: validates story TSVs against the local English JSON export
  with the wide token regex `~[^~\s]{1,40}~`, checks 3 filled levels, Thai script, token
  signature equality and even `~` count; exits 1 on any problem.
- Docs: subtitle/story progress, story batch notes (transliteration only, `(สเปน) ` prefix for
  "In Spanish:", named keys `bc45` / `hGs-` / `upHk` skipped as unaddressable, launcher does not
  select `th-story-*` yet) and the `lp-check-story.ps1` usage.

## 0.4.0 — 2026-12-23

- `th-sub-l1` / `l2` / `l3` v0.4.0: 91 -> 1,016 lines (0.31% of 323,915).
  - `000321b17c6ea590.zldbmt`: 66 -> 480/480 lines (table complete).
  - `000e15194fb28fa7.zldbmt`: 0 -> 203/203 lines (table complete).
  - `0010609ac46e069a.zldbmt`: 0 -> 308/308 lines (table complete).
  - global prompt lines: 25 (unchanged).
- `tools/lp-make-pack.ps1`: fixed the line-break check — the single-quoted regex matched the
  letters `r` and `n` literally, so any text containing them (e.g. "Pester") was rejected;
  the regex is now double-quoted.
- Docs: story000.rpf listing/export facts (13 language archives, 1,227 tables each, English
  archive `4c1f373f979f756c.rpf`, 253,811 entries, markup tokens such as `~sl:1.38~`) and
  updated progress numbers.
- Docs: recorded the Phase 2 in-game font/menu test (cluster map 206 entries, rebuilt efigs
  926,563 -> 2,157,463 B, 76 patched keys rendering Thai in the pause menu root, Game
  sub-menu, button bar and Settings title; rollback verified) and the PowerShell 5.1 UTF-8
  redirection pitfall.

## 0.2.0 — 2026-12-23

- `th-menu` v0.2.0: expanded from 213 to 1,009 menu/UI labels (369 distinct Thai labels) —
  pause, game menu, buttons, settings, HUD toggles, photo mode, store and social labels.
- `th-sub-l1` / `l2` / `l3` v0.2.0: 32 → 91 lines (7 → 66 in dialogue table
  `000321b17c6ea590.zldbmt`, 25 global prompt lines unchanged).
- Docs: recorded the Phase 1 in-game proof (Thai glyphs via Private Use Area clusters in the
  efigs font library, loaded through the mod loader) and the current coverage numbers.

## 0.1.0 — 2026-12-22

- Initial repository layout: `packs/` (th-menu, th-sub-l1, th-sub-l2, th-sub-l3), `translation/`, `tools/`, `docs/`.
- Starter Thai translation: 213 menu/UI + settings strings; 32 dialogue lines at 3 tone levels.
- Toolchain: `lp-export-ref`, `lp-check-keys`, `lp-build-po`, `lp-import-mod`, `lp-make-pack`, `lp-verify`.
- Catalog format `packs/index.json` (schema 1) with per-file size + SHA-256.
