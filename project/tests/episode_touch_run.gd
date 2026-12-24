extends SceneTree
## Plays the episode through its real buttons, by tapping them where they are on screen.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 \
##       --script res://tests/episode_touch_run.gd -- win [folder for screenshots]
## Modes: win (start to the end card: what the guide box says while there is one, then best play),
## lose_green / lose_drift / lose_backlog / lose_scope (miss that incident's deadline, retry),
## odd (Duff's burger left after the second tap and picked up again, then the raw one tapped first; ends there),
## resume (leave mid-outage, come back through Continue, same turn), resume_backlog (leave in the
## second wave), menu (Title screen from the
## menu in the middle of a timed pause, then Restart incident: neither may hang), slip (starts at
## the four-fox release after a messy morning, uses up its wrong calls, takes the retry, ships).
## Uses its own save file. Every run also checks that each button's words and each spoken line fit their boxes.
## Last line: EPISODE TOUCH PASS, or the failures.

const Episode = preload("res://episode/episode.gd")
const Rules = preload("res://episode/rules.gd")
const SPEED := 6.0

var mode := "win"
var shots := ""
var finisher_teased := false
var nudged := {}          # incident -> the coach kept to a plain line there (no wrong call yet)
var helped := {}          # incident -> the coach said what to do there (after a wrong call)
var slip_taps := 0        # slip run: wrong calls made in the release before it slipped
var teased_at := -1       # wrong calls on the books when the one out-of-turn tap was made
var clock_shown := false
var call_teased := false  # win run: one wrong answer to a fox's question, once
var calls_made := {}      # the right answers given in the release
const MESSY := {"green": 2, "drift": 1, "backlog": 1, "scope": 1}
var lose_enc := ""        # lose runs: the incident to run the clock out in
var leave_enc := ""       # resume runs: the incident to walk out of
var shipped := false      # took "Ship it" on the green board
var mess_before := -1
var waves_seen := {}      # backlog: wave number -> how many came out of the drawer
var start_chaos := -1     # ...and the mess it began with
var dbl := {}             # the state a double tap was made in, checked on the next look
var dbl_done := false
var dbl_again := {}         # the button to tap a second time, next frame
var dbl_at := 0             # when the first tap was made (real msec)
var cue_seen := false
var boom_frames := 0
var ep: Node
var started := false
var cool := 0
var sim := 0.0
var frames := 0
var fails: Array[String] = []
var plan: Array = []
var plan_for := ""
var seen_cards: Array[String] = []
var taken := {}
var marks := {}          # chapter -> simulated seconds when it began
var outage_turns := -1
var outage_from := -1
var phase := 0
var kept := {}
var taps := 0
var heard := {}
var words_in := {}       # chapter -> words shown in the talk strip there
var small := 9999.0
var phase_at := 0
var advances := 0
var misfits := {}      # the smallest thing tapped, in real pixels
var title_at := -1.0     # simulated seconds when the title card first showed (after the 2.5 s splash)
var splash_seen := false # the canonical splash mark was on screen before the title

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	if args.size() > 1:
		shots = args[1]
		DirAccess.make_dir_recursive_absolute(shots)
	lose_enc = {"lose_green": "green", "lose_drift": "drift", "lose_backlog": "backlog", "lose_scope": "scope"}.get(mode, "")
	leave_enc = {"resume": "drift", "resume_backlog": "backlog"}.get(mode, "")
	Episode.save_path = "user://episode_touch_%s.cfg" % mode
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Episode.save_path))
	if mode == "slip":
		# A morning with a wrong call in every incident, and the false green shipped, saved at the release.
		var cfg := ConfigFile.new()
		cfg.set_value("run", "chapter", "finish")
		cfg.set_value("run", "carry", 2)
		cfg.set_value("run", "stats", {"turns": 40, "mistakes": 6, "done": ["patty", "green", "drift", "backlog", "scope"], "seen": [],
			"wrong": MESSY.duplicate(), "shipped": true})
		cfg.set_value("run", "rules", {})
		cfg.save(Episode.save_path)
		Episode.boot = "resume"
	Engine.time_scale = SPEED
	change_scene_to_file.call_deferred("res://episode/episode.tscn")

func check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)
		print("FAIL  ", what)

func snap(name: String) -> void:
	if shots == "" or taken.has(name):
		return
	taken[name] = true
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [shots, name, "%dx%d" % [root.size.x, root.size.y]])

func tap(b: Dictionary) -> void:
	var at: Vector2 = b.rect.get_center()
	var px: Vector2 = b.rect.size * root.get_final_transform().get_scale() if b.key != "" and b.label != "continue" else Vector2(999, 999)
	small = minf(small, minf(px.x, px.y))
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
	taps += 1
	cool = 3

func find(list: Array, key: String) -> Dictionary:
	for b in list:
		if b.key == key and not b.disabled:
			return b
	return {}

