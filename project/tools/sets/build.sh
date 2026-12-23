#!/usr/bin/env bash
# Rebuilds every place in sets/ from code: no downloaded or generated models, no paid tools.
# Needs python3 with bpy (Blender 5), numpy, pillow and opencv-python-headless. About 15 minutes on 4 cores.
#   tools/sets/build.sh [set ...]      from project/; sets: office prologue pipeline archive dashboard history foundry play
set -eu
here="$(cd "$(dirname "$0")" && pwd)"; proj="$(cd "$here/../.." && pwd)"; work="$(mktemp -d)"; export DEC="$work/dec"; mkdir -p "$DEC"
python3 "$here/decals.py" "$DEC" "$proj/fonts"; python3 "$here/decals_play.py" "$DEC" "$proj/fonts"
declare -A PIC=([room]=office_room [props]=office_props)
declare -A EXP=([room]=2.1 [props]=2.1 [prologue_room]=1.0 [prologue_props]=1.0 [pipeline]=2.6 [archive]=1.8 [dashboard]=1.45 [history]=1.8 [foundry]=1.4 [play]=1.0)
for s in "${@:-office prologue pipeline archive dashboard history foundry play}"; do for id in $s; do
	(cd "$here" && python3 bake.py "$id" "$work/$id" 32 1); cp "$work/$id/$id.glb" "$proj/sets/"
	for f in "$work/$id"/*.npy; do n="$(basename "$f" .npy)"; python3 "$here/tone.py" "$f" "$work/$n.png" "${EXP[$n]}" 0
		python3 -c "import sys; from PIL import Image; Image.open(sys.argv[1]).save(sys.argv[2], quality=90, method=4)" "$work/$n.png" "$proj/sets/${PIC[$n]:-$n}.webp"; done
done; done
