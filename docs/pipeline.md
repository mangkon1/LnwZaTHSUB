# Translation pipeline

Tools are Windows PowerShell 5.1 scripts, ASCII only, in `tools/`. They share `lp-lib.ps1`.
Inputs outside this repository (PO export, Vicerpf, game folder) are referenced by path and are
never modified. Work on copies; write outputs to a scratch folder such as `D:\tmp\lp-test\`.

## 0. What the text is

| group | where | size (labels) | how it is used |
|---|---|---|---|
| Menu / UI / settings / HUD / pause / errors | `global` table `0691181643bace08.zldbmt` (in `data.rpf`) | 36,888 | menus, settings names + descriptions, buttons, short prompts |
| Dialogue / subtitles | `american_final.rpf` → nested `8410e9bb60b98d7e.rpf`, 1,114 `.zldbmt` tables (largest: `000321b17c6ea590.zldbmt`, 480 lines) | 287,027 | spoken lines, mission text |
| Story extra | `pack\story000\story000.rpf` (~20 GB archive) | 253,811 entries in the English archive (1,227 tables) | additional strings for story mode |

Full PO export of one language: 323,915 entries (36,888 global + 287,027 dialogue). Only the
`american` PO is needed as the base for Thai builds (msgctxt/msgid stay identical across
languages; only `msgstr` is replaced). 36,828 global keys are `0xXXXXXXXX`; the other 60 appear
under non-hex names in the JSON export and are not addressable by overlays (see
[fonts-and-limits.md](fonts-and-limits.md)).

### Current progress

| pack | translated | total | percent |
|---|---|---|---|
| `th-menu` | 1,009 | 36,888 | 2.74% |
| `th-sub-l1` / `l2` / `l3` | 3,116 | 323,915 | 0.96% |
| `th-story-l1` / `l2` / `l3` (story000.rpf) | 270 | 253,811 | 0.11% |

Subtitle rows (3,116): 480 lines in dialogue table `000321b17c6ea590.zldbmt` (complete), 203 in
`000e15194fb28fa7.zldbmt` (complete), 308 in `0010609ac46e069a.zldbmt` (complete), 462 in
`003631a1446a7cb8.zldbmt` (complete: 462/462 non-empty rows; the table has 468 entries, 6 are
empty source strings), 325 in `00a6c933686942c9.zldbmt` (complete), 478 in
`00f5f55f50efb45a.zldbmt` (complete), 452 in `01a3b20c5137700f.zldbmt` (complete), 383 lines
across 161 small dialogue tables (1-5 lines each; complete) and 25 global-table prompt lines.
Dialogue tables still at 0%: 946 of 1,114 (168 dialogue tables touched).

Story rows (270): 50 story000 tables at 3 levels — the first 7 tables (`0b98276edf8267bf`,
`4b11d7f4fbab2875`, `545bb02e46256055`, `7246ae89d2bd2938`, `9faf07650373d09c`,
`e56608870efbe031`, `eb9f32bfdc97903b`; 20-33 lines each) and 43 small tables (1-4 lines each,
95 lines, checkpoint 4). The other 1,177 story000 tables are at 0%.
Total known text: 577,726 strings (36,888 + 287,027 + 253,811).
Total translated: 4,395 rows (1,009 menu + 3,116 dialogue + 270 story, each at 3 levels where applicable).

`packs/*/pack.json` (`coverage`) and `packs/index.json` always carry the live numbers.

## 1. Reference sheet (local only)

```powershell
tools\lp-export-ref.ps1 -Po american.po -Tsv translation\subtitles_th.tsv -Out ref\subtitles_th.ref.tsv
```

Writes `table<TAB>hash<TAB>english<TAB>thai...` for the keys listed in the TSV. The output
contains original game text: `ref/` and `*.ref.tsv` are git-ignored.

## 2. Translate

- `translation/menu_ui.tsv` — `table<TAB>hash<TAB>thai`
- `translation/subtitles_th.tsv` — `table<TAB>hash<TAB>L1<TAB>L2<TAB>L3`
- `translation/story_th.tsv` — story000.rpf dialogue, same 5 columns as subtitles (separate file:
  its keys are not in the `american` PO, so it builds its own packs `th-story-l1/l2/l3`)
- Follow `translation/glossary_menu.tsv` and `translation/glossary_subs.tsv` (tone ladder:
  L1 keeps the original edge/profanity, L2 everyday words, L3 polite).
- Keep placeholders (`{0}`, `~x~`, `$name`) and line breaks (`\n`) intact.
- Bulk MT helper `tools/lp-mt.ps1`: `-Engine typhoon` (local Ollama, one request per line/level),
  `-Engine google` (Google Cloud Translation v2 NMT, batch of unique lines; key from env
  `GOOGLE_TRANSLATE_API_KEY` or a local `-GoogleKeyFile`, never committed; one level per run) or
  `-Engine hybrid` (Google first, lines failing the checker repaired by local Typhoon in the same
  run). Every line goes through the same checker; rejects stay in `<Out>.rejected.tsv`.
  Optional `-TmFile <local tsv>` (english<TAB>thai L1, never committed): for a single-level `-Levels L1`
  run, an English line whose remembered Thai text still passes the checker is reused without calling
  the engine.

## 3. Validate

```powershell
tools\lp-check-keys.ps1 -Po american.po -Tsv translation\menu_ui.tsv -Kind menu
tools\lp-check-keys.ps1 -Po american.po -Tsv translation\subtitles_th.tsv -Kind subtitle
```

Checks: key exists in PO, all required columns filled, placeholder sets match the msgid,
msgstr is single-line. Exit code 1 on any problem. (Each run parses the ~48 MB PO; it takes a
couple of minutes.)

For story000 rows (no PO, wider markup) use the story checker with the local English JSON export:

```powershell
tools\lp-check-story.ps1 -JsonDir <json_en>\story000.rpf\4c1f373f979f756c.rpf -Tsv translation\story_th.tsv
```

It checks: table JSON present, key present, 3 filled levels, Thai script in every level (no
CJK/Hangul), and the wide token set `~[^~\s]{1,40}~` (plus `{...}` and `$name`) identical to the
English value, with an even number of `~`. Reports `rows= tables= dup= skippedNamed= problems=`
and exits 1 on any problem. `-JsonDir` is local scratch (contains original text, never committed).
When a table repeats a key, the TSV must still hold each `table/hash` once. Only hex keys are
addressable; non-hex "named" keys are skipped.

## 4. Build a PO and a mod

```powershell
tools\lp-build-po.ps1 -BasePo american.po -Overlay packs\th-menu\overlay.tsv -OutPo out\american_th_menu.po
tools\lp-build-po.ps1 -BasePo american.po -Source translation\subtitles_th.tsv -Level 2 -OutPo out\american_th_sub_l2.po
tools\lp-import-mod.ps1 -GameDir "<game>" -Exe "<game>\<exe>" -Vicerpf "<path>\vicerpf.exe" `
  -Po out\american_th_menu.po -ModDir D:\tmp\lp-test\mod-menu [-PackOut D:\tmp\lp-test\pack-menu]
```

`lp-import-mod.ps1` runs `vicerpf --exe <exe> lang import <game> <po> -o <moddir>`, then
`vicerpf mod check <game> <moddir>`, then optionally `vicerpf mod pack <game> <moddir> -o <out>`.
It writes nothing into the game folder.

Notes from testing:
- Edits must not exceed the original string's length (over-long text is rejected by the import).
- Mod loading in-game needs the Vicerpf mod loader; the rebuilt `data.rpf` (~481 MB) has a new
  signature that the original game does not accept without the loader.
- Only 3 string pages of edits work safely; larger edits crash the game about 8 s after load.
- **What was actually verified in-game (Phase 1):** the loader path is `mods\vicerpf_mods.dll`
  plus rebuilt files under `mods\rpf\` (`mods\rpf\data.rpf`); the launcher registers the loader and
  `vicerpf_mods.log` confirms `registered`. The rebuilt archive held the extended Thai font
  library and a converted copy of the global table; the pause menu showed the Thai label
  `โหลดเกม` correctly. See [fonts-and-limits.md](fonts-and-limits.md) for the font recipe and
  limits (Private Use Area glyph clusters, cluster map, fallback to English).
- **In-game text needs the font extension.** Thai strings must first be converted to the PUA
  cluster codes of the custom font before they are written into a table; plain Thai Unicode
  renders as boxes. That conversion and the font/archive build stay local (they contain game
  content) — the repo only holds the TSV/overlay/packs.

## 5. Build packs, refresh catalog, verify

```powershell
tools\lp-make-pack.ps1 -Kind menu -Id th-menu -Name 'Thai menu / UI' -Source translation\menu_ui.tsv `
  -Version 0.2.0 -TotalStrings 36888
tools\lp-make-pack.ps1 -Kind subtitle -Id th-sub-l1 -Level 1 -Name 'Thai subtitles L1 (original)' `
  -Source translation\subtitles_th.tsv -Version 0.7.0 -TotalStrings 323915
# ... th-sub-l2 (Level 2), th-sub-l3 (Level 3)
tools\lp-make-pack.ps1 -Kind subtitle -Id th-story-l1 -Level 1 -Name 'Thai story subtitles L1 (original)' `
  -Source translation\story_th.tsv -Version 0.2.0 -TotalStrings 253811
# ... th-story-l2 (Level 2), th-story-l3 (Level 3)
tools\lp-verify.ps1
```

`lp-make-pack.ps1` writes `packs/<id>/overlay.tsv` + `pack.json` and regenerates `packs/index.json`.
`lp-verify.ps1` re-hashes everything, checks counts, ids, `containsOriginalText == false`,
and that every subtitle row contains Thai script. Exit code 1 on mismatch.

Note (0.4.0): the line-break check in `lp-make-pack.ps1` used a single-quoted regex
(`'[`r`n]'`), which in PowerShell matches the literal letters `r` and `n`, so any row containing
them (e.g. "Pester") was rejected as "text contains a line break". It now uses a double-quoted
regex (`"[`r`n]"`). Keep this in mind for other tools: backtick escapes are not processed inside
single-quoted strings.

Note (encoding): PowerShell 5.1 `>` / `Out-File` without `-Encoding UTF8` writes the console
code page (ANSI), so Thai text piped to a file becomes `?`. Helper scripts that produce
conversion input for the font step must read and write files with explicit UTF-8
(`[IO.File]::ReadAllLines` / `WriteAllText` with `[Text.Encoding]::UTF8`); otherwise the font
shows `?` glyphs in-game (seen in the first phase-2 test run, fixed by rewriting the selection
file with UTF-8).

## 6. Publish

Commit `packs/`, `translation/` and `docs/` to `main` of `mangkon1/LnwZaTHSUB`.
The launcher reads `https://raw.githubusercontent.com/mangkon1/LnwZaTHSUB/main/packs/index.json`.
Bump `-Version` whenever a pack's content changes.

## Batch plan for the remaining strings

1. Pick a table (e.g. `000321b17c6ea590.zldbmt` first — 480 dialogue lines).
2. List untranslated keys from the exported English JSON into a local scratch file:

   ```powershell
   tools\lp-worklist.ps1 -JsonDir <json_en>\8410e9bb60b98d7e.rpf -Tsv translation\subtitles_th.tsv `
     -Table 000321b17c6ea590.zldbmt -Max 60 -Out D:\tmp\worklist.tsv
   ```

   Translate the rows in batches of 100–300, append to the TSV, run `lp-check-keys.ps1`.
3. When a batch is validated, re-run `lp-make-pack.ps1` with a higher version, `lp-verify.ps1`, commit.
4. The launcher picks up the new version on the next "Load language" press (status shows installed packs).

Because the packs are overlays keyed by table + hash, machine translation can be used as a
first pass and then hand-edited per level (L1/L2/L3) without touching the pipeline.

### Menu / UI batches

- Current set: 1,009 hashes (369 distinct Thai labels) covering pause menu, game menu, buttons,
  settings, HUD toggles, photo mode, store and social labels, plus exact-case variants
  (`OK`/`Ok`, `GAME`, `ON/OFF`, ...).
- Next: scan the remaining short global-table values (length buckets 0–24 hold ~22,000 entries,
  many are proper names or fragments) and translate those that are real UI labels; longer
  values are descriptions and mission text and come after the labels.
- The 60 named (non-hex) global keys cannot be written to overlays; skip them.

### Subtitle batches

- 287,027 dialogue entries in 1,114 tables; 3,116 translated lines so far (168 dialogue tables
  complete, 7 large ones: `000321b17c6ea590.zldbmt` 480/480, `000e15194fb28fa7.zldbmt` 203/203,
  `0010609ac46e069a.zldbmt` 308/308, `003631a1446a7cb8.zldbmt` 462/462 non-empty (the table has
  468 entries, 6 are empty source strings), `00a6c933686942c9.zldbmt` 325/325,
  `00f5f55f50efb45a.zldbmt` 478/478, `01a3b20c5137700f.zldbmt` 452/452, plus 161 small tables
  (1-5 lines each, 383 lines) and 25 global prompt lines in the subtitle packs).
- Work in table-sized batches: export the English reference locally, translate L1/L2/L3 with
  `glossary_subs.tsv`, validate, rebuild the three packs, bump versions, commit.
- Next: the 76 remaining tables in the 6-10 row range, then 11-15 rows, and so on; 946 dialogue
  tables are still at 0%.

### story000.rpf (Story extra)

- `ls -r` on the archive works (about 11 s, 160,082 lines); slower once because of a 90 s tool
  timeout. Layout: `story000.rpf/<16hex>.rpf/<16hex>.zldbmt` (depth 3); 15,951 `.zldbmt` files.
- There are 13 language archives, each with the same 1,227 `.zldbmt` tables. English is
  `4c1f373f979f756c.rpf`; others: `0405099303746447` zh-Hans, `05a2dcbe4c0a0b53` zh-Hant,
  `1dfdafd547a8b675` es-ES, `39cfba6b4cf5028e` es-MX, `4e7045bf72e7a731` pt-BR,
  `5141cd1de39048d8` ko, `8fefaa5512dd40a1` it, `bb0a680f74cbc517` fr,
  `d1b5e9e495077cef` de, `d297daa4fe93e1f8` ja, `eaa7edd666888de9` pl, `ec97d654b1df3e44` ru.
- Export: `vicerpf convert "<game>\pack\story000\story000.rpf\<arch>.rpf" -o <out>` with a
  nested path writes `<out>/story000.rpf/<arch>.rpf/<table>.zldbmt.json`
  (`vicerpf cat` returns raw binary, not JSON). The English export is done locally (1,227 JSON
  files, ~17 MB) at `D:\tmp\p1work\s0\json_en\story000.rpf\4c1f373f979f756c.rpf\` (not committed,
  contains original text).
- Size: 253,811 entries (253,808 hex keys + 3 named keys `bc45`, `hGs-`, `upHk` that overlays
  cannot address); 249,858 non-empty values; largest table `99bdfc7339dbed5e.zldbmt` (15,200
  lines); 630 tables have 100+ lines.
- Markup: 26,996 values carry tilde tokens that must be preserved exactly: `~sl:#:#~` (26,362),
  `~sl:#~` (16,028), `~tone~` (4,429), `~t~` (3,001), `~n~` (2,088), `~m~` (2,087), `~rp~` (161),
  `~BLIP_EMOJI_*~`, `~lr:#~`, `~o~`, `~s~`, `~COLOR_PURPLE~`, `~lr:#:#~` and others.
  Note: `lp-check-keys.ps1` placeholder regex (`~[A-Za-z0-9_]+~`) does not cover tokens with
  `:` or `#` such as `~sl:1.38~` / `~sl:#:#~`; there is no PO for story000 either, so story rows
  are validated with `tools\lp-check-story.ps1` (wide regex `~[^~\s]{1,40}~`).
- Worklist: `tools\lp-worklist.ps1 -JsonDir <json_en>\story000.rpf\4c1f373f979f756c.rpf -Table <name>`
  (the tool reads all `*.json` in the directory).
- First batch (0.5.0 / story packs v0.1.0): 7 small tables, 175 rows, kept in
  `translation/story_th.tsv` and published as `th-story-l1` / `th-story-l2` / `th-story-l3`
  (kind `subtitle`, levels 1-3, `TotalStrings` 253,811, coverage 175/253,811 = 0.0689%).
  Translation notes: keep every `~...~` token and its order, `~n~~m~` splits stay between the
  two lines, `~tone~` segments keep their bracketed cues (`[scoff]` -> Thai bracket text),
  `~o~word~s~` keeps the inner word translated in Thai, "In Spanish:" becomes a Thai `(สเปน) `
  prefix right after the `~t~` token, names are transliterated in Thai script only (no Latin
  letters in the Thai cells).
- Checkpoint 4 (0.7.0 / story packs v0.2.0): 43 small story000 tables (1-4 lines each, 95 rows)
  added -> 50 tables / 270 rows total (coverage 270/253,811 = 0.1064%). "In Spanish:" rows
  without a `~t~` token take the Thai `(สเปน) ` prefix at the start of the line.
- Known limits: the 3 named keys (`bc45` in `99bdfc7339dbed5e.zldbmt`, `hGs-` in
  `b5caa5e67a861181.zldbmt`, `upHk` in `f1a402e33724a65b.zldbmt`) are not addressable and are
  skipped. Since checkpoint 4 the launcher selects the story packs: `LnwZaTH-LangPack.ps1`
  (`Get-LnwLpNeededIds`) asks for `th-story-lN` together with `th-sub-lN` whenever a Thai
  subtitle level N is chosen, and the installed-pack status line shows `lang.pack_story`
  ("Thai story L{n}" / "เนื้อเรื่องไทย ระดับ {n}"). Checked with the offline catalog and a
  sandbox UI smoke (status line, `installed.json`, cached + staged files match `packs/index.json`).
- Next: remaining 1,177 story000 tables; export one table at a time with `lp-worklist.ps1`,
  translate in chunks, validate with `lp-check-story.ps1`, rebuild the story packs and bump
  versions.

### Font cluster map

- Each new Thai word used in a batch needs a glyph cluster in the local map before it can be
  shown in-game; the map is extended in the same order as the batches and the font library is
  rebuilt once per batch (never committed).