## Two states that play the same from here on have the same key: what the stage counts or names
## (which copy of a Tick this is, how often the board has been stamped) is left out.
func key_of(r: Rules) -> String:
	var d := r.to_dict()
	for f in ["message", "mistakes", "known", "parked", "stamped", "mob_seq"]:
		d.erase(f)
	d["chaos"] = d.chaos % Rules.SYNC_EVERY
	for m in d.get("mobs", []):
		m.erase("id")
	return var_to_str(d)

## The shortest winning line of play from here: [[fox, id, target], ...].
func solve(from: Rules) -> Array:
	var frontier: Array = [[from.to_dict(), []]]
	var seen := {key_of(from): true}
	var r := Rules.new()
	while not frontier.is_empty():
		var next: Array = []
		for item in frontier:
			for fox in 5:
				r.from_dict(item[0])
				for a in r.actions(fox):
					if not a.enabled:
						continue
					r.from_dict(item[0])
					r.act(fox, a.id, a.target)
					var path: Array = item[1] + [[fox, a.id, a.target]]
					if r.outcome == "won":
						return path
					if r.outcome == "" and not seen.has(key_of(r)):
						seen[key_of(r)] = true
						next.append([r.to_dict(), path])
		frontier = next
	return []

## The opening and Duff's burger are for somebody who has never seen the game or a line of code (Duff, Dec 22):
## no studio words in them, and the signs don't give the answer away before anybody has looked.
const JARGON := ["context", "sync", "proof", "glint", "sear", "verify", "cue", "driver", "commit", "repo", "merge", "deploy", "scan"]
var jargon := {}
var signs := {}
var swapped := false
var burger: Array = []      # what was tapped in Duff's burger, in order
func _newcomer() -> void:
	if ep.chapter in ["patty", "greenlight"] and ep.stage.patties[0].node.position.x > ep.stage.patties[1].node.position.x + 0.3:
		swapped = true
	if ep.chapter not in ["opening", "patty"] or ep.hud.phone or ep.hud.card.get("title", "") == "TOTAL FOXUP":
		return
	for c in ep.hud.box.get_children():
		if c is Label and not c.is_queued_for_deletion():
			for w in c.text.to_lower().replace("\n", " ").split(" ", false):
				if w.strip_edges().trim_suffix(".").trim_suffix(",").trim_suffix(":") in JARGON:
					jargon[c.text] = true
	for p in 2:
		var bit: Dictionary = ep.stage.patties[p]
		if ep.stage.table.visible:
			var looked: bool = ep.chapter == "patty" and ep.stats.lunch > 0 and ep.hud.mode == "choices" and not swapped
			var hidden: bool = ep.chapter == "opening" or (ep.chapter == "patty" and ep.stats.lunch == 0 and ep.hud.mode == "choices")
			if looked or hidden:
				signs[bit.name.text + (" after" if looked else " before")] = true

func _newcomer_done() -> void:
	check(jargon.is_empty(), "studio words in the tutorial: %s" % str(jargon.keys()))
	check(signs.has("? before") and signs.has("RAW after") and signs.has("COOKED after") and signs.size() == 3,
		"the patties' signs: %s" % str(signs.keys()))
	if mode != "win":
		return
	check(burger == ["look", "mark", "lines"], "Duff's burger took %s, not the three taps" % str(burger))
	for key in ["read", "honest", "rerun"]:
		for l in Episode.WHY[key]:
			check(heard.has(l), "never heard why (%s): %s" % [key, l])
	check(heard.has(Episode.FOCUS), "Focus was spent and nobody said what it is")
	check(swapped, "the printer never swapped the patties")

func finish(extra := "") -> void:
	if mode in ["win", "menu"]:
		_newcomer_done()
	var lines: int = ep.hud.history.size() if is_instance_valid(ep) else 0
	print("taps %d, smallest target %.0f px, simulated %.0f s%s" % [taps, small, sim, extra])
	# What a person would have to read, and how often they had to choose: the raw numbers behind any
	# estimate of how long this takes to play. (The simulated seconds above are animation only.)
	var words := 0
	for line in heard:
		words += line.split(" ", false).size()
	print("read: %d different lines, %d words; turns taken: %d" % [heard.size(), words, ep.stats.turns if is_instance_valid(ep) else -1])
	var inside := 0
	for c in Episode.TITLES:
		inside += words_in.get(c, 0)
	print("words by chapter: %s; inside the incidents: %d" % [str(words_in), inside])
	if mode != "slip":
		check(splash_seen, "the studio splash with the exact mark never showed")
		check(title_at >= Episode.SPLASH_SECONDS - 0.05, "the title came %.2f s in, before the %.1f s splash ended" % [title_at, Episode.SPLASH_SECONDS])
		print("splash: title card at %.2f s (splash %.1f s)" % [title_at, Episode.SPLASH_SECONDS])
	check(seen_cards.count("OUT OF TURNS") <= 1, "OUT OF TURNS was shown %d times in one attempt" % seen_cards.count("OUT OF TURNS"))
	print("EPISODE TOUCH PASS (%s, %dx%d)" % [mode, root.size.x, root.size.y] if fails.is_empty() else "EPISODE TOUCH FAIL: " + "; ".join(fails))
	quit(0 if fails.is_empty() else 1)

