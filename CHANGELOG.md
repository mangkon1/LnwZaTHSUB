# Changelog

## 0.13.0 — 2026-12-25

- New `th-mod` v0.12.0 pack (kind `mod`): in-game Thai mod bundle generated from the translation
  TSVs — `gta6_thai_mod.dll` loader, `gta6_thai.dll`, `gta6_thai_strings.tsv` (572,458 strings)
  and `font_00004.gfx` Thai font replacement. `containsOriginalText=false`.
- Launcher `LnwZaTH-LangPack.ps1`: **Load language** now also downloads/verifies `th-mod` and
  installs its files into `<LnwZaTH>\mods\` automatically; **Remove packs** removes the
  installed `th-mod` files too. One click handles packs + mod; closed-game guard before install.
- Catalog/verifier/tools: `packs/index.json` lists 4 packs, `lp-lib.ps1` builds mod entries,
  `lp-verify.ps1` validates mod files/hashes, `.gitattributes` stores DLL/GFX byte-exact.
- Docs updated for one-click install and the in-game mod bundle.

## 0.12.0 — 2026-12-24

- Converted Thai text from the Thai mod (GT6 Thai Mod v2.3) into the repo translation TSVs and
  completed the remaining translatable strings with translation memory, local Typhoon MT
  (masked markup tokens + validation) and manual fixes:
  - `translation/menu_ui.tsv`: 36,027 rows, coverage 100% of translatable entries (861 non-linguistic/empty/unaddressable excluded), nonThai=0.
  - `translation/subtitles_th.tsv`: 321,042 rows, coverage 100% (2,873 excluded), nonThai=0.
  - `translation/story_th.tsv`: 249,738 rows, coverage 100% (4,073 excluded), nonThai=0.
  - 558,502 unique mod rows decoded; existing repo translations kept where the mod has no row.
- L1 only: removed the L1/L2/L3 tier system across data, tools, packs, launcher and docs.
  - TSVs are now 3 columns (`table`, `hash`, `text`); `lp-check-keys.ps1`, `lp-check-story.ps1`,
    `lp-build-po.ps1`, `lp-make-pack.ps1`, `lp-mt.ps1` updated (subtitle level must be 1; L2/L3 rejected).
  - Packs rebuilt: `th-menu` v0.4.0 (36,027), `th-sub-l1` v0.12.0 (321,042), `th-story-l1` v0.4.0 (249,738), all coverage 100% of translatable entries.
  - Deleted `packs/th-sub-l2`, `packs/th-sub-l3`, `packs/th-story-l2`, `packs/th-story-l3`; `packs/index.json` lists only the 3 L1 packs.
  - Launcher (both live folder and repo mirror): subtitle choices are original / Thai (`th-l1`) only;
    old ini values `th-l2`/`th-l3` migrate to `th-l1`; locale keys `lang.sub_th_l2/l3` removed;
    status labels drop the level number (`lang.pack_sub` = Thai subtitles, `lang.pack_story` = Thai story).
  - Updated `README.md`, `README.en.md`, `translation/README.md`, `tools/README.md`, `docs/install-uninstall.md`,
    `docs/manifest.md`, `docs/pipeline.md`, `translation/glossary_subs.tsv`.

## 0.11.0 — 2026-12-24

- `th-sub-l1` v0.11.0: 103,389 -> 248,624 lines (76.76% of 323,915), level 1 only.
- `th-story-l1` v0.3.0: 270 -> 136,089 lines (53.62% of 253,811), level 1 only.
- `th-menu` v0.3.0: 1,009 -> 18,423 strings (49.94% of 36,888).
- `th-sub-l2/l3`, `th-story-l2/l3` unchanged (last three-level snapshot).

## 0.10.0 — 2026-12-24

- `th-sub-l1` v0.10.0: 4,993 -> 103,389 lines (31.92% of 323,915), level 1 only.
  - `tools/lp-mt.ps1`: new optional `-TmFile <local tsv>` translation memory for single-level
    `-Levels L1` runs: identical English text is reused when the remembered Thai still passes
    the checker, so no engine call is made for that line. The memory file holds English source
    text, stays local and is never committed.
- `th-sub-l2` / `th-sub-l3` stay at v0.9.0 (last three-level snapshot); `th-story-*` and
  `th-menu` unchanged.

## 0.9.0 — 2026-12-23

- `th-sub-l1` v0.9.0: 4,422 -> 4,993 lines (1.54% of 323,915). Adds 571 lines from the
  local-engine run (180 tables touched; new table `03531d46095b16d5.zldbmt` 249 lines).
  - `th-sub-l2` / `th-sub-l3` v0.9.0 are the last three-level snapshot at the same 4,993 lines.
  - Focus switched to **level 1 only** (raw profanity kept at full force, no softening);
    later rows carry L1 only and L2/L3 stay empty until those levels are translated.
- `tools/lp-mt.ps1`: new `-Levels` (level subset, e.g. `-Levels L1`: one request per line, other
  columns left empty) and `-L1StrictProfanity` (an English line with a swear word must keep real
  Thai profanity; otherwise reason `prof-L1`, retried once with a stronger hint).
- `tools/lp-mt.ps1`: new `-Engine google` (Google Cloud Translation v2 NMT: one request per batch
  of unique lines; API key from env `GOOGLE_TRANSLATE_API_KEY` or `-GoogleKeyFile <local file>`,
  never in git; one level per run) and `-Engine hybrid` (Google first for the whole batch, then any
  line that fails the checker is retried with the local Typhoon engine in the same run; rows that
  still fail go to `<Out>.rejected.tsv`). Same checker, output format and resume behaviour.
- `tools/lp-check-keys.ps1`: subtitle rows with L2 and L3 empty together are accepted as
  `pendingLevels` (L1-only rows) instead of a column error.
- `th-story-*` and `th-menu` unchanged.

## 0.8.0 — 2026-12-23

- `th-sub-l1` / `l2` / `l3` v0.8.0: 3,116 -> 4,422 lines (1.37% of 323,915).
  - 9 new dialogue tables (169 -> 178 touched out of 1,114; 4 of the new ones complete):
    `0186b402e5e80066.zldbmt` 25/25, `01ec8df622ef2652.zldbmt` 7/7,
    `0211a634ecfb6acd.zldbmt` 9/9, `029fc187b9897554.zldbmt` 8/8.
  - Partial: `02323300666d4e05.zldbmt` 216/224, `0247cc9e5d593dac.zldbmt` 5/16,
    `02b4efc2769c4919.zldbmt` 347/365, `02ba4f75e1a5e6c1.zldbmt` 372/381,
    `02bebafe8560606d.zldbmt` 317/659.
  - Translated with `tools/lp-mt.ps1` new local-engine mode (Ollama +
    `scb10x/typhoon-translate1.5-4b`, one request per tone level, same checker).
    Rows that fail the checker are logged to the local rejected file and stay pending.
- `th-story-*` and `th-menu` unchanged.
- Docs: progress numbers and pack command example versions.

## 0.7.0 — 2026-12-23

- `th-sub-l1` / `l2` / `l3` v0.7.0: 2,281 -> 3,116 lines (0.96% of 323,915).
  - `01a3b20c5137700f.zldbmt`: 0 -> 452/452 lines (table complete).
  - 161 small dialogue tables (1-5 lines each): 0 -> 383 lines (complete).
  - `003631a1446a7cb8.zldbmt` confirmed complete: 462/462 non-empty rows (the table has 468
    entries, 6 are empty source strings, nothing to translate); other tables unchanged
    (480 + 203 + 308 + 325 + 478 + 25 global prompt lines).
  - 168 dialogue tables touched out of 1,114 (all complete); 946 still at 0%.
- `th-story-l1` / `l2` / `l3` v0.2.0: 175 -> 270 lines (0.11% of 253,811).
  - 43 small story000 tables (1-4 lines each): 0 -> 95 rows; 50 tables total; 1,177 tables still
    at 0%.
- Launcher wiring: `Get-LnwLpNeededIds` (LnwZaTH-LangPack.ps1) now selects `th-story-lN` together
  with `th-sub-lN` for the chosen subtitle level; the installed-pack status line shows the new
  `lang.pack_story` label ("Thai story L{n}" / "เนื้อเรื่องไทย ระดับ {n}"). Verified with the
  offline catalog and a sandbox UI smoke (status line, `installed.json`, cached + staged files
  match `packs/index.json`).
- Docs: progress numbers, subtitle/story batch notes and launcher selection note.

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
