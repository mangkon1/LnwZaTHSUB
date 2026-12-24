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

| pack | translated | translatable total | percent |
|---|---|---|---|
| `th-menu` | 36,027 | 36,027 | 100% |
| `th-sub-l1` | 321,042 | 321,042 | 100% |
| `th-story-l1` (story000.rpf) | 249,738 | 249,738 | 100% |

The translation TSVs started from converting the Thai mod (GT6 Thai Mod v2.3, 558,502 unique
mod rows) onto our table/hash keys and merging it over the earlier hand/MT translations.
The remaining translatable rows were filled from the repo translation memory (exact English
match), a local Thai translation model (`scb10x/typhoon-translate1.5-4b` with markup tokens
masked during translation and restored afterwards), and manual fixes for names, numbers and
token-heavy lines. Result: every overlay row contains Thai (nonThai=0) and no human-readable
text remains untranslated.

Coverage totals count translatable addressable entries. Entries left out are non-linguistic
and stay as-is in the game: pure control/markup tokens, emoji/number/contact fragments, a few
raw ASCII usernames, plus empty or non-hex named keys that overlays cannot address. Excluded
from the full source counts (36,888 / 323,915 / 253,811): menu 861, subtitles 2,873, story 4,073.
The subtitle pack also carries global-table prompt lines.

Only one tone level is kept (L1, original tone with full profanity). L2/L3 columns, packs and
options were removed from data, tools, launcher and docs.

## 1. Reference sheet (local only)

```powershell
tools\lp-export-ref.ps1 -Po american.po -Tsv translation\subtitles_th.tsv -Out ref\subtitles_th.ref.tsv
```

Writes `table<TAB>hash<TAB>english<TAB>thai` for the keys listed in the TSV. The output
contains original game text: `ref/` and `*.ref.tsv` are git-ignored.

## 2. Translate

- `translation/menu_ui.tsv` — `table<TAB>hash<TAB>thai`
- `translation/subtitles_th.tsv` — `table<TAB>hash<TAB>thai` (single Thai column, L1 only)
- `translation/story_th.tsv` — story000.rpf dialogue, same 3 columns (separate file:
  its keys are not in the `american` PO, so it builds its own pack `th-story-l1`)
- Follow `translation/glossary_menu.tsv` and `translation/glossary_subs.tsv` (single Thai
  rendering per term; keep the original tone/profanity of the source line).
- Keep placeholders (`{0}`, `~x~`, `$name`) and line breaks (`\n`) intact.
- Bulk MT helper `tools/lp-mt.ps1`: `-Engine typhoon` (local Ollama, one request per line),
  `-Engine google` (Google Cloud Translation v2 NMT, batch of unique lines; key from env
  `GOOGLE_TRANSLATE_API_KEY` or a local `-GoogleKeyFile`, never committed) or
  `-Engine hybrid` (Google first, lines failing the checker repaired by local Typhoon in the same
  run). Every line goes through the same checker; rejects stay in `<Out>.rejected.tsv`.
  The script is L1 only: `-Levels` accepts empty, `all` or `L1`; `L2`/`L3` are rejected.
  Optional `-TmFile <local tsv>` (english<TAB>thai, never committed): an English line whose
  remembered Thai text still passes the checker is reused without calling the engine.

## 3. Validate

```powershell
tools\lp-check-keys.ps1 -Po american.po -Tsv translation\menu_ui.tsv -Kind menu
tools\lp-check-keys.ps1 -Po american.po -Tsv translation\subtitles_th.tsv -Kind subtitle
```

Checks: key exists in PO, the 3 columns are complete, placeholder sets match the msgid,
msgstr is single-line. Exit code 1 on any problem. (Each run parses the ~48 MB PO; it takes a
couple of minutes.)

For story000 rows (no PO, wider markup) use the story checker with the local English JSON export:

```powershell
tools\lp-check-story.ps1 -JsonDir <json_en>\story000.rpf\4c1f373f979f756c.rpf -Tsv translation\story_th.tsv
```

It checks: table JSON present, key present, the single Thai column is filled, Thai script present
(no CJK/Hangul), and the wide token set `~[^~\s]{1,40}~` (plus `{...}` and `$name`) identical to
the English value, with an even number of `~`. Reports
`rows= tables= dup= skippedNamed= problems=` and exits 1 on any problem. `-JsonDir` is local
scratch (contains original text, never committed). When a table repeats a key, the TSV must still
hold each `table/hash` once. Only hex keys are addressable; non-hex "named" keys are skipped.

## 4. Build a PO and a mod

