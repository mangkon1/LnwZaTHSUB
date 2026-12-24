# LnwZaTHSUB — Thai language packs for LnwZaTH

This repository holds **Thai language packs** for the LnwZaTH game launcher plus the
translation / verification / packaging tools. It contains only **keys (table + hash) and
Thai text** — never the game's original English text.

- Menu / UI pack: **Thai** (`th-menu`) — short, everyday words.
- Subtitle / dialogue packs: **Thai** (`th-sub-l1` + `th-story-l1`) — a single tone, L1,
  original tone with full profanity (L2/L3 were removed).
- The game's own languages (English, French, German, Spanish, Brazilian, Mexican, Italian,
  Polish, Russian, Japanese, Korean, Simplified/Traditional Chinese) are built in — no download needed.

> Current status: **100% of translatable text** is translated — menu/UI **36,027**, dialogue/subtitles **321,042** and story000 **249,738** rows (every row contains Thai script, nonThai=0). Initial bulk came from the Thai mod (GT6 Thai Mod v2.3, 558,502 unique rows); the remaining rows were filled from translation memory, a local Thai translation model and manual fixes. Non-linguistic entries (control/markup tokens, raw numbers/contact strings, some usernames) and empty/unaddressable keys (menu 861, subtitles 2,873, story 4,073) are left as-is and excluded from coverage. See `packs/index.json` and `packs/*/pack.json`.

## For players

LnwZaTH → **Language** section above PLAY → pick menu language (Thai / English) and
subtitle language (in-game / Thai) → press **Load language** (โหลดภาษา).
LnwZaTH downloads the needed packs (`th-menu`, `th-sub-l1`, `th-story-l1`) plus the `th-mod`
bundle (loader + Thai font + string table), verifies size + SHA-256, stages the overlay packs
and installs `th-mod` into `<LnwZaTH>\mods\` automatically, so the game shows Thai menu, UI
and subtitles without touching game archives. **Remove packs** (ลบแพ็กภาษา) undoes it and
removes the installed `th-mod` files. See [docs/install-uninstall.md](docs/install-uninstall.md).
All packs report 100% coverage of translatable strings.

## For translators

```powershell
# 1) Build a local reference sheet (holds original text: keep it out of git)
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-export-ref.ps1 `
  -Po american.po -Tsv translation\subtitles_th.tsv -Out ref\subtitles_th.ref.tsv
# 2) Translate translation\*.tsv (all files have 3 columns: table, hash, Thai text; L1 only)
# 3) Validate keys / columns / placeholders
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-keys.ps1 `
  -Po american.po -Tsv translation\subtitles_th.tsv -Kind subtitle
# ... story000 lines use the local English JSON export instead of a PO
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-story.ps1 `
  -JsonDir <json_en>\story000.rpf\4c1f373f979f756c.rpf -Tsv translation\story_th.tsv
# 4) Build a patched PO copy, import as a mod and check it
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-build-po.ps1 `
  -BasePo american.po -Source translation\subtitles_th.tsv -OutPo out\american_th_sub.po
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-import-mod.ps1 `
  -GameDir "<game folder>" -Exe "<game folder>\<game exe>" -Vicerpf "<path>\vicerpf.exe" `
  -Po out\american_th_sub.po -ModDir D:\tmp\lp-test\mod-sub
# 5) Rebuild packs, refresh the index, verify
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind subtitle -Id th-sub-l1 `
  -Name 'Thai subtitles' -Source translation\subtitles_th.tsv -Version 0.12.0 -TotalStrings 323915
# story packs: -Kind subtitle -Id th-story-l1 -Source translation\story_th.tsv -Version 0.4.0 -TotalStrings 253811
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-verify.ps1
```

Full pipeline: [docs/pipeline.md](docs/pipeline.md) · file formats: [docs/manifest.md](docs/manifest.md) ·
fonts & limits: [docs/fonts-and-limits.md](docs/fonts-and-limits.md) · legal: [docs/legal.md](docs/legal.md)

Thai README: [README.md](README.md)
