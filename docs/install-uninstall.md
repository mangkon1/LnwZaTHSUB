# Install and uninstall (what LnwZaTH does with a pack)

LnwZaTH never edits the game's original archives for language packs.

## Install (button "โหลดภาษา" / Load language)

1. Reads the selection in the launcher: menu language (`th` → pack `th-menu`) and subtitle
   language (`th-l1` → packs `th-sub-l1` + `th-story-l1`). Original subtitle language with
   menu English → no pack. Any Thai selection also needs the `th-mod` mod bundle.
2. Downloads `packs/index.json` from `https://raw.githubusercontent.com/mangkon1/LnwZaTHSUB/main`
   (or from the local folder / URL set in `lang_pack_source` in `LnwZaTH.ini`, for offline use).
3. For each needed pack: downloads `packs/<id>/pack.json` and every file listed in the catalog,
   checks byte size and SHA-256 against the catalog, re-hashes the saved file.
4. Stores the pack in the launcher folder: `<LnwZaTH>\langpacks\<id>\` (verified files) and
   records it in `<LnwZaTH>\langpacks\installed.json`.
5. Stages overlay packs under `<game folder>\LnwZaTH_LangPacks\<id>\` (overlay.tsv + pack.json).
   Nothing else in the game folder is touched; no original file is overwritten.
6. For `th-mod` (kind `mod`): installs the verified files into the launcher's mod folder using
   the manifest `dest` map:
   - `gta6_thai_mod.dll` → `<LnwZaTH>\mods\gta6_thai_mod.dll`
   - `gta6_thai.dll` → `<LnwZaTH>\mods\thai\gta6_thai.dll`
   - `gta6_thai_strings.tsv` → `<LnwZaTH>\mods\thai\gta6_thai_strings.tsv`
   - `font_00004.gfx` → `<LnwZaTH>\mods\thai\gta6_thai\replace\00004(1063799)@926563`
   The loader, Thai font and string table are now in place; LnwZaTH.exe loads them on the next
   game launch. Close the game before pressing Load language.
7. Status line shows the installed packs and versions.

The only packs now are `th-menu`, `th-sub-l1`, `th-story-l1` and `th-mod` (L1 only;
`th-sub-l2/l3` and `th-story-l2/l3` were removed). If an older `LnwZaTH.ini` still says
`sub_lang=th-l2` or `th-l3`, the launcher migrates it to `th-l1`.

## Uninstall (button "ลบแพ็กภาษา" / Remove packs)

- Asks for confirmation, then deletes only `<LnwZaTH>\langpacks\`,
  `<game folder>\LnwZaTH_LangPacks\` (path-checked to stay inside those two folders) and the
  four `th-mod` files listed above (plus empty `mods\thai` subfolders); other mods and original
  game files are untouched. Clears `installed.json`.

## Applying a pack in-game

Handled automatically by `th-mod`: the launcher installs the loader, Thai font replacement and
the 572,458-string table built from the translation TSVs into `<LnwZaTH>\mods\`. No archive
rebuild is needed; the game displays Thai menu/UI/subtitles on the next launch. In-game
subtitles must still be enabled in the game's own settings.
