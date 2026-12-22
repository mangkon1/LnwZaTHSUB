# Changelog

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
