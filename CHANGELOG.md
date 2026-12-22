# Changelog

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
