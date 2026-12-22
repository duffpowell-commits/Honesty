extends SceneTree
## The opening's settings switches, tapped where they are on screen, and what Reduce motion holds still.
##   - A switch changes its own line in the save and nothing else. A save that can't be read, or can't be written,
##     is left byte for byte as it was, and the menu says the choice wasn't saved.
##   - A new game over a save that can't be read keeps the old file beside the new one.
##   - With Reduce motion on, in every incident at the player's turn, nothing in the room moves: every bone of the
##     foxes and enemies, every prop, every light. With it off things do move, so the measuring works.
##   godot --headless --fixed-fps 30 --path . --script res://tests/episode_settings.gd [-- save|still]
## Last line: EPISODE SETTINGS PASS or EPISODE SETTINGS FAIL.
const Episode = preload("res://episode/episode.gd")
const Rules = preload("res://episode/rules.gd")
const SAVE := "user://episode_settings_tests.cfg"
const INCIDENTS := ["patty", "green", "drift", "backlog", "scope"]
var fails := 0
var ep: Node

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)

func _initialize() -> void:
	Engine.max_fps = 0
	Episode.save_path = SAVE
	Episode.splashed = true
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(844, 390)
	var only := OS.get_cmdline_user_args()
	if not "still" in only:
		await saves()
	if not "save" in only:
		await stillness()
	clean()
	print("EPISODE SETTINGS PASS" if fails == 0 else "EPISODE SETTINGS FAIL")
	quit(0 if fails == 0 else 1)

# ---------------------------------------------------------------- files

func clean() -> void:
	for end in ["", ".new", ".unreadable"]:
		DirAccess.remove_absolute(SAVE + end)

func raw(end := "") -> PackedByteArray:
	return FileAccess.get_file_as_bytes(SAVE + end)

func put(bytes: PackedByteArray) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()

## A run in the middle of `chapter`, one turn in, as the game itself writes it.
func saved_run(chapter: String, reduce: bool) -> void:
	var r := Rules.new()
	r.start(chapter)
	r.turns = 1
	var cfg := ConfigFile.new()
	cfg.set_value("run", "chapter", chapter)
	cfg.set_value("run", "carry", 2)
	cfg.set_value("run", "stats", {"turns": 9, "mistakes": 1, "done": INCIDENTS.slice(0, INCIDENTS.find(chapter)), "seen": INCIDENTS.duplicate(),
		"wrong": {}, "shipped": false, "play": 60.0, "total": 90.0, "lunch": 0})
	cfg.set_value("run", "rules", r.to_dict())
	for key in ["reduce", "large", "sound"]:
		cfg.set_value("prefs", key, key == "reduce" and reduce)
	cfg.save(SAVE)

func run_in_save() -> String:
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	return var_to_str([cfg.get_value("run", "chapter"), cfg.get_value("run", "carry"), cfg.get_value("run", "stats"), cfg.get_value("run", "rules")])

# ---------------------------------------------------------------- the screen

func open(how: String) -> void:
	Episode.boot = how
	if current_scene != null:
		current_scene.dead = true
	change_scene_to_file("res://episode/episode.tscn")
	await process_frame
	await process_frame
	while current_scene == null or current_scene.get("hud") == null:
		await process_frame
	ep = current_scene
	for k in 10:
		await process_frame

## Taps the button with this key where it is. False if it isn't there or doesn't answer.
func tap(key: String) -> bool:
	for k in 90:
		for b in ep.hud.buttons():
			if b.key != key or b.disabled:
				continue
			for down in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = down
				ev.position = b.rect.get_center()
				ev.global_position = ev.position
				root.push_input(ev, true)
			for f in 3:
				await process_frame
			return true
		await process_frame
	print("no button ", key)
	return false

func words() -> String:
	var out := PackedStringArray()
	for l in ep.hud.box.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion():
			out.append(l.text)
	return "\n".join(out)

func to_settings() -> bool:
	return await tap("menu") and await tap("tab:Settings")

func to_turn(secs := 60.0) -> bool:
	var end: float = ep.clock + secs
	while ep.clock < end:
		await process_frame
		if ep.at_controls and not ep.hud.cinema and not ep.stage.crew.busy():
			return true
		if ep.hud.waiting:
			ep.hud.advanced.emit()
	return false

# ---------------------------------------------------------------- the checks

