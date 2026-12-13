# Office furniture · private art review

The playable 8 × 5.8 m office now contains Blitzo’s writing desk, Vig’s upright seat and ledger case, Torque’s ajar wardrobe, and the recovered chair. Draper’s storage is ready as a separate scene. The editable 21 × 16 m oak room was unavailable in this checkout, and the playable shell has no Draper bay. His furniture has no claimed room position.

![Local Godot Web build, desk shot at 844 by 390](web/wide.png)

### Compare the actual game

| Camera | Baseline at 390 × 844 | Fitted at 390 × 844 | Baseline at 844 × 390 | Fitted at 844 × 390 |
|---|---|---|---|---|
| Opening | [Before](game/base-390x844-opening.png) | [After](game/fit-390x844-opening.png) | [Before](game/base-844x390-opening.png) | [After](game/fit-844x390-opening.png) |
| Desk row | [Before](game/base-390x844-desks.png) | [After](game/fit-390x844-desks.png) | [Before](game/base-844x390-desks.png) | [After](game/fit-844x390-desks.png) |
| Patty | [Before](game/base-390x844-patty.png) | [After](game/fit-390x844-patty.png) | [Before](game/base-844x390-patty.png) | [After](game/fit-844x390-patty.png) |

These are uncropped native Godot frames at matching game states and camera cues. Idle poses vary. The opening shows the lamp and the QA tools best. The desk shot exposes the closet, recliner and top of the bookcase. Vig and Blitzo obscure much of the bookcase, particularly in portrait. During Patty, the table covers part of the closet. RAW, COOKED and both plates remain visible.

The [Web sequence](web) shows the normal title, opening, Skip, Start, Scan, marks, Coffee, a rotation to landscape, then Verify and the [next conversation](web/signed.png). The four `game/pair-*` files belong to the first fitted desk and recliner checkpoint, `160adc75a51bcfab2d5239d67da4d9210f0e5334`.

### Editable models and mesh counts

The five linked stills in this table are Blender studio renders. Each master uses metres, a floor origin, Z up and a front facing −Y. GLBs use Y up and face +Z. Counts are Godot 4.8 full-detail triangles before any runtime LOD selection.

| Prop and Blender still | Editable master | GLB name | Triangles | Surfaces |
|---|---|---|---:|---:|
| [Writing desk](stills/blitzo-writing-desk.png) | [Desk](blitzo-writing-desk.blend) | blitzo-writing-desk | 3,244 | 13 |
| [Upright recliner](stills/vig-recliner.png) | [Recliner](vig-recliner.blend) | vig-recliner | 6,400 | 16 |
| [Walnut bookcase](stills/walnut-bookcase.png) | [Linked cases and inserts](walnut-bookcase.blend) | walnut-bookcase | 2,276 | 1 |
| Draper’s upright archives | same master | draper-archives | 5,928 | 3 |
| Vig’s stacked ledgers | same master | vig-ledgers | 756 | 3 |
| [Filing cabinet](stills/draper-filing-cabinet.png) | [Cabinet](draper-filing-cabinet.blend) | draper-filing-cabinet | 3,868 | 5 |
| [Closet and contents](stills/torque-oak-closet.png) | [Wardrobe](torque-oak-closet.blend) | torque-oak-closet | 11,058 | 15 |

Seven unique GLBs occupy 2,470,644 bytes and contain 33,530 triangles. The new in-play pieces account for 23,734 triangles and 48 material surfaces. Counting the three retained workstations and the cushioned chair brings [fitted-office.tscn](../../../project/models/office-copy/fitted-office.tscn) to 27,202 triangles. These counts exclude the room, actors, Patty table and game-created QA tools.

