#!/usr/bin/env bash
# Every check the episode has, in one go. Run from project/:  tools/episode_checks.sh
# A run passes only if it prints its PASS line AND the engine logged no script error on the way
# (a scene that keeps running after it was replaced shows up there, not in the game).
# Needs godot 4.7.2 on PATH and xvfb-run. Last line: EPISODE CHECKS PASS or EPISODE CHECKS FAIL.
set -u
out="${EPISODE_LOGS:-$(mktemp -d)}"; mkdir -p "$out"; fail=0
judge() {  # name, log, pass-line
	if grep -q "$3" "$2" && ! grep -qE "SCRIPT ERROR|data\.tree is null|Parse Error" "$2"; then echo "ok    $1"
	else echo "FAIL  $1  (see $2)"; grep -E "^FAIL|TOUCH FAIL|SCRIPT ERROR|data\.tree" "$2" | sort | uniq -c | head -5; fail=1; fi
}
godot --headless --path . --script res://tests/episode_rules_tests.gd > "$out/rules.log" 2>&1
judge "rules" "$out/rules.log" "EPISODE RULES PASS"
for spec in ${EPISODE_RUNS:-win:844x390 lose:844x390 lose_drift:844x390 lose_scope:844x390 resume:844x390 menu:844x390 win:390x844 lose:390x844}; do
	mode="${spec%%:*}"; size="${spec##*:}"
	timeout 600 xvfb-run -a godot --path . --rendering-driver opengl3 --resolution "$size" \
		--script res://tests/episode_touch_run.gd -- "$mode" > "$out/$mode-$size.log" 2>&1
	judge "touch $mode $size" "$out/$mode-$size.log" "EPISODE TOUCH PASS ($mode, $size)"
done
[ "$fail" = 0 ] && echo "EPISODE CHECKS PASS" || echo "EPISODE CHECKS FAIL"
exit $fail
