# Install and uninstall (what LnwZaTH does with a pack)

LnwZaTH never edits the game's original archives for language packs.

## Install (button "โหลดภาษา" / Load language)

1. Reads the selection in the launcher: menu language (`th` → pack `th-menu`) and subtitle
   language (`th-l1` → packs `th-sub-l1` + `th-story-l1`). Original subtitle language → no pack.
2. Downloads `packs/index.json` from `https://raw.githubusercontent.com/mangkon1/LnwZaTHSUB/main`
   (or from the local folder / URL set in `lang_pack_source` in `LnwZaTH.ini`, for offline use).
3. For each needed pack: downloads `packs/<id>/pack.json` and `packs/<id>/overlay.tsv`,
   checks byte size and SHA-256 against the catalog, re-hashes the saved file.
4. Stores the pack in the launcher folder: `<LnwZaTH>\langpacks\<id>\` (pack.json, overlay.tsv)
   and records it in `<LnwZaTH>\langpacks\installed.json`.
5. Stages a copy for the game under `<game folder>\LnwZaTH_LangPacks\<id>\` (overlay.tsv + pack.json).
   Nothing else in the game folder is touched; no original file is overwritten.
6. Status line shows the installed packs and versions.

Only three packs exist now: `th-menu`, `th-sub-l1` and `th-story-l1` (L1 only; `th-sub-l2/l3`
and `th-story-l2/l3` were removed). If an older `LnwZaTH.ini` still says `sub_lang=th-l2` or
`th-l3`, the launcher migrates it to `th-l1`.

## Uninstall (button "ลบแพ็กภาษา" / Remove packs)

- Asks for confirmation, then deletes only `<LnwZaTH>\langpacks\` and
  `<game folder>\LnwZaTH_LangPacks\` (path-checked to stay inside those two folders) and clears
  `installed.json`. Original game files are untouched.

## Applying a pack in-game (current limitation)

The installer stages the overlay and verifies it. Turning the overlay into a playable mod
(rebuilding `data.rpf` with `lp-build-po.ps1` + Vicerpf `lang import` / `mod pack`, then loading
it with the Vicerpf mod loader) is a separate step not yet automated inside the launcher —
see [pipeline.md](pipeline.md) sections 4–5 and [fonts-and-limits.md](fonts-and-limits.md).