func _process(delta: float) -> bool:
	sim += delta
	frames += 1
	ep = current_scene
	if ep == null or not is_instance_valid(ep) or not ep.has_method("coach") or ep.hud == null:
		return false
	if frames > 30 * 60 * 24:      # a watchdog, sized for five incidents
		check(false, "ran out of time in chapter %s, mode %s" % [ep.chapter, ep.hud.mode])
		finish()
		return false
	if not marks.has(ep.chapter):
		marks[ep.chapter] = sim
	if title_at < 0.0 and ep.hud.card.get("title", "") == "TOTAL FOXUP":
		title_at = sim
	if title_at < 0.0 and not splash_seen:
		var sheet: Control = ep.get_node_or_null("Splash")
		if sheet != null and sheet.is_visible_in_tree():
			for t in sheet.find_children("*", "TextureRect", true, false):
				if t.texture == Episode.Wardrobe.LOGO and t.get_global_rect().size.x >= minf(root.size.x, root.size.y) * 0.4:
					splash_seen = true
	var r: Rules = ep.rules
	var line: String = ep.hud.speaker + ": " + ep.hud.words
	if not heard.has(line):
		heard[line] = true
		words_in[ep.chapter] = words_in.get(ep.chapter, 0) + ep.hud.words.split(" ", false).size()
	# Count the turns Claude is actually gone for.
	if r.enc == "drift" and r.offline() and outage_from < 0:
		outage_from = r.turns
	if r.enc == "drift" and outage_from >= 0 and outage_turns < 0 and r.fable:
		outage_turns = r.turns - outage_from
	_newcomer()
	if OS.has_environment("TOUCH_DEBUG") and frames % 150 == 0:
		print("[%d] %s mode=%s waiting=%s skipping=%s words=%s taps=%d" % [frames, ep.chapter, ep.hud.mode, ep.hud.waiting, ep.skipping, ep.hud.words.left(40), taps])
	if ep.at_controls and ep.chapter == "green" and not r.over() and ep.hud.card.is_empty() and not ep.hud.phone:
		var guide: Dictionary = ep.hud.guide
		if ep.hud.mode in ["foxes", "actions"] and r.checks_in("proven") == 0:
			var target := find(ep.hud.buttons(), guide.get("key", ""))
			check(not target.is_empty() and target.label == guide.label, "guide must identify a live button")
		else:
			check(guide.is_empty(), "guide points to a hidden button during playback, or after the first light is proven")
	_fit_check()
	if not dbl_again.is_empty():
		# The game drops a second tap for HOLD_MS of real time. On a slow machine this frame can come
		# later than that, and then it is not the double tap being tested: try again at the next chance.
		var late := Time.get_ticks_msec() - dbl_at
		if late >= int(ep.hud.HOLD_MS) - 10:
			print("double tap came %d ms after the first, outside the %d ms it tests: trying again later" % [late, int(ep.hud.HOLD_MS)])
			dbl_again = {}
			dbl = {}
			dbl_done = false
			return false
		tap(dbl_again)           # lands where a job button has just appeared
		taps -= 1
		dbl_again = {}
		return false
	if cool > 0:
		cool -= 1
		return false
	if ep.hud._held():           # like a person, wait for the bar to settle before the next tap
		return false
	if mode == "menu":
		return _menu_run()
	var hud: Control = ep.hud
	var list: Array = hud.buttons()
	if not dbl.is_empty():
		# The second tap of a double tap landed where a job button had just appeared. It must not count.
		check(hud.mode == "actions" and r.turns == dbl.turns and r.context == dbl.context and r.scanned == dbl.scanned,
			"a double tap on a fox went through to a job (mode %s, turn %d, Context %d)" % [hud.mode, r.turns, r.context])
		dbl = {}
	if not hud.card.is_empty():
		var title: String = hud.card.title
		if seen_cards.is_empty() or seen_cards[-1] != title:
			seen_cards.append(title)
			if title == "TOTAL FOXUP" and title_at < 0.0:
				title_at = sim
			print("card: %s  (%.0f s)" % [title, sim])
		snap("card_" + title.to_lower().replace(" ", "_"))
		return _card(title, list)
	if hud.phone:
		return false
	if hud.waiting and mode == "odd" and phase == 0 and ep.stats.lunch == 2:
		return _leave(r)         # marked and saved; the printer hasn't spun the table yet
	if hud.waiting:
		if ep.stage.offline_sign.visible:
			snap("outage_scene")
		if ep.stage.fable_body.visible and r.enc == "drift":
			snap("fable_scene")
		if ep.chapter == "opening" and not ep.stage.bursts.is_empty():
			boom_frames += 1
			if boom_frames == 2:
				snap("boom")
		if ep.chapter == "belch" and ep.stage.hydra.visible:
			snap("hydra_scene")
		if ep.chapter == "greenlight" and ep.stage.board.visible and ep.hud.words.begins_with("That was quick."):
			snap("greenlight_scene")
		if ep.chapter == "pileup" and not ep.stage.mob_nodes.is_empty() and ep.hud.speaker == "Blitzo":
			snap("pileup_scene")
		if ep.chapter == "end":
			snap("ending_scene")
			if ep.stage.qa_label.visible:
				snap("label_scene")
		for b in list:
			if b.label == "continue":
				tap(b)
				return false
		return false
	for c in hud.fx.get_children():
		if c.has_meta("stamp") and c.scale.x < 1.05:
			snap("stamp")
	match hud.mode:
		"foxes":
			snap("battle_" + r.enc)
			if r.scanned and r.turns > 0:
				snap("scanned_" + r.enc)
			# The room shows this incident's trouble and nobody else's.
			check(ep.stage.board.visible == (r.enc == "green"), "the build board is %s in %s" % ["up" if ep.stage.board.visible else "missing", r.enc])
			check(ep.stage.mob_nodes.size() == (r.mobs.size() if r.enc == "backlog" else 0),
				"%d mobs on the floor, the rules say %d (%s)" % [ep.stage.mob_nodes.size(), r.mobs.size(), r.enc])
			check(ep.stage.hydra.visible == (r.enc == "drift"), "the Hydra is %s in %s" % ["out" if ep.stage.hydra.visible else "missing", r.enc])
			# After the tutorial the coach says how things stand, not what to do, until a call goes wrong.
			if r.context > 0:
				# No wrong call: how things stand. One: a pointer that still names no move. Two: the answer.
				var tier: int = 0 if hud.hint in Episode.NUDGES[r.enc] else (1 if hud.hint in Episode.POINTERS[r.enc] else 2)
				# Since Dec 13 (Reynard's play, Duff's call) a red light's routing shows at every step.
				if r.enc == "green" and hud.hint == Episode.ROUTING and r.checks_in("red") > 0:
					tier = mini(r.mistakes, 2)
				check(tier == mini(r.mistakes, 2), "with %d wrong calls in %s the coach said: %s" % [r.mistakes, r.enc, hud.hint])
				if tier == 0:
					nudged[r.enc] = true
				else:
					helped[r.enc] = tier
			if r.enc == "backlog":
				if not waves_seen.has(r.wave):
					waves_seen[r.wave] = r.mobs.size()
					snap("wave_%d" % (r.wave + 1))
				var said := false
				for c in hud.box.get_children():
					if c is Label and c.text.begins_with("Wave %d of 3" % (r.wave + 1)):
						said = true
				check(said, "the brief doesn’t say which wave this is")
			if leave_enc == r.enc and phase == 0 and (r.outage == 2 if r.enc == "drift" else r.wave == 1 and r.mobs.size() < 3):
				return _leave(r)
			if lose_enc == r.enc and phase == 0:
				# Run the clock out: coffee whenever it is on offer, otherwise a job that wastes the turn.
				if start_chaos < 0:
					start_chaos = r.chaos
				var fox: int = Rules.COFFEE
				if r.enc == "drift" and r.scanned:
					var said := false
					for c in hud.box.get_children():
						if c is Label and c.text.begins_with("Scan: Logo needs Vig"):
							said = true
					check(said, "after the scan the brief doesn’t say which fox each head needs")
				if not r.scanned and r.enc != "scope" and r.context > 0:
					fox = Rules.TORQUE
				elif find(list, "fox%d" % Rules.COFFEE).is_empty():
					var tape_open: bool = r.actions(Rules.BLITZO).any(func(a): return a.id == "tape" and a.enabled)
					fox = {"green": Rules.BLITZO, "drift": Rules.BLITZO if tape_open else Rules.VIG,
						"backlog": Rules.TORQUE, "scope": Rules.TORQUE}[r.enc]
				var b := find(list, "fox%d" % fox)
				check(not b.is_empty(), "no button to waste a turn with")
				if not b.is_empty():
					tap(b)
				return false
			if leave_enc != "" and phase == 1:
				phase = 2
				var back := r.to_dict()
				for f in kept:
					if str(kept[f]) != str(back[f]):
						print("  differs: %s  left %s  back %s" % [f, kept[f], back[f]])
				check(back == kept, "came back to a different turn than the one left")
				if leave_enc == "drift":
					check(ep.stage.offline_sign.visible, "Claude isn’t shown offline after coming back")
				else:
					check(ep.stage.fable_body.visible and not Episode.Wardrobe.mesh_of(ep.stage.mover(Rules.CLAUDE).fox).visible,
						"Claude came back from the save without the Fable body")
				check(not ({"drift": "INCIDENT 2"}.get(leave_enc, "INCIDENT 3") in seen_cards.slice(seen_cards.rfind("TOTAL FOXUP"))), "the incident restarted instead of resuming")
			if not ep.hud.guide.is_empty():      # a new player does what the box says
				plan = []
				tap(find(list, ep.hud.guide.key))
				return false
			if plan_for != key_of(r) or plan.is_empty():
				# A careful player reads before acting; the shortest line would skip a look that costs no turn.
				var look: Dictionary = r.find_action(Rules.TORQUE, "scan")
				if r.enc in ["green", "backlog"] and not r.scanned and look.get("enabled", false):
					plan = [[Rules.TORQUE, "scan", -1]]
				else:
					plan = solve(r)
				check(not plan.is_empty(), "no winning line from here in " + r.enc)
				if plan.is_empty():
					finish()
					return false
			var step: Array = plan[0]
			var b := find(list, "fox%d" % step[0])
			check(not b.is_empty(), "fox button %d missing or disabled" % step[0])
			if b.is_empty():
				finish()
				return false
			tap(b)
			if not dbl_done and mode == "win" and step[0] == Rules.VIG:
				# Once, on Vig: in landscape his first job appears exactly where his own button was.
				dbl_done = true          # the same spot again on the next frame, as a thumb does
				dbl = {"turns": r.turns, "context": r.context, "scanned": r.scanned}
				dbl_again = b
				dbl_at = Time.get_ticks_msec()
		"actions":
			snap("actions_" + r.enc)
			for b in list:
				if not b.cue.is_empty():
					cue_seen = true
					snap("cues_" + r.enc)
					# ...and it has to be drawn, not only known
					var drawn := false
					for c in hud.box.get_children():
						if c is Label and c.text == b.cue[0] and b.rect.encloses(c.get_global_rect().grow(-1)):
							drawn = true
					check(drawn, "the scan cue “%s” is not drawn on its button" % b.cue[0])
			if lose_enc == r.enc and phase == 0:
				var b := {}
				for key in ["act:coffee:-1", "act:scan:-1", "act:tape:0", "act:tape:1", "act:tape:2", "act:pin:1", "act:ship:-1",
						"act:stamp:-1", "act:verify:-1"]:
					if b.is_empty():
						b = find(list, key)
				check(not b.is_empty(), "no wrong move to make")
				if b.is_empty():
					finish()
					return false
				tap(b)
				return false
			if not ep.hud.guide.is_empty():
				tap(find(list, ep.hud.guide.key))
				return false
			var step: Array = plan[0]
			var b := find(list, "act:%s:%d" % [step[1], step[2]])
			check(not b.is_empty(), "action %s missing or disabled" % str(step))
			if b.is_empty():
				finish()
				return false
			check(b.sub.contains("Focus") or b.sub.begins_with("Free"), "button doesn’t state its cost: " + b.sub)
			tap(b)
			_stepped(r, step)
		"choices" when ep.chapter == "patty":
			for id in ["look", "mark", "plain" if mode == "odd" and not "plain" in burger else "lines"]:
				var b := find(list, "choice:" + id)
				if not b.is_empty():
					snap("burger_" + id)
					burger.append(id)
					tap(b)
					break
		"choices":
			snap("finisher")
			# The finisher has an order. Torque is tried first, once, to hear him refuse;
			# after that the foxes go in the order that works.
			var want: Array = ["vig", "blitzo", "fable", "torque", "ship"]
			var calls: Array = list.filter(func(b): return b.key.begins_with("choice:do_") and not b.disabled)
			if not calls.is_empty():
				# A fox's own question: three answers, one of them what its incident taught.
				snap("release_call_%d" % calls_made.size())
				var right := {}
				for id in ["do_park", "do_cause", "do_check", "do_read"]:
					if right.is_empty():
						right = find(list, "choice:" + id)
				check(calls.size() == 3 and not right.is_empty(), "a release question with %d answers, the right one %s" % [calls.size(), "missing" if right.is_empty() else "there"])
				if right.is_empty():
					finish()
					return false
				# The answer is remembered only where the morning earned it: clean incident, or no false green shipped.
				if mode == "win":
					check(not right.cue.is_empty(), "a clean morning, and the right answer isn’t remembered: " + right.label)
				if mode == "slip":
					check(right.cue.is_empty(), "a messy morning, and the right answer is handed over: " + right.label)
				for b in calls:
					check(b.key == right.key or b.cue.is_empty(), "a wrong answer in the release carries a cue: " + b.label)
				if mode == "win" and not call_teased:
					call_teased = true
					for b in calls:
						if b.key != right.key:
							tap(b)
							return false
				calls_made[right.key] = true
				tap(right)
				return false
			if mode == "slip" and phase == 0:
				# Torque out of turn until the release slips: one spare call after a messy morning.
				check(slip_taps < 4, "four wrong calls in the release and it never slipped")
				if slip_taps < 4 and not find(list, "choice:torque").is_empty():
					slip_taps += 1
					want = ["torque"]
			elif not finisher_teased and not find(list, "choice:torque").is_empty():
				finisher_teased = true
				teased_at = ep.stats.mistakes
				want = ["torque"]
			var hit := false
			for id in want:
				var b := find(list, "choice:" + id)
				if not b.is_empty():
					tap(b)
					hit = true
					break
			if not hit:
				for b in list:
					if b.key.begins_with("choice:"):
						tap(b)
						break
	return false

