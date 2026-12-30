#!/usr/bin/env bash
# Every screen-shape check the campaign and title have, upright and sideways (Duff, Dec 19: wide
# everywhere, the APK turns too). Run from project/. Needs godot 4.8 on PATH and xvfb-run.
#   - tests/title_layout.gd   at 390x844, 844x390, 1920x1080, 2340x1000: the painting full-bleed, foxes and lettering whole, buttons below them
#   - tests/campaign_layout.gd at 390x844 and 844x390 from the title, 844x390 turning the phone on
#     every screen, 844x390 through the studio days, 1920x1080 on the field
#   - tests/campaign_target_taps.gd at 390x844 and 844x390: a tap on each of three enemies picks that enemy
#   - tests/episode_burger_taps.gd at 390x844 and 844x390: the opening's three taps, left the instant each is taken,
#     are never asked for twice; Skip anywhere in the printer's swap leaves each ring on its own burger
#   - tests/campaign_fight_screen.gd: only what the turn needs is on the fight screen, and INFO has the rest
#   - tests/campaign_first_fight.gd: following the first fight's tip, and nothing else, gets One More; also its
#     rules, without a window, for every difficulty
#   - tests/campaign_turn_pick.gd: the phone turned while picking a target, then a tap picks the right enemy
#   - tests/campaign_ring.gd at 390x844 and 844x390: the crew boxes in every line-up, no fox hides an enemy, the
#     fox whose turn it is shows; and without a window: every attack lands on its own side and goes home
#   - tests/campaign_places.gd and tests/campaign_fight_route.gd: every fight is in the studio, and the crew
#     goes back to the right place after losing, retrying, winning and changing arcs
#   - tests/campaign_speaking_shot.gd at 844x390, 1024x768 and 2340x1080: a fox who talks with his paws is seen with them, over the box
#   - tests/fox_cast_tests.gd: every fox has his own body and his own face, in the scene, in dialogue and on ROLES
#   - tests/fox_parts_tests.gd: the foxes keep every face and paw shape and stay small in the download
#   - tests/episode_settings.gd: the opening's switches never cost a saved run, and Reduce motion holds the room still
#   - tests/episode_board.gd at 844x390 and 390x844, without a window: the build board's words stay on it, and no line
#     covers them held sideways
#   - tests/episode_touch_run.gd at 844x390 and 390x844, without a window: the whole prologue by real taps, doing what
#     the fights' tips say and winning, and again losing every fight once and trying it again
#   - tests/browser_save.gd: a browser closed right after a step keeps it (tools/web_close_check.mjs tries it in a real one)
#   - tests/campaign_save.gd: a full disk never costs the campaign's save, and leaving unsaved asks first
#   - tests/campaign_clear_card.gd: a won fight closed on its CLEAR card comes back to that card, and is paid once
#   - tests/campaign_to_prologue.gd: PROLOGUE, from the campaign's title, opens it with no error behind it
#   - tests/campaign_foes.gd: every enemy has its model, clips, budgets and feet on the floor
#   - tests/four_fox_tests.gd and tests/fox_arms_tests.gd: the crew walks to its marks, stands with the arms down and
#     the fingers curled, and gestures are short
#   - tests/campaign_settings.gd at 390x844 and 844x390: Reduce motion and Sound by real taps, the opening's save survives
#     them, and with motion reduced nothing but an attack moves
#   - tests/campaign_shots.gd  at 390x844 and 844x390 (screenshots, not a test) when WIDE_SHOTS is set
# A run passes only if it prints its PASS line and the log has no script error.
# Last line: WIDE CHECKS PASS or WIDE CHECKS FAIL.
#   WIDE_LOGS   where the logs go (default: a temp dir)
#   WIDE_SHOTS  a folder for the screenshot runs (skipped if unset)
#   WIDE_SECS   seconds per layout run (default 180)
set -u
out="${WIDE_LOGS:-$(mktemp -d)}"; mkdir -p "$out"; fail=0
secs="${WIDE_SECS:-180}"
judge() {  # name, log, pass-line
	if grep -q "$3" "$2" && ! grep -qE "SCRIPT ERROR|Parse Error" "$2"; then echo "ok    $1  ($(grep "$3" "$2" | tail -1))"
	else echo "FAIL  $1  (see $2)"; grep -E "^FAIL|SCRIPT ERROR|Parse Error" "$2" | sort | uniq -c | head -8; fail=1; fi
}
win() {  # size, log, script, args...
	local size="$1" log="$2" script="$3"; shift 3
	timeout "$((secs + 240))" xvfb-run -a godot --path . --rendering-driver opengl3 --resolution "$size" \
		--script "res://tests/$script" -- "$@" > "$log" 2>&1
}
# Everything that needs no window runs beside the ones that do, one at a time, with saves of its own.
rules="campaign_save campaign_to_prologue campaign_clear_card campaign_places campaign_fight_route campaign_foes campaign_first_fight"
without() {  # seconds, log, arguments for godot...
	local secs="$1" log="$2"; shift 2
	timeout "$secs" godot --headless --path . "$@" > "$out/$log.log" 2>&1
}
(
	export XDG_DATA_HOME; XDG_DATA_HOME="$(mktemp -d)"
	mkdir -p "$XDG_DATA_HOME/godot"; ln -s "$HOME/.local/share/godot/export_templates" "$XDG_DATA_HOME/godot/" 2>/dev/null
	without 400 ring-moves --fixed-fps 60 --script res://tests/campaign_ring.gd
	without 300 episode-settings --fixed-fps 30 --script res://tests/episode_settings.gd
	without 300 episode-board --fixed-fps 30 --script res://tests/episode_board.gd
	without 60 browser-save --script res://tests/browser_save.gd
	for run in win:844x390 win:390x844 lose:844x390 lose:390x844; do
		without 600 "prologue-${run%%:*}-${run##*:}" --fixed-fps 20 --script res://tests/episode_touch_run.gd -- "${run%%:*}" "${run##*:}"
	done
	for t in $rules four_fox_tests fox_arms_tests fox_cast_tests fox_parts_tests; do
		without 400 "$t" --script "res://tests/$t.gd"
	done
) & quiet=$!
for size in 390x844 844x390 768x400 1920x1080 2340x1000; do
	win "$size" "$out/title-$size.log" title_layout.gd "$out/title-$size.png"
	judge "title $size" "$out/title-$size.log" "^TITLE LAYOUT PASS"
