# LnwZaTHSUB — Thai language packs for LnwZaTH

This repository holds **Thai language packs** for the LnwZaTH game launcher plus the
translation / verification / packaging tools. It contains only **keys (table + hash) and
Thai text** — never the game's original English text.

- Menu / UI pack: **Thai** (`th-menu`) — short, everyday words.
- Subtitle / dialogue packs: **Thai in 3 tone levels**
  - `th-sub-l1` Level 1 = original tone (full profanity)
  - `th-sub-l2` Level 2 = everyday words
  - `th-sub-l3` Level 3 = polite words
- The game's own languages (English, French, German, Spanish, Brazilian, Mexican, Italian,
  Polish, Russian, Japanese, Korean, Simplified/Traditional Chinese) are built in — no download needed.

> Current status is a **checkpoint set**: 1,009 menu strings, 4,993 dialogue lines
> (180 dialogue tables touched + 25 global prompt lines; this phase translates only **level 1**,
> full profanity, L2/L3 of new rows come in later passes) and 270 story000 lines × 3 levels
> (50 tables). See `packs/index.json` and `packs/*/pack.json` (`coverage`) for the exact numbers.

## For players

LnwZaTH → **Language** section above PLAY → pick menu language (Thai / English) and
subtitle language (in-game / Thai level 1–3) → press **Load language** (โหลดภาษา).
LnwZaTH downloads the needed pack from this repository, verifies size + SHA-256 and installs it;
**Remove packs** (ลบแพ็กภาษา) undoes it. See [docs/install-uninstall.md](docs/install-uninstall.md).

## For translators

```powershell
# 1) Build a local reference sheet (holds original text: keep it out of git)
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-export-ref.ps1 `
  -Po american.po -Tsv translation\subtitles_th.tsv -Out ref\subtitles_th.ref.tsv
# 2) Translate translation\*.tsv
# 3) Validate keys / columns / placeholders
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-keys.ps1 `
  -Po american.po -Tsv translation\subtitles_th.tsv -Kind subtitle
# ... story000 lines use the local English JSON export instead of a PO
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-story.ps1 `
  -JsonDir <json_en>\story000.rpf\4c1f373f979f756c.rpf -Tsv translation\story_th.tsv
# 4) Build a patched PO copy, import as a mod and check it
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-build-po.ps1 `
  -BasePo american.po -Source translation\subtitles_th.tsv -Level 2 -OutPo out\american_th_sub_l2.po
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-import-mod.ps1 `
  -GameDir "<game folder>" -Exe "<game folder>\<game exe>" -Vicerpf "<path>\vicerpf.exe" `
  -Po out\american_th_sub_l2.po -ModDir D:\tmp\lp-test\mod-sub-l2
# 5) Rebuild packs, refresh the index, verify
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind subtitle -Id th-sub-l2 -Level 2 `
  -Name 'Thai subtitles L2 (everyday words)' -Source translation\subtitles_th.tsv -Version 0.9.0 -TotalStrings 323915
# story packs: -Kind subtitle -Id th-story-l2 -Level 2 -Source translation\story_th.tsv -Version 0.2.0 -TotalStrings 253811
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-verify.ps1
```

Full pipeline: [docs/pipeline.md](docs/pipeline.md) · file formats: [docs/manifest.md](docs/manifest.md) ·
fonts & limits: [docs/fonts-and-limits.md](docs/fonts-and-limits.md) · legal: [docs/legal.md](docs/legal.md)

Thai README: [README.md](README.md)