## Words that don't fit the box they are drawn in: a button title, or a line in the strip.
func _fit_check() -> void:
	# A fox's job menu reads as one list: every option title the same size (Reynard, Dec 13).
	if ep.hud.mode == "actions":
		var sizes := {}
		for c in ep.hud.box.get_children():
			if c is Label and not c.is_queued_for_deletion() and c.has_meta("button_title") and str(c.get_meta("button_title")).begins_with("act:"):
				sizes[c.get_theme_font_size("font_size")] = c.text
		check(sizes.size() <= 1, "option titles in one fox menu come in %d sizes: %s" % [sizes.size(), str(sizes)])
	for c in ep.hud.box.get_children():
		if c is Label and not c.is_queued_for_deletion():
			var bad := ""
			if c.has_meta("fits") and not c.get_meta("fits"):
				bad = "button title too long: "
			elif c.autowrap_mode != TextServer.AUTOWRAP_OFF and not c.clip_text and c.has_meta("box") and c.get_line_count() * c.get_line_height() > float(c.get_meta("box")) + c.get_line_height() * 0.25:
				bad = "text taller than its box: "
			if bad != "" and not misfits.has(c.text):
				misfits[c.text] = true
				check(false, bad + c.text.left(60))

func _go(to: int) -> void:
	phase = to
	phase_at = frames