done
timeout 300 xvfb-run -a -s "-screen 0 2400x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/campaign_title_fit.gd > "$out/campaign-title-fit.log" 2>&1
judge "campaign title, every button's words, seven shapes" "$out/campaign-title-fit.log" "^CAMPAIGN TITLE FIT PASS"
for size in 390x844 844x390; do      # Settings, Licenses: whole texts, readable, closes
	win "$size" "$out/licenses-$size.log" licenses_tests.gd
	judge "licenses $size" "$out/licenses-$size.log" "^LICENSES PASS"
done
win 390x844 "$out/layout-390x844.log" campaign_layout.gd "$secs" title
judge "campaign layout 390x844" "$out/layout-390x844.log" "^CAMPAIGN LAYOUT PASS"
win 844x390 "$out/layout-844x390.log" campaign_layout.gd "$secs" title
judge "campaign layout 844x390" "$out/layout-844x390.log" "^CAMPAIGN LAYOUT PASS"
win 844x390 "$out/layout-844x390-turn.log" campaign_layout.gd "$secs" title turn
judge "campaign layout 844x390, turning" "$out/layout-844x390-turn.log" "^CAMPAIGN LAYOUT PASS"
win 844x390 "$out/layout-844x390-days.log" campaign_layout.gd "$secs" days
judge "campaign layout 844x390, studio days" "$out/layout-844x390-days.log" "^CAMPAIGN LAYOUT PASS"
win 1920x1080 "$out/layout-1920x1080.log" campaign_layout.gd "$secs" field
judge "campaign layout 1920x1080, field" "$out/layout-1920x1080.log" "^CAMPAIGN LAYOUT PASS"
for size in 390x844 844x390; do
	win "$size" "$out/target-taps-$size.log" campaign_target_taps.gd ${WIDE_SHOTS:+"$WIDE_SHOTS/targets"}
	judge "target taps $size" "$out/target-taps-$size.log" "^CAMPAIGN TARGET TAPS PASS"
