#!/usr/bin/env bash
# Runs the episode touch runs against an exported index.pck (the exact runtime), 4 at a time.
PCK=$1; T=$2; OUT=$3; mkdir -p "$OUT"
runs="win:844x390 lose:844x390 lose_green:844x390 lose_drift:844x390 lose_backlog:844x390 lose_scope:844x390 resume:844x390 resume_backlog:844x390 menu:844x390 slip:844x390 win:390x844 lose:390x844 slip:390x844 menu:390x844"
one() { m=${1%%:*}; s=${1##*:}; cd /tmp && timeout 1500 xvfb-run -a godot --rendering-driver opengl3 --resolution $s --main-pack "$PCK" --script "$T/episode_touch_run.gd" -- $m > "$OUT/$m-$s.log" 2>&1; }
export -f one; export PCK T OUT
printf '%s\n' $runs | xargs -P 2 -I{} bash -c 'one {}'
cd /tmp && timeout 300 xvfb-run -a godot --rendering-driver opengl3 --resolution 844x390 --main-pack "$PCK" --script "$T/episode_bad_save.gd" > "$OUT/bad_save.log" 2>&1
fail=0
for r in $runs; do m=${r%%:*}; s=${r##*:}; if grep -q "EPISODE TOUCH PASS ($m, $s)" "$OUT/$m-$s.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$OUT/$m-$s.log"; then echo "ok    $m $s"; else echo "FAIL  $m $s"; fail=1; fi; done
if grep -q "EPISODE BAD SAVE PASS" "$OUT/bad_save.log" && ! grep -q "SCRIPT ERROR" "$OUT/bad_save.log"; then echo "ok    bad save"; else echo "FAIL  bad save"; fail=1; fi
[ $fail = 0 ] && echo "PCK RUNS PASS" || echo "PCK RUNS FAIL"
for s in 844x390 390x844; do cd /tmp && timeout 600 xvfb-run -a godot --rendering-driver opengl3 --resolution $s --main-pack "$PCK" --script "$T/opening_framing.gd" > "$OUT/framing-$s.log" 2>&1
 if grep -q "OPENING FRAMING PASS" "$OUT/framing-$s.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$OUT/framing-$s.log"; then echo "ok    framing $s"; else echo "FAIL  framing $s"; fi; done