## Leaves by the menu at the two moments that used to hang or lose track: a timed pause, a live turn.
func _menu_run() -> bool:
	var hud: Control = ep.hud
	var list: Array = hud.buttons()
	if frames - phase_at > 900:
		check(false, "stuck at step %d of the menu run (chapter %s)" % [phase, ep.chapter])
		finish()
		return false
	var title: String = hud.card.get("title", "")
	match phase:
		0, 4:
			if title == "TOTAL FOXUP" or title == "START OVER?":
				tap(find(list, "card:new"))
				if title == "TOTAL FOXUP" and phase == 4:
					print("back at the title after leaving mid-pause")
			elif ep.chapter == "opening" and hud.cinema and title == "":
				_go(1 if phase == 0 else 5)
		1:      # tap through the first seven lines; the eighth thing is a timed pause
			if hud.waiting:
				# Read the line before tapping: the tap runs the scene on at once, and the drawers
				# bursting clears Vig's line (round 1: it is not left up over the next shot).
				var was: String = hud.words
				for b in list:
					if b.label == "continue":
						tap(b)
						advances += 1
				if was.begins_with("I checked that it"):
					_go(2)
		2:
			if not hud.waiting and not find(list, "menu").is_empty():
				tap(find(list, "menu"))
				_go(3)
		3, 7:
			if not find(list, "tab:Settings").is_empty() and hud.tab != 3:
				tap(find(list, "tab:Settings"))
			elif phase == 3 and not find(list, "title").is_empty():
				tap(find(list, "title"))
				cool = 12
				_go(4)
			elif phase == 7 and not find(list, "restart").is_empty():
				tap(find(list, "restart"))
				if find(list, "restart").label == "Tap again to restart":
					cool = 12
					_go(8)
		5:
			if title == "INCIDENT 1":
				tap(find(list, "card:go"))
			elif title == "ALL CHECKS PASSED":
				tap(find(list, "card:look"))
			elif hud.mode == "choices":
				burger.append(hud.options[0][0])
				tap(find(list, "choice:" + burger[-1]))
			elif not find(list, "skip").is_empty():
				tap(find(list, "skip"))
			elif hud.mode == "foxes":
				_go(6)
		6:      # take one turn, so a restart has something to undo
			if hud.mode == "foxes" and ep.rules.turns == 0 and not ep.rules.scanned:
				tap(find(list, "fox2"))
			elif hud.mode == "actions":
				tap(find(list, "act:scan:-1"))
			elif hud.waiting and ep.rules.scanned:      # Skip, while a fox is saying why the next step matters
				tap(find(list, "skip"))
			elif hud.mode == "foxes" and ep.rules.scanned:
				check("why_skip" in ep.stats.seen and ep.why_key() == "" and not ep.skipping and not hud.beat, "Skip did not turn the reasons off for the incident")
				tap(find(list, "menu"))
				_go(7)
		8:
			if title == "INCIDENT 1":
				check(not ep.rules.scanned and ep.rules.turns == 0, "Restart incident kept the old turn")
				finish()
	return false

