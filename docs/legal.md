# Legal and repository hygiene

1. **No original text.** `packs/**/overlay.tsv`, `translation/*.tsv` and `packs/*/pack.json`
   contain only table names, label hashes and Thai text. English source text never leaves the
   translator's machine. `tools/lp-export-ref.ps1` writes reference sheets to `ref/` which is
   git-ignored; `tools/lp-verify.ps1` fails if `containsOriginalText` is not `false`.
2. **No game files.** No `.rpf`, `.exe`, `.dll`, `keys.bin`, `tables.bin` or other game/runtime
   files in the repository. Only small text overlays, tools and documentation.
3. **Derivative work risk.** A translation of a game's script is derived from a copyrighted
   work. Even hash-keyed Thai-only files can be reported (DMCA). The maintainer should be ready
   to remove packs on request and must not mirror takedown notices into other repos.
4. **No DRM circumvention.** Modding uses only the user's own installed game files and publicly
   available open-source tools (Vicerpf, MIT). No keys are stored or redistributed here.
5. **Naming.** Repository text refers only to "LnwZaTH", "LnwZaTHSUB" and "the target title" /
   "ตัวเกม". Do not add the game's official name, developer or publisher.
6. **No game downloaders, torrents, magnets or self-updaters.** The only network feature is the
   launcher's pinned, SHA-256-verified fetch of language packs from this repository (or a user
   supplied local folder).
7. **License.** Tools and docs are under the same license as LnwZaTH (GPL-3.0, see `LICENSE`).
   Translations are contributed under the same terms.