func saves() -> void:
	clean()
	saved_run("drift", false)
	var run := run_in_save()
	await open("resume")
	check(await to_turn(), "a run comes back in the middle of an incident")
	check(await to_settings(), "Menu, Settings opens")
	for key in ["reduce", "large", "sound"]:
		var was: bool = ep.prefs[key]
		check(await tap("set:" + key) and ep.prefs[key] == not was, "%s switches" % key)
		var cfg := ConfigFile.new()
		cfg.load(SAVE)
		check(cfg.get_value("prefs", key, was) == not was and run_in_save() == run, "%s is in the save, and the run is as it was" % key)
	check("Build " in words() and not "Not saved" in words(), "nothing says it wasn't saved")

	# The same file, cut short: it is there, and it can't be read.
	var whole := raw()
	var cut := whole.slice(0, whole.size() * 2 / 3)
	put(cut)
	var probe := ConfigFile.new()
	check(probe.load(SAVE) != OK, "a save cut short can't be read (or this test tests nothing)")
	await open("title")
	check(await to_settings(), "the settings open on the title")
	for key in ["reduce", "large", "sound"]:
		var was: bool = ep.prefs[key]
		check(await tap("set:" + key) and ep.prefs[key] == not was, "%s switches with no save to read" % key)
		check(raw() == cut, "a save that can't be read is left alone by %s" % key)
	check("Not saved" in words(), "the menu says the choice wasn't saved")

	# A new game over it: the file is kept beside the new save.
	await open("title")
	await tap("card:new")
	for k in 90:
		await process_frame
		if ep.running:
			break
	check(raw(".unreadable") == cut, "a new game keeps the unreadable save beside its own")
	probe = ConfigFile.new()
	check(probe.load(SAVE) == OK and probe.get_value("run", "chapter", "") == "opening", "and saves itself")

	# A place that can't be written: the old save stays whole.
	clean()
	put(whole)
	DirAccess.make_dir_absolute(SAVE + ".new")
	await open("resume")
	await to_turn()
	await to_settings()
	check(await tap("set:sound") and raw() == whole, "a switch that can't be written leaves the save whole")
	check("Not saved" in words(), "and says so")
	ep._save()
	check(raw() == whole, "a turn that can't be written leaves the save whole")
	await tap("tab:Progress")
	check("NOT SAVED" in words() and not "Saved automatically" in words(), "and the menu doesn't promise otherwise")

	# No file at all: a switch starts one, with no run in it.
	clean()
	await open("title")
	await to_settings()
	probe = ConfigFile.new()
	check(await tap("set:reduce") and probe.load(SAVE) == OK and probe.get_value("prefs", "reduce", false) == true, "with no save, a switch makes one")
	check(not probe.has_section("run"), "with no run in it")

## Every place, bone, colour and light in the room.
func pose() -> Dictionary:
	var out := {}
	for n in ep.stage.find_children("*", "Node3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var at: String = str(ep.stage.get_path_to(n))
		out[at] = n.global_transform
		if n is Label3D:
			out[at + " colour"] = n.modulate
		if n is Light3D:
			out[at + " light"] = n.light_energy
		if n is Skeleton3D:
			for b in n.get_bone_count():
				out["%s %s" % [at, n.get_bone_name(b)]] = n.get_bone_global_pose(b)
		if n is MeshInstance3D:
			for s in n.get_blend_shape_count():
				out["%s shape %d" % [at, s]] = n.get_blend_shape_value(s)
	return out

func same(a, b) -> bool:
	if a is Transform3D:
		return a.is_equal_approx(b)
	if a is Color:
		return a.is_equal_approx(b)
	return is_equal_approx(a, b)

## What moved over a second and a half of waiting for the player.
func moved() -> Array:
	var first := pose()
	var out := {}
	for k in 9:
		for f in 5:
			await process_frame
		var now := pose()
		for at in now:
			if first.has(at) and not same(first[at], now[at]):
				out[at] = true
	return out.keys()

## What was on its way when the turn began has landed: the Creep has grown to its size, and whoever was talking has
## stopped. By the clock, because a fast machine gets through any number of frames before either has.
func landed() -> void:
	var from: float = ep.clock
	while ep.clock < from + 3.0:
		await process_frame

func stillness() -> void:
	for chapter in INCIDENTS:
		clean()
		saved_run(chapter, true)
		await open("resume")
		check(await to_turn(), "%s: the player's turn, Reduce motion on" % chapter)
		await landed()
		var m := await moved()
		check(m.is_empty(), "%s: nothing moves (%d things did%s)" % [chapter, m.size(), "" if m.is_empty() else ", such as " + ", ".join(m.slice(0, 200).map(func(x): return str(x).get_slice("/", 0) + ">" + str(x).get_file()).slice(0, 12))])
		await to_settings()
		await tap("set:reduce")
		m = await moved()
		check(m.size() > 40, "%s: switched off, the room moves again (%d things)" % [chapter, m.size()])
		await tap("set:reduce")
		await landed()
		m = await moved()
		check(m.is_empty(), "%s: switched on again, it stops (%d things moved)" % [chapter, m.size()])