```powershell
tools\lp-build-po.ps1 -BasePo american.po -Overlay packs\th-menu\overlay.tsv -OutPo out\american_th_menu.po
tools\lp-build-po.ps1 -BasePo american.po -Source translation\subtitles_th.tsv -OutPo out\american_th_sub.po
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
  -Version 0.4.0 -TotalStrings 36888
tools\lp-make-pack.ps1 -Kind subtitle -Id th-sub-l1 -Name 'Thai subtitles' `
  -Source translation\subtitles_th.tsv -Version 0.12.0 -TotalStrings 323915
tools\lp-make-pack.ps1 -Kind subtitle -Id th-story-l1 -Name 'Thai story subtitles' `
  -Source translation\story_th.tsv -Version 0.4.0 -TotalStrings 253811
tools\lp-verify.ps1
```

`lp-make-pack.ps1` writes `packs/<id>/overlay.tsv` + `pack.json` and regenerates `packs/index.json`.
It requires 3-column TSVs and rejects any subtitle level other than 1 (L1 only); the expected
level defaults to 0 for menu and 1 for subtitle.
`lp-verify.ps1` re-hashes everything, checks counts, ids, `containsOriginalText == false`,
and that every subtitle row contains Thai script. Exit code 1 on mismatch.

The in-game mod bundle `packs/th-mod` (kind `mod`, manifest `files[]` with `dest` paths under
`<LnwZaTH>\mods\`) carries the loader, Thai font replacement and `gta6_thai_strings.tsv`
(572,458 strings) built from all three translation tables and the local mod font encoding.
`lp-verify.ps1` checks its files and hashes too; the launcher installs it automatically when
**Load language** is pressed (no archive rebuild).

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

1. Pick a table with gaps (menu or subtitle).
2. List untranslated keys from the exported English JSON into a local scratch file:

   ```powershell
   tools\lp-worklist.ps1 -JsonDir <json_en>\8410e9bb60b98d7e.rpf -Tsv translation\subtitles_th.tsv `
     -Table 000321b17c6ea590.zldbmt -Max 60 -Out D:\tmp\worklist.tsv
   ```

   Translate the rows in batches of 100–300, append to the TSV, run `lp-check-keys.ps1`.
3. When a batch is validated, re-run `lp-make-pack.ps1` with a higher version, `lp-verify.ps1`, commit.
4. The launcher picks up the new version on the next "Load language" press (status shows installed packs).

Because the packs are overlays keyed by table + hash, machine translation can be used as a
first pass and then hand-edited (L1 only) without touching the pipeline.

### Menu / UI batches

- Current set: 36,027 rows (100% of translatable menu/UI entries). 861 entries are excluded as
  empty/non-addressable or non-linguistic (control/markup tokens, raw codes/usernames).
- The 60 named (non-hex) global keys cannot be written to overlays; skip them.

### Subtitle batches

- 321,042 translated rows (100% of translatable subtitle entries; 2,873 excluded as
  empty/non-addressable or non-linguistic) across all 1,114 tables (including the global
  table, 27,615 rows). Bulk came from the converted Thai mod, with the remainder filled from
  translation memory, local MT and manual fixes.
- No human-readable subtitle gaps remain; only markup-only/raw entries are left as-is.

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
- Current story pack `th-story-l1` v0.4.0: 249,738 rows (100% of translatable story entries;
  4,073 empty/non-addressable or markup-only entries excluded), converted from the Thai mod
  plus repo translation memory, local MT and manual fixes. Notes for future edits: keep every
  `~...~` token and its order, `~n~~m~` splits stay between the two lines, `~tone~` segments
  keep their bracketed cues (`[scoff]` -> Thai bracket text), `~o~word~s~` keeps the inner word
  translated in Thai, "In Spanish:" becomes a Thai `(สเปน) ` prefix right after the `~t~` token,
  names are transliterated in Thai script only (no Latin letters in the Thai cells).
- Known limits: the 3 named keys (`bc45` in `99bdfc7339dbed5e.zldbmt`, `hGs-` in
  `b5caa5e67a861181.zldbmt`, `upHk` in `f1a402e33724a65b.zldbmt`) are not addressable and are
  skipped. The launcher selects the story pack: `LnwZaTH-LangPack.ps1` (`Get-LnwLpNeededIds`)
  asks for `th-sub-l1` + `th-story-l1` when Thai subtitles are chosen; the installed-pack status
  line shows `lang.pack_sub` ("Thai subtitles") and `lang.pack_story` ("Thai story") with no
  level number.

### Font cluster map

- Each new Thai word used in a batch needs a glyph cluster in the local map before it can be
  shown in-game; the map is extended in the same order as the batches and the font library is
  rebuilt once per batch (never committed).
