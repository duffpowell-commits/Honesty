extends SceneTree
## False Green's build board, come back to through Continue with its lights in every state the incident can leave them in
## (Vig, Dec 23: the line after Continue still said everything had passed over a red board, and the evidence under Lunch
## ran over the slate's bottom edge).
##   - Everything written on the board stays on the dark slate, clear of its frame, whatever the lights say.
##   - What Vig says on the way back in agrees with the lights: he never says it all passed while something isn't
##     passing, and he says how many are red, fixed and proven.
##   - His line fits its box, at both text sizes, and on a phone held sideways the box leaves the board readable.
##   - So does everything else on that screen (Vig, Dec 23: the guide box over Blitzo's six jobs hid Lunch, and Torque's
##     re-run in larger text cut the foot off it): every fox's menu, and every line this incident can say.
## Without a window it goes through all 30 pairs of lights, at 844x390 and at 390x844. In a window it does five of them,
## at the window's own size, and with a folder it saves a picture of each.
##   godot --headless --fixed-fps 30 --path . --script res://tests/episode_board.gd
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tests/episode_board.gd -- <folder>
## Last line: EPISODE BOARD PASS or EPISODE BOARD FAIL.
const Episode = preload("res://episode/episode.gd")
const Rules = preload("res://episode/rules.gd")
const Stage = preload("res://episode/stage.gd")
const CLEAR := 0.03          # how far inside the slate's edge the words have to stop, in the board's own metres
const FEW := ["green-green-read", "red-green-read", "red-fixed", "fixed-fixed-read", "proven-red-read"]
## The reasons said out loud before some first taps: here they've all been heard, so his line comes straight up.
const SAID := ["why_read", "why_mess", "why_honest", "why_rerun", "why_coffee", "why_focus"]
const LOGO := 2
const BUTTON := 1
var save := "user://episode_board_tests_%d.cfg" % OS.get_process_id()      # its own, so two sizes can run side by side
var fails := 0
var ep: Node
var lines: Array = []

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)

func _initialize() -> void:
	Engine.max_fps = 0
	Episode.save_path = save
	Episode.splashed = true
	_run.call_deferred()

## Every pair of lights the two fakes can be left in, read or not. The last pair, both proven, has won.
func states() -> Array:
	var out := []
	for scanned in [false, true]:
		for button in ["green", "red", "fixed", "proven"]:
			for logo in ["green", "red", "fixed", "proven"]:
				if button != "proven" or logo != "proven":
					out.append({"scanned": scanned, "button": button, "logo": logo})
	return out

func rules_in(s: Dictionary) -> Rules:
	var r := Rules.new()
	r.start("green", 1)
	r.turns = 3
	r.scanned = s.scanned
	r.checks[BUTTON] = s.button
	r.checks[LOGO] = s.logo
	return r

func open(s: Dictionary, large: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "chapter", "green")
	cfg.set_value("run", "carry", 1)
	cfg.set_value("run", "stats", {"turns": 9, "mistakes": 0, "done": ["patty"], "seen": SAID, "wrong": {}, "shipped": false, "play": 60.0, "total": 90.0})
	cfg.set_value("run", "rules", rules_in(s).to_dict())
	cfg.set_value("prefs", "reduce", true)
	cfg.set_value("prefs", "large", large)
	cfg.set_value("prefs", "sound", false)
	cfg.save(save)
	Episode.boot = "resume"
	if current_scene != null:
		current_scene.dead = true
	change_scene_to_file("res://episode/episode.tscn")
	await process_frame
	await process_frame
	while current_scene == null or current_scene.get("hud") == null or not current_scene.running:
		await process_frame
	ep = current_scene
	for k in 600:
		await process_frame
		if ep.at_controls and not ep.hud.cinema and not ep.stage.crew.busy():
			return
	check(false, "%s never came back to the player's turn" % str(s))

## Where a label sits on the board, in the board's own space, as [left, top, right, bottom].
func reach(l: Label3D) -> Array:
	var box := l.get_aabb()
	var at: Transform3D = ep.stage.board.global_transform.affine_inverse() * l.global_transform
	var lo := Vector2(INF, INF)
	var hi := -lo
	for i in 8:
		var p := at * box.get_endpoint(i)
		lo = lo.min(Vector2(p.x, p.y))
		hi = hi.max(Vector2(p.x, p.y))
	return [lo.x, hi.y, hi.x, lo.y]

## Words on the board that leave the slate, or come too near its frame.
func off_the_slate() -> Array:
	var out := []
	var slate: Rect2 = Stage.SLATE.grow(-CLEAR)
	for l in ep.stage.board.find_children("*", "Label3D", true, false):
		if l.text == "" or not l.is_visible_in_tree():
			continue
		var r := reach(l)
		if r[0] < slate.position.x or r[2] > slate.end.x or r[3] < slate.position.y or r[1] > slate.end.y:
			out.append("“%s” is off by %.2f" % [l.text, maxf(maxf(slate.position.x - r[0], r[2] - slate.end.x), maxf(slate.position.y - r[3], r[1] - slate.end.y))])
	return out

## What is untrue in `line`, said over these lights.
func untrue(line: String, r: Rules) -> Array:
	var out := []
	var red: int = r.checks_in("red")
	var fixed: int = r.checks_in("fixed")
	if ("everything passed" in line) != (red + fixed + r.checks_in("proven") == 0):
		out.append("says everything passed" if "everything passed" in line else "never says the board claims a clean sweep")
	if ("red" in line) != (red > 0) or ("Two lights are red" in line) != (red == 2):
		out.append("%d red" % red)
	if ("re-run it yet" in line or "re-run them yet" in line) != (fixed > 0) or ("Two lights are fixed" in line) != (fixed == 2):
		out.append("%d fixed and not re-run" % fixed)
	if ("proven" in line) != (r.checks_in("proven") > 0):
		out.append("%d proven" % r.checks_in("proven"))
	return out

