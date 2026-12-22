#!/usr/bin/env bash
# Rebuilds enemies in foes/ from code: no downloaded or generated models, no paid tools.
# Needs python3 with bpy (Blender 5), numpy, pillow and opencv-python-headless. About 20 seconds an enemy.
#   tools/foes/build.sh [id ...]      from project/; no ids: all of them
set -eu
here="$(cd "$(dirname "$0")" && pwd)"; proj="$(cd "$here/../.." && pwd)"; work="$(mktemp -d)"
(cd "$here" && DEC="$work/dec" python3 build.py "$work/out" "${@:-all}")
python3 "$here/index.py" "$work/out" "$proj/foes"
