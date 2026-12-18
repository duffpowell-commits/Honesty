#!/bin/bash
# Rebuild the Slop Wars fox LOD tiers (Foxboard triangle standard, Amendment 1). Run from project/.
# Needs python3 with numpy, Pillow, meshoptimizer, and bpy 5.3.1 (pip) for the bake.
set -e
S=$(cd "$(dirname "$0")" && pwd)
one() { # src out total_tris tex cage
  python3 "$S/meshopt_lod.py" "$1" "$2" "$3" "$4" | grep LODINFO
  d=$(mktemp -d); python3 "$S/bake_lod.py" "$PWD/$1" "$PWD/$2" "$4" "$5" "$d" > /dev/null
  python3 "$S/patch_maps.py" "$2" "$d"; rm -rf "$d"
}
for F in Blitzo Claude Torque; do f=$(echo $F | tr A-Z a-z); mkdir -p cast/lod/$f
  one cast/rigs/$F-35k-KinemIQ-talking.glb cast/lod/$f/$F-gameplay-10k.glb 10000 1024 0.02
  one cast/rigs/$F-35k-KinemIQ-talking.glb cast/lod/$f/$F-distant-3k.glb 2950 512 0.03
done
mkdir -p cast/lod/vig
one cast/vig_rig/vig_rig_lidfix.glb cast/lod/vig/Vig-gameplay-10k.glb 10000 1024 0.02
one cast/vig_rig/vig_rig_lidfix.glb cast/lod/vig/Vig-distant-3k.glb 2950 512 0.03
