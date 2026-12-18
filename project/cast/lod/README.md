# Slop Wars fox LOD tiers (Foxboard triangle standard, Amendment 1) — Batch 1

Not wired into the game. Nothing here changes `episode/stage.gd` or any rig the game loads; Duff judges
the renders first.

## Counts (read by Godot 4.8 from the imported meshes; bytes = the GLB file)

| Fox | Cut-in tris | Cut-in GLB | Gameplay tris | Gameplay GLB | Distant tris | Distant GLB |
|---|---|---|---|---|---|---|
| Blitzo | 35,000 | 13.37 MB | 9,999 | 4.54 MB | 2,950 | 1.34 MB |
| Claude | 35,000 | 14.01 MB | 9,998 | 4.64 MB | 2,948 | 1.35 MB |
| Torque | 34,999 | 13.80 MB | 9,999 | 4.54 MB | 2,950 | 1.34 MB |
| Vig | 35,994 | 13.96 MB | 10,000 | 4.98 MB | 2,950 | 1.79 MB |

- Cut-in = the existing rig, untouched (`cast/rigs/*-35k-KinemIQ-talking.glb`, `cast/vig_rig/vig_rig_lidfix.glb`).
- **Vig's cut-in is 35,994**: 35,000 body + 738 third-eye lid (blink keys) + 256 studio-logo inset, 994 over the
  35k ceiling. Left as is because the brief says the cut-in is the existing rig as-is. Vig's lower tiers keep the
  lid and logo whole and spend the rest on the body (gameplay 9,006 body, distant 1,956 body).
- Every tier: same Skeleton3D as its cut-in (25 bones, same names, same order, bone rests identical to 0.0),
  max 4 influences per vertex, same talking-idle clip. Checked in `renders/counts.json`.

## How the tiers were made (`tools/lod/build_fox_lods.sh`)
1. `meshopt_lod.py`: the GLB is rewritten in place. Only the body primitive changes: meshoptimizer's
   attribute-aware, seam-aware collapse (UV + normal metric), so no triangle crosses a UV island and the source's
   baked maps stay valid on the source UVs. Skin weights are the source's, renormalised. Node graph, skin,
   inverse binds and animation are copied byte for byte. Textures resampled to 1024 (gameplay) / 512 (distant).
2. `bake_lod.py` (bpy 5.3.1, Cycles CPU): tangent normal + AO baked from the 35k source onto the LOD.
3. `patch_maps.py`: the baked normal replaces the source normal wherever the LOD's own triangles cover the atlas;
   AO goes into the ORM red channel and is hooked up as glTF occlusion. Vig's lid keeps the source maps.

Tried and dropped (the renders showed why): Blender decimate + fresh unwrap + full colour re-bake shattered
the faces and hair; a voxel remesh for the distant tier fused the arms to the body. 2.2k distant opened holes
in Torque's head even at the battle framing, so the distant tier sits at the top of the band (~2.95k).

## Renders (`renders/`, `tools/render_fox_lods.gd` + `tools/fox_lod_sheet.py`)
Godot 4.8, Compatibility renderer under xvfb (software GL), 390x844 portrait, Godot's automatic mesh LODs off.
- gameplay framing = stage.gd's "battle" shot (6.4 m, fov 38 widened for portrait like `_aim()`) + a 3x
  nearest-neighbour blow-up of those same pixels
- close framing = head and shoulders, 1.5 m, vertical fov 60
- flex = one fixed stress pose (shoulders, elbows, hip, knee, spine, neck, ear, tail) on every tier
Contact sheets: `renders/<fox>_lod_sheet.png`.

## What breaks (honest read of the renders)
- Gameplay LOD (~10k): no fox breaks. Losses seen at close framing: thinner ear rings and hair strand tips,
  slight faceting on the snout. Flex pose deforms like the cut-in on all four.
- Distant LOD (~2.95k): reads fine at the battle framing. At close framing all four show torn hair spikes,
  open slivers in the face and boots. It must never be shown in a talk or close shot.
- Not checked: a phone GPU, frame time, Godot's import of these at the game's own import settings in an export,
  any game code switching between tiers.
