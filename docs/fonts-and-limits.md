# Fonts, engine limits and other things to know

## Thai glyphs in the game

The game ships six GFX font libraries (inside nested archives under `data.rpf`):

| font lib | file | size |
|---|---|---|
| `gfxfontlib_efigs` | `12_59491bd4a284bc97.gfx` | 926,563 B |
| `gfxfontlib_efigs` (je) | `10_ed9774cf8a0ba8f0.gfx` | 5,377,451 B |
| `gfxfontlib_japanese` | `11_1d069cd59c27ed5d.gfx` | — |
| `gfxfontlib_chinese_traditional` | `13_031b98c0ca4e8770.gfx` | — |
| `gfxfontlib_chinese_simplified` | `14_a5cad0ddd057bfdd.gfx` | — |
| `gfxfontlib_korean` | `15_bf57ad23ea1f2261.gfx` | — |

The code-point tables in `efigs` contain Latin, punctuation and currency (including U+0E3F ฿) but
**no Thai letters U+0E01–U+0E5B**. Written as plain Unicode, Thai text in the game's string
tables renders as missing-glyph boxes.

### What was proven in-game (local test, files not in this repo)

Thai text **can** be shown in the game with a custom font extension. The tested recipe:

1. **Font library layout** — `12_59491bd4a284bc97.gfx` (`gfxfontlib_efigs`) holds 17 tag-75 font
   records; each record carries its own glyph table with Em = 20480.
2. **Appending Thai glyphs** — a small local encoder/decoder (not shipped here) reads and rewrites
   the tag-75 records. Every original glyph is kept byte-identical (verified: 7,092 glyphs across
   the 17 fonts); Thai text is shaped with an SIL OFL Thai font (Sarabun), turned into glyphs in
   the same format and appended to each font. They are addressed through **Private Use Area code
   points from U+E000 upward** — one PUA code point = one short Thai word/cluster. The rebuilt
   library grew from 926,563 B to 1,433,203 B.
3. **String tables** — a Thai string is converted to the matching PUA sequence (a cluster map,
   about 90 clusters at the time of the test, kept in local scratch). New Thai words need new
   clusters: extend the map, re-run the font step, rebuild the GFX, convert the text, repack.
4. **Mod loading** — the rebuilt GFX and the converted string table were packed into a rebuilt
   `data.rpf` and loaded through the mod loader (below). On a test boot the pause menu's Game
   sub-menu showed one converted label (`โหลดเกม`) drawn with the new glyphs; the other labels
   stayed English. Screenshots, logs and checksums of that run are kept in local scratch only.

Consequences and limits:

- This repository ships **text packs only** (Thai strings keyed by hash). Font files, rebuilt
  archives and the font tool contain or process game content and are never committed.
- A Thai word outside the cluster map cannot be rendered yet; the map has to grow with the
  translation batches. Japanese/Chinese/Korean and the second efigs library were not extended in
  the test — only the main efigs library was.
- Fallback is still safe: any string that has no Thai conversion renders exactly as before.

## Mod loader

- A rebuilt archive has a new signature; the stock game does not accept it. The Vicerpf mod
  loader (`vicerpf_mods.dll`, not bundled here) is loaded and registered by the launcher at start:
  the launcher turns off the archive signature check and scans `mods\`. Put the DLL in `mods\`
  and the rebuilt files under `mods\rpf\` (for example `mods\rpf\data.rpf`). The loader writes
  `vicerpf_mods.log` (`registered`, list of rebuilt files it picked up).
- Nothing in the game folder is touched by the loader. Deleting the files from `mods\` returns
  the game to stock.
- During the test the real game folder stayed untouched: original `data.rpf` SHA-256 and the
  launcher ini were verified identical before and after; a backup of the mod files and a rollback
  script were kept in local scratch.

## Engine / tool limits

- PO import (`vicerpf lang import`) rejects text longer than the original string. Repacking a
  table that was edited directly does not run that check, but over-long text can still overflow
  fixed-size UI boxes — keep menu labels short.
- Practical experience from an earlier test: up to 3 changed string pages loaded fine; 5 changed
  pages crashed the game about 8 s after loading. Larger packs need testing before release.
- In-game verification so far: one Thai label in the pause menu with the custom font. A full
  translated pack has not been verified in-game yet.
- The global table has 36,888 entries; 36,828 have `0xXXXXXXXX` keys and 60 appear under
  non-hex names in the JSON export. Overlay packs only address `0xXXXXXXXX` keys; the named
  entries cannot be targeted yet (their values are usually shared with other, addressable keys).

## GitHub limits

- Regular git: files > 100 MB are rejected; > 50 MB warns. Packs are tiny (KB). A complete
  overlay for all strings would still be well below 50 MB.
- Rebuilt game archives (~481 MB) and anything containing game content are never committed;
  use GitHub Releases assets or external hosting, and do not include originals.
- `raw.githubusercontent.com` serves the `main` branch with CDN caching (a few minutes after push).
- No `.github/workflows` in this repo; updates are pushed manually by the maintainer.

## Legal

See [legal.md](legal.md). Short version: overlays store only Thai text keyed by hash, no original
text; a full translation of a game's script is still derived from a copyrighted work and can be
targeted by a DMCA notice — keep the repo takedown-friendly (no game files, no original text).
