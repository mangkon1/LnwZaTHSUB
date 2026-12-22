# Fonts, engine limits and other things to know

## Thai glyphs in the game — NOT available

The game ships six GFX font libraries (inside `american_final.rpf` / nested archives):

| font lib | file | size |
|---|---|---|
| `gfxfontlib_efigs` | `12_59491bd4a284bc97.gfx` | 926,563 B |
| `gfxfontlib_efigs` (je) | `10_ed9774cf8a0ba8f0.gfx` | 5,377,451 B |
| `gfxfontlib_japanese` | `11_1d069cd59c27ed5d.gfx` | — |
| `gfxfontlib_chinese_traditional` | `13_031b98c0ca4e8770.gfx` | — |
| `gfxfontlib_chinese_simplified` | `14_a5cad0ddd057bfdd.gfx` | — |
| `gfxfontlib_korean` | `15_bf57ad23ea1f2261.gfx` | — |

The code-point tables in `efigs` contain Latin, punctuation, currency (including U+0E3F ฿) but
**no Thai letters U+0E01–U+0E5B**. Japanese/Chinese/Korean libraries have only their own scripts.
So Thai text written into the game's string tables renders as missing-glyph boxes.

What can be done (in order of effort):
1. **Launcher subtitle band** (LnwZaTH `subs\script.json`, WPF system fonts) — works today for
   Thai because Windows supplies Thai fonts; independent of the game's font libraries.
2. **Custom GFX font library** — possible in principle (Vicerpf can `cat` a `.gfx` out, replace,
   import back), but the format is not documented by the tool; needs its own reverse-engineering
   project. Not done.
3. **Keep in-game Thai to characters the game already has** (Latin, digits, punctuation) —
   not acceptable for real Thai UI text.

## Engine / tool limits

- Mods only load with the Vicerpf mod loader (not bundled here). The rebuilt archive has a new
  header signature; the original RSA signature cannot be reproduced.
- Edits must fit in the original string length; the import step rejects longer text.
- Practical experience: ≤ 3 string pages of edits work; 5 changed pages crashed the game ~8 s
  after loading. Large full-table packs need testing before release.
- In-game verification of Thai packs has **not** been done in this round.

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
