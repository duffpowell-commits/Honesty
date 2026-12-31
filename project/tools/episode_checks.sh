#!/usr/bin/env bash
# Every check the episode has, in one go. Run from project/:  tools/episode_checks.sh
# A run passes only if it prints its PASS line AND the engine logged no script error on the way
# (a scene that keeps running after it was replaced shows up there, not in the game).
# Needs godot 4.8 on PATH and xvfb-run. Last line: EPISODE CHECKS PASS or EPISODE CHECKS FAIL.
#   EPISODE_JOBS=3   touch runs side by side (each has its own save file); default 2
#   EPISODE_RUNS     "mode:size ..." to run only some
#   EPISODE_LOGS     where the logs go
#   EPISODE_SHOTS    a folder for screenshots, if wanted (runs in a window, and is far slower)
set -u
out="${EPISODE_LOGS:-$(mktemp -d)}"; mkdir -p "$out"; fail=0
runs="${EPISODE_RUNS:-win:844x390 lose:844x390 odd:844x390 resume:844x390 menu:844x390 win:390x844 lose:390x844 odd:390x844}"
judge() {  # name, log, pass-line
	if grep -q "$3" "$2" && ! grep -qE "SCRIPT ERROR|data\.tree is null|Parse Error" "$2"; then echo "ok    $1"
	else echo "FAIL  $1  (see $2)"; grep -E "^FAIL|TOUCH FAIL|SCRIPT ERROR|data\.tree" "$2" | sort | uniq -c | head -5; fail=1; fi
}
run() {  # mode:size
	local mode="${1%%:*}" size="${1##*:}"
	# Without a window it goes as fast as the computer can; pictures need one.
	if [ -z "${EPISODE_SHOTS:-}" ]; then
		timeout "${EPISODE_TIMEOUT:-600}" godot --headless --fixed-fps 20 --path . --script res://tests/episode_touch_run.gd -- "$mode" "$size" > "$out/$mode-$size.log" 2>&1
	else
		timeout "${EPISODE_TIMEOUT:-1500}" xvfb-run -a godot --path . --rendering-driver opengl3 --resolution "$size" \
			--script res://tests/episode_touch_run.gd -- "$mode" "$size" "$EPISODE_SHOTS" > "$out/$mode-$size.log" 2>&1
	fi
}
export -f run; export out
godot --headless --path . --script res://tests/episode_fights_tests.gd > "$out/rules.log" 2>&1
judge "the four fights" "$out/rules.log" "EPISODE FIGHTS PASS"
timeout 300 godot --headless --path . --script res://tests/episode_resume_tests.gd > "$out/resume_tests.log" 2>&1
judge "leaving and continuing at every moment" "$out/resume_tests.log" "EPISODE RESUME PASS"
timeout 300 xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 \
	--script res://tests/episode_bad_save.gd > "$out/bad_save.log" 2>&1
judge "bad save" "$out/bad_save.log" "EPISODE BAD SAVE PASS"
for size in 844x390 390x844; do      # Duff's burger by touch: left the instant a tap is taken; Skip all through the swap
	timeout 900 xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 --resolution "$size" \
		--script res://tests/episode_burger_taps.gd > "$out/burger-$size.log" 2>&1
	judge "burger taps $size" "$out/burger-$size.log" "EPISODE BURGER TAPS PASS"
done
for size in 844x390 390x844; do      # round 1: speaker shots, no line twice, portrait Skip clear
	timeout 600 xvfb-run -a godot --path . --rendering-driver opengl3 --resolution "$size" \
		--script res://tests/opening_framing.gd > "$out/framing-$size.log" 2>&1
	judge "opening framing $size" "$out/framing-$size.log" "OPENING FRAMING PASS"
done
# shellcheck disable=SC2086
printf '%s\n' $runs | xargs -P "${EPISODE_JOBS:-2}" -I{} bash -c 'run {}'
for spec in $runs; do
	mode="${spec%%:*}"; size="${spec##*:}"
	judge "touch $mode $size" "$out/$mode-$size.log" "EPISODE TOUCH PASS ($mode, $size)"
done
[ "$fail" = 0 ] && echo "EPISODE CHECKS PASS" || echo "EPISODE CHECKS FAIL"
exit $fail