done
for size in 390x844 844x390; do
	timeout 900 xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 --resolution "$size" \
		--script res://tests/episode_burger_taps.gd > "$out/burger-$size.log" 2>&1
	judge "Duff's burger by touch $size" "$out/burger-$size.log" "^EPISODE BURGER TAPS PASS"
done
for size in 390x844 844x390 1280x720; do
	win "$size" "$out/fight-screen-$size.log" campaign_fight_screen.gd
	judge "fight screen $size" "$out/fight-screen-$size.log" "^CAMPAIGN FIGHT SCREEN PASS"
done
for size in 390x844 844x390; do
	win "$size" "$out/ring-$size.log" campaign_ring.gd
	judge "ring $size" "$out/ring-$size.log" "^CAMPAIGN RING PASS"
done
for size in 844x390 1024x768 2340x1080; do
	win "$size" "$out/speaking-$size.log" campaign_speaking_shot.gd
	judge "paws over the dialogue box $size" "$out/speaking-$size.log" "^CAMPAIGN SPEAKING SHOT PASS"
done
for size in 390x844 844x390; do
	win "$size" "$out/first-fight-$size.log" campaign_first_fight.gd
	judge "first fight $size" "$out/first-fight-$size.log" "^CAMPAIGN FIRST FIGHT PASS"
done
for size in 390x844 844x390; do
	win "$size" "$out/settings-$size.log" campaign_settings.gd
	judge "settings and reduced motion $size" "$out/settings-$size.log" "^CAMPAIGN SETTINGS PASS"
done
win 390x844 "$out/turn-pick.log" campaign_turn_pick.gd
judge "turning the phone while picking a target" "$out/turn-pick.log" "^CAMPAIGN TURN PICK PASS"
wait "$quiet"
judge "ring, every attack" "$out/ring-moves.log" "^CAMPAIGN RING PASS"
judge "the opening's settings: a save is never lost to a switch, Reduce motion holds still" "$out/episode-settings.log" "^EPISODE SETTINGS PASS"
judge "the build board, in every state the story shows it in" "$out/episode-board.log" "^EPISODE BOARD PASS"
judge "a browser closed right after a step" "$out/browser-save.log" "^BROWSER SAVE PASS"
for run in win:844x390 win:390x844 lose:844x390 lose:390x844; do
	judge "the prologue by touch, $run" "$out/prologue-${run%%:*}-${run##*:}.log" "^EPISODE TOUCH PASS"
done
for t in $rules; do      # where fights, stories and maps happen
	judge "$t" "$out/$t.log" "^CAMPAIGN .* PASS"
	grep -E "^route|^PASS  " "$out/$t.log" | sed 's/^/      /'
done
for t in four_fox_tests:'FOUR FOX' fox_arms_tests:'FOX ARMS' fox_cast_tests:'FOX CAST' fox_parts_tests:'FOX PARTS'; do      # the crew stands, walks and gestures like people do, each as himself
	judge "${t%%:*}" "$out/${t%%:*}.log" "^${t##*:} PASS"
done
if [ -n "${WIDE_SHOTS:-}" ]; then
	for size in 390x844 844x390; do
		win "$size" "$out/shots-$size.log" campaign_shots.gd "$WIDE_SHOTS/$size" 120 3 1.5 1.2
		grep "^SHOTS" "$out/shots-$size.log" || echo "no screenshots at $size"
	done
fi
[ "$fail" = 0 ] && echo "WIDE CHECKS PASS" || echo "WIDE CHECKS FAIL"
exit $fail