func _stepped(r: Rules, step: Array) -> void:
	var after := Rules.new()
	after.from_dict(r.to_dict())
	after.act(step[0], step[1], step[2])
	plan.pop_front()
	plan_for = key_of(after)

func _card(title: String, list: Array) -> bool:
	var want := ""
	match title:
		"TOTAL FOXUP":
			if mode in ["resume", "odd"] and phase == 1:
				want = "card:continue"
				check(not find(list, want).is_empty(), "no Continue on the title after leaving mid-game")
			else:
				want = "card:new"
		"OUT OF TURNS":
			check(lose_enc != "", "told the incident was hopeless on the best line of play")
			if mode == "lose_scope":      # this run takes the offer; the others play it out to the deadline
				phase = 1
				want = "card:retry"
			else:
				want = "card:on"
		"DEADLINE":
			check(lose_enc != "", "lost on the best line of play")
			check("OUT OF TURNS" in seen_cards, "the deadline arrived without the game saying it was out of reach")
			if lose_enc == "":
				finish()
				return false
			phase = 1
			want = "card:retry"
		"ALL CHECKS PASSED" when mode == "odd":
			check(phase == 1, "Duff's burger was never left and picked up")
			check(burger == ["look", "mark", "plain", "lines"], "left after the mark, then the raw one first: tapped %s" % str(burger))
			check(heard.has("Torque: Not that one. No lines, no lunch. Try the other one."), "nobody stopped the raw one")
			check(ep.stats.mistakes == 0 and ep.carry == 1, "the raw one cost something (%d wrong calls, chaos %d)" % [ep.stats.mistakes, ep.carry])
			check(swapped, "no swap on the odd route")
			finish()
			return false
		"ALL CHECKS PASSED":
			# Most runs ask Torque. Two take the bait, and must pay one point of chaos for it.
			want = "card:ship" if mode in ["lose_green", "resume"] else "card:look"
			shipped = want == "card:ship"
			mess_before = ep.carry
		"INCIDENT 1", "INCIDENT 2", "INCIDENT 3", "FINAL INCIDENT":
			if title == "INCIDENT 1" and mess_before >= 0:
				var exchange := "\n".join(heard.keys())
				for reply in ["I swear that was green when I stamped it.", "The printer looked fine, too."]:
					check((reply in exchange) == shipped, "Ship-only dialogue on the wrong path: " + reply)
				check(ep.carry == mess_before + int(shipped), "shipping on a green board cost %d chaos, asking Torque should cost none and shipping one" % (ep.carry - mess_before))
				mess_before = -1
			if lose_enc != "" and phase == 1:
				check(ep.rules.enc == lose_enc and ep.rules.turns == 0 and ep.rules.chaos == start_chaos and ep.rules.context == 4,
					"retry didn’t restart the incident clean (%s turn %d chaos %d, began with %d)" % [ep.rules.enc, ep.rules.turns, ep.rules.chaos, start_chaos])
				finish()
				return false
			want = "card:go"
		"SHIPPED":
			clock_shown = "At the controls" in str(ep.hud.card.get("body", ""))
			want = "card:on"
		"RELEASE SLIPPED":
			check(mode == "slip", "the release slipped on the best line of play")
			check(slip_taps == 2, "the release slipped after %d wrong calls; a messy morning leaves one spare, so two" % slip_taps)
			phase = 1
			want = "card:retry"
		"EPISODE COMPLETE":
			if mode == "slip":
				_wrap_slip()
			else:
				_wrap_up()
			return false
		_:
			for b in list:
				if b.key.begins_with("card:"):
					want = b.key
	var b := find(list, want)
	if not b.is_empty():
		tap(b)
	return false