- The 1.58 × 0.74 m walnut top sits at 0.76 m in the master. The game scales the desk to the existing QA station with the top at Y 1.08. The banker lamp, pencil, working draft and marked stack are separate nodes. The local ink pad and stamp transforms stayed in place.
- The fixed cognac chair sits in front of the ledger case. The bookcase is 1.086 × 0.433 × 2.049 m. [Vig](../../../project/models/office-copy/vig-bookcase.tscn) and [Draper](../../../project/models/office-copy/draper-bookcase.tscn) use one shared frame with separate inserts.
- The 1.394 m satin charcoal cabinet has a walnut plinth, brass labels and recessed pulls. The second drawer from the top has a separate box and runners. Its local opening offset is 0.178 m toward +Z. See the [isolated Godot view](stills/draper-godot-isolated.png) of [Draper’s storage scene](../../../project/models/office-copy/draper-storage.tscn). This is a neutral prop inspection outside the game.
- The 2.285 m oak wardrobe has one closed leaf and one open leaf. The fabric suit hangs from a hanger with hollow cuffs and no gloves. The skeleton rests on a weighted stand. All parts are static.
- The existing rear workstations were shifted and narrowed in X to 72%, 69% and 66% of their previous widths to leave space. Heights, desk marks, camera, actors, rules, dialogue, boss objects, animation and collision logic stayed unchanged. The original planning table remains under the Patty scene. The recovered chair faces the review desk. Both recovered files retain their original hashes and [source credit](../../slop-wars-office-copy.md).

### Source and checks

- The five [original reference sheets](../office-hero-props) passed their supplied SHA-256 list. All geometry and packed grain for these models were built in Blender 4.3.2. The sheets remain references. The drafts and pencil were moved after the first checkpoint for stamp clearance.
- Baseline `ab55fa28d04cde3696a7d28797f00b8342cc663c` on `art/office-copy`. Tested source `00006e0ec6632a9a7aae73dbc60122a86d7873c7` on `art/office-props-fit`. Project tree `db30636c12d4c8437f159387e36fc9349020df73`. All 257 tracked project files matched the isolated test copy after import.
- [Import excerpt](proof/import-excerpt.txt) and [mesh measurements](proof/meshes.txt) cover a fresh `--headless --path project --import` using `4.8.stable.official.6b1d9928d`, followed by instantiation of every GLB and scene. The import logged no warnings or errors. The assets have no rigs, animation tracks, added physics bodies or live lights. The [export helper](export_existing.py) reads the five masters and joins parts per movable assembly in memory. It uses vertex tints and shared materials, including shade inside the closet for the stage’s shadowless lights. A second pass reproduced all seven files byte for byte.
- [Portrait](proof/native-390x844.txt) and [landscape](proof/native-844x390.txt) were run with the project’s normal `res://episode/episode.tscn` entry point, fresh test saves and mouse events at actual control centers. Both reached Greenlight with two signed proofs after 15 taps, with animation time accelerated 3×. A [separate opening run](proof/opening.txt) advanced all 12 lines at 2×.
- [Clearance](proof/clearance.txt) uses the eight furniture groups extracted from the running game. No triangle intersections appeared in 28 pair tests. [624 movement samples](proof/opening-centers.txt) record frame, actor index, X and Z through the unskipped opening. EDGE measures actor center to nearest projected triangle edge. CLEARANCE uses the more conservative enclosing rectangle. The closest EDGE was 0.4000 m at the terminal, followed by 0.4005 m at the writing desk. This measures the opening path only and cannot exclude every animated limb or tail contact.
- [Local Web test](proof/web-touch.txt) used the project’s Web preset, loopback-only HTTP and Chromium mobile touch emulation at 390 × 844 and 844 × 390. [Local file hashes](proof/local-web-sha256.txt) identify that test export. No runtime was uploaded. The browser logged a missing favicon, pre-gesture audio and screenshot readback warnings. Native software rendering lacked V-Sync control. Early test shutdown during dialogue produced resource warnings on the baseline and a diagnostic run. Final native input runs allowed scene teardown and finished without those errors.
- Physical phone rendering, mobile frame rate, later encounters, full-game acceptance and the separate four-bay room remain unverified. The next placement dependency is the backed-up editable oak room and its actual Draper bay.

### Recheck from the repository root

```sh
sha256sum -c handoff/art/office-models/SHA256SUMS
blender -b --factory-startup -t 3 --python-exit-code 2 -P handoff/art/office-models/export_existing.py -- handoff/art/office-models /tmp/office-review-meshes
```

[SHA256SUMS](SHA256SUMS) lists the changed source, runtime assets, evidence and this guide. It excludes itself. No upstream branch, release or existing preview needs to change for review.
