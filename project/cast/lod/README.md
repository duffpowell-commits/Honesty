# Slop Wars fox LOD tiers (Foxboard triangle standard, Amendment 1) — Batch 1, blending fix

Not wired into the game. Nothing here changes `episode/stage.gd` or any rig the game loads; Duff judges
the renders first.

## Counts (read by Godot 4.8 from the imported meshes; bytes = the GLB file)

| Fox | Cut-in tris | Cut-in GLB | Gameplay tris | Gameplay GLB | Distant tris | Distant GLB |
|---|---|---|---|---|---|---|
| Blitzo | 35,000 | 13.37 MB | 11,999 | 3.50 MB | 3,000 | 1.02 MB |
| Claude | 35,000 | 14.01 MB | 11,998 | 3.64 MB | 2,997 | 1.06 MB |
| Torque | 34,999 | 13.80 MB | 11,997 | 3.61 MB | 3,000 | 1.06 MB |
| Vig | 35,994 | 13.96 MB | 11,999 | 4.00 MB | 2,997 | 1.48 MB |

- Cut-in = the existing rig, untouched (`cast/rigs/*-35k-KinemIQ-talking.glb`, `cast/vig_rig/vig_rig_lidfix.glb`).
- **Vig's cut-in is 35,994**: 35,000 body + 738 third-eye lid (blink keys) + 256 studio-logo inset, 994 over the
  35k ceiling. Left as is because the brief says the cut-in is the existing rig as-is. Vig's lower tiers keep the
  lid and logo whole and spend the rest on the body (gameplay 11,005 body, distant 2,003 body).
- Every tier: same Skeleton3D as its cut-in (25 bones, same names, same order, bone rests identical to 0.0),
  max 4 influences per vertex, same talking-idle clip. Checked in `renders/counts.json`.

## Blending fix (Dec 18, after Duff's review: "These need better blending")
The fox meshes are mostly open shells (about 40k open edges on 35k triangles), so an even cut thins every
shell and opens white cracks and slivers in the face and hair. The fix spends the budget where the eye is:
the body mesh is split by dominant bone into head (Head + ears: face, hair, ears) and the rest, and each
half is simplified on its own with the vertices on the split locked so they still meet.
- Gameplay: 12k (top of the 8k-12k band, was 10k), head gets 55% (about 6.6k; an even cut gave it ~3.6k).
- Distant: 3k (top of the 1.5k-3k band, was 2.95k), head gets 40%; 50% left the legs and boots broken up at
  the battle framing, where this tier is used.
- Seen in the renders: Blitzo's and Torque's ear rings are back at gameplay, the mouth and cheek cracks are
  mostly gone, hair reads fuller; the distant faces no longer shatter into shards up close.
- Crack fill (Duff picked "remaining cracks" next): `grow_borders.py` moves every vertex on an open edge
  outward, in the surface's own plane, by 2 mm (gameplay) / 3 mm (distant), so neighbouring shells overlap
  instead of leaving a sliver of what is behind them. Claude's mouth lines and the red seam lines on the
  faces are gone at 12k (cleaner than the 35k cut-in); the distant faces hold together.
- The normal/AO re-bake is off (`BAKE=1` runs it): it left a white patch by Claude's eye and dark blotches in
  the hair. Every tier keeps the source UVs, so the source's own baked maps stay valid. Tried and dropped:
  2048 textures and edge-padding the atlas (no visible change: the lines were geometry, not texture bleed).
- Still there: the distant tier tears at the jackets and boots up close; it is for battle distance only.

## How the tiers were made (`tools/lod/build_fox_lods.sh`)
1. `meshopt_lod.py --head=F`: the GLB is rewritten in place. Only the body primitive changes, in two passes (head, rest): meshoptimizer's
   attribute-aware, seam-aware collapse (UV + normal metric), so no triangle crosses a UV island and the source's
   baked maps stay valid on the source UVs. Skin weights are the source's, renormalised. Node graph, skin,
   inverse binds and animation are copied byte for byte. Textures resampled to 1024 (gameplay) / 512 (distant).
2. `grow_borders.py`: closes hairline cracks between open shells (above).
3. Off unless `BAKE=1`: `bake_lod.py` (bpy 5.3.1, Cycles CPU) bakes tangent normal + AO from the 35k source and
   `patch_maps.py` puts them in the LOD (normal where the LOD covers the atlas, AO in the ORM red channel).

Tried and dropped (the renders showed why): Blender decimate + fresh unwrap + full colour re-bake shattered
the faces and hair; a voxel remesh for the distant tier fused the arms to the body. 2.2k distant opened holes
in Torque's head even at the battle framing, so the distant tier sits at the top of the band (~2.95k).

## Renders (`renders/`, `tools/render_fox_lods.gd` + `tools/fox_lod_sheet.py`)
Godot 4.8, Compatibility renderer under xvfb (software GL), 390x844 portrait, Godot's automatic mesh LODs off.
- gameplay framing = stage.gd's "battle" shot (6.4 m, fov 38 widened for portrait like `_aim()`) + a 3x
  nearest-neighbour blow-up of those same pixels
- close framing = head and shoulders, 1.5 m, vertical fov 60
- flex = one fixed stress pose (shoulders, elbows, hip, knee, spine, neck, ear, tail) on every tier. It puts the
  arms behind the back; Duff asked for freer arms (Dec 18) and gave the pose and skeleton work to GPT.
Contact sheets: `renders/<fox>_lod_sheet.png`.

## What breaks (honest read of the renders)
- Gameplay LOD (~12k): no fox breaks. Losses seen at close framing: slightly thinner hair strand tips,
  slight faceting on the snout. Flex pose deforms like the cut-in on all four.
- Distant LOD (~3k): reads fine at the battle framing. At close framing the faces hold together, but
  jackets and boots still tear. It must never be shown in a talk or close shot.
- Not checked: a phone GPU, frame time, Godot's import of these at the game's own import settings in an export,
  any game code switching between tiers.