func _leave(r: Rules) -> bool:
	kept = r.to_dict()
	phase = 1
	plan_for = ""
	print("leaving %s on turn %d%s" % [r.enc, r.turns, (", Claude back in %d" % r.outage) if r.enc == "drift" else ", wave %d" % (r.wave + 1)])
	Episode.boot = "title"
	reload_current_scene()
	cool = 20
	return false

func _wrap_up() -> void:
	var said := "\n".join(heard.keys())
	for need in ["WE COME IN PEACE", "Oh. That's us.", "the logo we threw out", "He's offline. Budget ran out.", "Give me three turns.",
			"I sign last", "Might've upgraded him a little.", "help with the cleaning?", "Let's finish it together.", "Don't touch it.", "Working as intended.",
			"That was quick.", "make me want a second look", "We had meetings.", "This is the copy we needed.",
			"It says all four passed, though.", "Can you make me one burger?", "ONE IS RAW. GUESS.", "NOW GUESS.",
			"It's going in the game.", "What raw one?", "Wash, Rinse, Regret is open", "That was breakfast."]:
		check(need in said or mode != "win", "never said: " + need)
	var cards := ["TOTAL FOXUP", "ALL CHECKS PASSED", "INCIDENT 1", "INCIDENT 2", "INCIDENT 3", "FINAL INCIDENT", "SHIPPED", "EPISODE COMPLETE"]
	for need in cards:
		check(need in seen_cards, "never showed the card: " + need)
	var shown := seen_cards.filter(func(c): return c in cards)
	check(shown == cards or mode != "win", "the cards came up as %s" % str(shown))
	check(waves_seen == {0: 2, 1: 3, 2: 4}, "the backlog came as %s, not three waves of two, three and four" % str(waves_seen))
	check(ep.stats.done == ["patty", "green", "drift", "backlog", "scope"], "closed %s, not the burger and the four incidents in order" % str(ep.stats.done))
	check(outage_turns == 3, "Claude was gone for %d turns, not three" % outage_turns)
	check(cue_seen or mode != "win", "no job button ever showed what the scan found")
	check(dbl_done or mode != "win", "the double tap was never tried")
	check(ep.stage.qa_label.visible, "the QA label isn’t on the cabinet at the end")
	check(ep.stage.chaos_shown == 0, "the mess wasn’t cleaned up")
	# The coach: plain while nothing has gone wrong, in every incident after the tutorial.
	for enc in ["green", "drift", "backlog", "scope"]:
		check(nudged.has(enc) or mode != "win", "the coach never kept to a plain line in " + enc)
		for text in Episode.NUDGES[enc]:
			for word in ["Vig", "Blitzo", "Torque", "Claude", "Fable", "Tap", "can", "erif", "weep", "root cause", "reeze", "ark ", "tape", "uild", "offee"]:
				check(not word in text, "a plain coach line gives a move away (%s): %s" % [word, text])
	# The release: every incident's record is kept, the one out-of-turn tap was counted, nothing slipped.
	var wrong: Dictionary = ep.stats.get("wrong", {})
	var kept_for: Array = wrong.keys()
	kept_for.sort()            # a save file hands its keys back in its own order
	check(kept_for == ["backlog", "drift", "green", "scope"], "wrong calls were kept for %s, not the four incidents" % str(kept_for))
	check(not "RELEASE SLIPPED" in seen_cards, "the release slipped on one out-of-turn tap")
	var teases: int = 1 + int(call_teased)
	check(teased_at >= 0 and ep.stats.mistakes == teased_at + teases, "the release counted %d wrong calls, and %d were made" % [ep.stats.mistakes - teased_at, teases])
	check(call_teased or mode != "win", "a wrong answer to a fox’s question was never tried")
	check(calls_made.size() == 4, "the release asked %d questions, not one for each fox" % calls_made.size())
	for enc in Episode.POINTERS:
		for text in Episode.POINTERS[enc]:
			for word in ["Vig", "Blitzo", "Torque", "Claude", "Fable", "Tap", "can", "erif", "weep", "root cause", "reeze", "ark ", "tape", "uild", "offee"]:
				check(not word in text, "a coach pointer gives a move away (%s): %s" % [word, text])
	# The play clock: time at the controls is counted, is less than the whole, and the whole is no more than was run.
	var play: float = ep.stats.get("play", 0.0)
	var whole: float = ep.stats.get("total", 0.0)
	print("play clock: %.0f s at the controls, %.0f s in all (simulated, taps made at once: not a person’s time)" % [play, whole])
	check(play > 30.0 and play < whole and whole <= sim + 2.0, "the play clock reads %.0f s at the controls of %.0f s, in a run of %.0f s" % [play, whole, sim])
	check(clock_shown, "the SHIPPED card doesn’t show the time at the controls")
	check("wrong call" in said, "Torque never said how many wrong calls the release can take")
	check(("longer than zero seconds" in said) == shipped, "Torque’s signing line doesn’t match what was done at the green board (shipped: %s)" % shipped)
	var order := ""
	for c in Episode.ORDER:
		order += "  %s %.0fs" % [c, marks.get(c, -1.0)]
	snap("end")
	finish("\nchapters began at:" + order + "\nlines spoken: %d" % ep.hud.history.size())

## The slip run's ending: the release went back once, then shipped, and said what the morning had been.
func _wrap_slip() -> void:
	var said := "\n".join(heard.keys())
	check(seen_cards.count("RELEASE SLIPPED") == 1, "RELEASE SLIPPED came up %d times, not once" % seen_cards.count("RELEASE SLIPPED"))
	check("SHIPPED" in seen_cards, "never shipped after the retry")
	# After the retry the run taps Torque out of turn once more: with one spare call that must not slip again.
	check(finisher_teased, "the retried release was never tested with a single wrong call")
	check(calls_made.size() == 4, "the release asked %d questions, not one for each fox" % calls_made.size())
	check(ep.stats.mistakes == 6 + slip_taps + 1, "%d wrong calls on the books; the morning had 6, the release %d and the retry 1" % [ep.stats.mistakes, slip_taps])
	for need in ["one wrong call", "For real this time", "longer than zero seconds", "Let's finish it together.", "I sign last", "Working as intended."]:
		check(need in said, "never said: " + need)
	check(ep.stage.qa_label.visible, "the QA label isn’t on the cabinet at the end")
	check(ep.stage.chaos_shown == 0, "the mess wasn’t cleaned up")
	finish()