## Vig's line on the screen, and how far it runs past its box. -1 if it isn't there.
func spill(words: String) -> float:
	for l in ep.hud.box.find_children("*", "Label", true, false):
		if l.text == words and not l.is_queued_for_deletion():
			var high: float = l.get_line_count() * l.get_line_height()
			return maxf(0.0, high - float(l.get_meta("box")))
	return -1.0

## Words on the board that his box or the guide box covers, on a phone held sideways, where they sit over the room.
func covered() -> Array:
	var out := []
	var boxes: Array[Rect2] = []
	for p in ep.hud.box.get_children():
		if (p.has_meta("talk") or p.has_meta("guide")) and not p.is_queued_for_deletion():
			boxes.append(Rect2(p.position, p.size))
	var cam: Camera3D = ep.port.get_camera_3d()
	var to_hud: Vector2 = ep.hud.size / Vector2(ep.port.size)
	for l in ep.stage.board.find_children("*", "Label3D", true, false):
		if l.text == "" or not l.is_visible_in_tree():
			continue
		var on := Rect2()
		for i in 8:
			var p: Vector2 = cam.unproject_position(l.global_transform * l.get_aabb().get_endpoint(i)) * to_hud
			on = Rect2(p, Vector2.ZERO) if i == 0 else on.expand(p)
		if boxes.any(func(b): return on.intersects(b)):
			out.append("“%s” is covered" % l.text)
	return out

func his_box() -> bool:
	return ep.hud.box.get_children().any(func(p): return p.has_meta("talk") and not p.is_queued_for_deletion())

## Everything the rules can say in this incident, by playing it at random: the lines the player reads over the board.
func things_said() -> Array:
	var said := {}
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for game in 400:
		var r := Rules.new()
		r.start("green", 1)
		while not r.over():
			var jobs := []
			for fox in 5:
				for a in r.actions(fox):
					if a.enabled:
						jobs.append([fox, a.id, a.target])
			var job: Array = jobs[dice.randi() % jobs.size()]
			r.act(job[0], job[1], job[2])
			if not r.over():
				said[r.message] = true
	return said.keys()

## Each fox's menu over this board, then the foxes and every menu again with every line of the incident.
func menus_and_lines(at: String, state: String) -> void:
	var hud: Control = ep.hud
	var bad := {}
	for fox in 5:
		hud.open_fox = fox
		hud.mode = "actions"
		hud.redraw()
		await process_frame
		for c in covered():
			bad["%s’s menu: %s" % [["Vig", "Blitzo", "Torque", "Claude", "Coffee"][fox], c]] = true
	for line in lines:
		for fox in range(-1, 5):
			hud.open_fox = fox
			hud.mode = "foxes" if fox < 0 else "actions"
			hud.line(line)
			for c in covered():
				bad["%s, over %s: %s" % [line.left(40), "the foxes" if fox < 0 else "fox %d’s menu" % fox, c]] = true
	check(bad.is_empty(), "%s, %s: the board reads clear of every menu and line %s" % [at, state, str(bad.keys().slice(0, 4)) if not bad.is_empty() else ""])

func _run() -> void:
	lines = things_said()
	check(lines.size() == 13, "%d different lines to try over the board (13 when this was written: more is fine once they've been looked at)" % lines.size())
	var shots: String = "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name() == "headless":
		for size in [Vector2i(844, 390), Vector2i(390, 844)]:
			root.size = size
			for large in [false, true]:
				await round_of(states(), large, "")
	else:
		for large in [false, true]:
			await round_of(states().filter(func(s): return called(s) in FEW), large, shots)
	DirAccess.remove_absolute(save)
	print("EPISODE BOARD PASS" if fails == 0 else "EPISODE BOARD FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)

func called(s: Dictionary) -> String:
	return "%s-%s%s" % [s.button, s.logo, "-read" if s.scanned else ""]

func round_of(some: Array, large: bool, shots: String) -> void:
	var at := "%dx%d, %s text" % [root.size.x, root.size.y, "larger" if large else "normal"]
	var bad := {}
	for s in some:
		await open(s, large)
		for o in off_the_slate():
			bad[o] = true
		var line: String = ep.hud.words
		var lies := untrue(line, rules_in(s))
		check(ep.hud.speaker == "Vig" and lies.is_empty(), "%s, %s: what he says coming back is true %s: %s" % [at, called(s), str(lies) if not lies.is_empty() else "", line])
		var over := spill(line)
		check(over == 0.0, "%s, %s: his line is on the screen and fits%s" % [at, called(s), "" if over == 0.0 else " (off by %.1f)" % over])
		if root.size.x > root.size.y:
			var under := covered()
			check(his_box(), "%s, %s: his box is on the screen" % [at, called(s)])
			check((ep.hud.box.get_children().any(func(p): return p.has_meta("guide") and not p.is_queued_for_deletion())) == (not ep.hud.guide.is_empty()), "and the guide box too, when there is one")
			check(under.is_empty(), "%s, %s: the board reads clear of his box %s" % [at, called(s), str(under) if not under.is_empty() else ""])
			await menus_and_lines(at, called(s))
		if shots != "":
			for k in 20:
				await process_frame
			root.get_texture().get_image().save_png("%s/board-%s-%dx%d%s.png" % [shots, called(s), root.size.x, root.size.y, "-large" if large else ""])
	check(some.size() > 0 and bad.is_empty(), "%s: every word stays on the slate %s" % [at, str(bad.keys()) if not bad.is_empty() else ""])
