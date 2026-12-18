#!/bin/bash
# Rebuild the Slop Wars fox LOD tiers (Foxboard triangle standard, Amendment 1). Run from project/.
# Needs python3 with numpy, Pillow and meshoptimizer.
# Steps: meshopt_lod.py (head-weighted cut, source UVs and maps kept) -> grow_borders.py (closes hairline
# cracks between open shells). The normal/AO re-bake (bake_lod.py + patch_maps.py, needs bpy 5.3.1) is
# off since Dec 18: it left a white patch by Claude's eye and dark blotches in the hair, and the source's
# own baked maps stay valid because every tier keeps the source UVs. Set BAKE=1 to run it anyway.
set -e
S=$(cd "$(dirname "$0")" && pwd)
one() { # src out total_tris tex cage head_fraction grow_m
  python3 "$S/meshopt_lod.py" "$1" "$2" "$3" "$4" --head=$6 | grep -E "LODINFO|^head"
  python3 "$S/grow_borders.py" "$2" "$7"
  if [ "${BAKE:-0}" = 1 ]; then
    d=$(mktemp -d); python3 "$S/bake_lod.py" "$PWD/$1" "$PWD/$2" "$4" "$5" "$d" > /dev/null
    python3 "$S/patch_maps.py" "$2" "$d"; rm -rf "$d"
  fi
}
for F in Blitzo Claude Torque; do f=$(echo $F | tr A-Z a-z); mkdir -p cast/lod/$f
  one cast/rigs/$F-35k-KinemIQ-talking.glb cast/lod/$f/$F-gameplay-12k.glb 12000 1024 0.02 0.55 0.002
  one cast/rigs/$F-35k-KinemIQ-talking.glb cast/lod/$f/$F-distant-3k.glb 3000 512 0.03 0.4 0.003
done
mkdir -p cast/lod/vig
one cast/vig_rig/vig_rig_lidfix.glb cast/lod/vig/Vig-gameplay-12k.glb 12000 1024 0.02 0.55 0.002
one cast/vig_rig/vig_rig_lidfix.glb cast/lod/vig/Vig-distant-3k.glb 3000 512 0.03 0.4 0.003
