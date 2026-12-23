# Recovered source for Slop Wars runtime fdb297aa

This branch is `review/first-brief` (0060dba) plus the scripts that were missing from every committed
source. They were recovered on 9 December 2026 from the frozen runtime itself, because no commit holds
the source that built it.

- Runtime: branch `review/runtime-fdb297aa`, commit 1dcc12cb, `Slop-Wars-fdb297aa-web.zip`
  (17,332,621 bytes, SHA-256 094bc1890081a5d813d79092e79d4e36076eed4456901dae66e03a0862b1aa4e),
  `index.pck` SHA-256 fdb297aa4fb27ba4047938a8939ecdf0f1a7124d01b0bb34e52c2ad388dbea48. Godot 4.7.2.
- Recovered from the PCK's compiled GDScript (`*.gdc`): `project/desk.gd`, `project/studio.gd`, and the new
  `project/studio_clutter.gd`, `project/command_deck.gd`, `project/chapter_title.gd`. Their `.uid` files
  carry the UIDs read from the runtime's `.godot/uid_cache.bin`.
- Everything else is first-brief unchanged. The runtime's settings (`project.binary`), shader, fonts,
  textures, import files, `cast_stage.gd` and `game_credits.gd` already match first-brief.

## What was lost
Comments and the original spacing in the five recovered scripts. Logic, names, strings and line numbers
are intact. The other scripts keep their comments.

## Verification (Godot 4.7.2.stable.official.ed1daf0bf, headless `--export-pack Web`)
- Control: the same recovery run on main's frozen PCK, rebuilt and exported, gives all 10 compiled
  scripts byte-identical to that frozen PCK.
- This branch exported gives a PCK of the same size (7,178,284 bytes) with the same 80 entries as
  fdb297aa. All 13 compiled scripts, `uid_cache.bin`, `project.binary`, remaps, import files, textures,
  fonts and the shader are byte-identical.
- Still different, and the same in the control: the two exported scenes (a 4-byte random `node_ids`
  value written at export) and the nine imported GLB scenes (a few bytes of re-import variation).
  So the whole PCK hash cannot match; its contents do.
- Headless run of `studio.tscn` for 600 frames: no errors.

`tools/pck-recovery/` holds the scripts used: `pck.py` (read a PCK), `dump.py`, `unz.js` (zstd via Node),
`gdc.py` (GDScript 4.7 token buffer to source), `norm.py`, `cmp.py` (compare two PCKs).
