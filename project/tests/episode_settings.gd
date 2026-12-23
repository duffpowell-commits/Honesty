extends SceneTree
## The opening's settings switches, tapped where they are on screen, and what Reduce motion holds still.
##   - A switch changes its own line in the save and nothing else. A save that can't be read, or can't be written,
##     is left byte for byte as it was, and the menu says the choice wasn't saved. A full disk counts as one that
##     can't be written: the system stops every file of this process at 600 bytes (prlimit, so this needs Linux; the
##     part runs as a process of its own, told to live through it). A turn that didn't reach the
##     file stays owed: the menu says so until a later write carries it in.
##   - A new game over a save that can't be read keeps the old file beside the new one.
##   - With Reduce motion on, in every incident at the player's turn, nothing in the room moves: every bone of the
##     foxes and enemies, every prop, every light. With it off things do move, so the measuring works.
##   - Switched on in the middle of an incident, it stops each enemy already in the room, and switched off, each moves.
##   godot --headless --fixed-fps 30 --path . --script res://tests/episode_settings.gd [-- save|still|switch|disk]
## Last line: EPISODE SETTINGS PASS or EPISODE SETTINGS FAIL.
const Episode = preload("res://episode/episode.gd")
const Rules = preload("res://episode/rules.gd")
const SaveFile = preload("res://save_file.gd")
const SAVE := "user://episode_settings_tests.cfg"
const OLD := "user://episode_settings_tests_old.cfg"      # stands in for the earlier build's settings, never the real ones
const INCIDENTS := ["patty", "green", "drift", "backlog", "scope"]
var fails := 0
var ep: Node

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)

func _initialize() -> void:
	Engine.max_fps = 0
	Episode.save_path = SAVE
	Episode.old_prefs_path = OLD
	Episode.splashed = true
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(844, 390)
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "save" in only:
		await saves()
		var out := []
		var line := "trap '' XFSZ; exec '%s' --headless --fixed-fps 30 --path '%s' --script res://tests/episode_settings.gd -- disk" % [OS.get_executable_path(), ProjectSettings.globalize_path("res://")]
		var code := OS.execute("bash", ["-c", line], out, true)
		for l in str(out[0]).split("\n"):
			if l.begins_with("PASS") or l.begins_with("FAIL") or "SCRIPT ERROR" in l:
				print(l)
		check(code == 0 and "EPISODE SETTINGS PASS" in out[0] and not "SCRIPT ERROR" in out[0], "all of that on a full disk")
	if "disk" in only:
		await owed()
	if only.is_empty() or "still" in only:
		await stillness()
	if only.is_empty() or "switch" in only:
		await switching()
	clean()
	print("EPISODE SETTINGS PASS" if fails == 0 else "EPISODE SETTINGS FAIL")
	quit(0 if fails == 0 else 1)

# ---------------------------------------------------------------- files

func clean() -> void:
	for end in ["", ".new", ".unreadable", ".cut"]:
		DirAccess.remove_absolute(SAVE + end)
	DirAccess.remove_absolute(OLD)

func raw(end := "") -> PackedByteArray:
	return FileAccess.get_file_as_bytes(SAVE + end)

func put(bytes: PackedByteArray) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()

## A run in the middle of `chapter`, one turn in, as the game itself writes it.
func saved_run(chapter: String, reduce: bool, everyone := false) -> void:
	var r := Rules.new()
	r.start(chapter)
	r.turns = 1
	if everyone:             # one of each kind of thing the backlog sends
		r.mobs = []
		for kind in ["tick", "leech", "brute"]:
			r._add_mob(kind)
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

	# The earlier build's "reduce motion" counts until there is a save. A save started by another switch keeps it.
	clean()
	var old := ConfigFile.new()
	old.set_value("accessibility", "reduce_motion", true)
	old.save(OLD)
	await open("title")
	await to_settings()
	await tap("set:sound")
	await open("title")
	check(ep.prefs.reduce, "Reduce motion from the earlier build outlives another switch")
	DirAccess.remove_absolute(OLD)

	# No file at all: a switch starts one, with no run in it.
	clean()
	await open("title")
	await to_settings()
	probe = ConfigFile.new()
	check(await tap("set:reduce") and probe.load(SAVE) == OK and probe.get_value("prefs", "reduce", false) == true, "with no save, a switch makes one")
	check(not probe.has_section("run"), "with no run in it")

func full_disk(bytes := 600) -> void:
	OS.execute("prlimit", ["--pid", str(OS.get_process_id()), "--fsize=%d:unlimited" % bytes])

func room_again() -> void:
	OS.execute("prlimit", ["--pid", str(OS.get_process_id()), "--fsize=unlimited:unlimited"])

func owed() -> void:
	clean()
	saved_run("drift", false)
	var whole := raw()
	await open("resume")
	await to_turn()
	await to_settings()
	full_disk()
	var cfg := ConfigFile.new()
	cfg.parse(whole.get_string_from_utf8())
	var said := cfg.save(SAVE + ".cut")
	check(said == OK and raw(".cut").size() == 600 and whole.size() > 600, "a full disk cuts a file short and calls it saved (or this test tests nothing)")
	check(await tap("set:sound") and raw() == whole, "on a full disk a switch leaves the save whole")
	check("Not saved" in words(), "and says so")
	ep.rules.turns = 3
	ep.stats.turns = 11
	ep._save()
	check(raw() == whole, "on a full disk a turn leaves the save whole")
	await tap("tab:Progress")
	check("NOT SAVED" in words(), "and Progress says so")
	await tap("tab:Settings")
	await tap("set:large")
	await tap("tab:Progress")
	check(raw() == whole and "NOT SAVED" in words(), "another switch on the full disk changes neither")
	room_again()
	await tap("tab:Settings")
	await tap("set:sound")
	cfg = ConfigFile.new()
	check(cfg.load(SAVE) == OK and cfg.get_value("run", "rules").turns == 3 and cfg.get_value("run", "stats").turns == 11, "with room again, the next switch carries the turn that was owed")
	check(cfg.get_value("prefs", "sound") == ep.prefs.sound and cfg.get_value("prefs", "large") == ep.prefs.large, "and every switch made meanwhile")
	check(not "Not saved" in words(), "Settings has nothing to say")
	await tap("tab:Progress")
	check("Saved automatically" in words(), "and Progress promises again")
	full_disk()
	ep.rules.turns = 4
	ep._save()
	room_again()
	await tap("tab:Settings")
	await tap("title")
	for k in 5:
		await process_frame
	cfg = ConfigFile.new()
	check(cfg.load(SAVE) == OK and cfg.get_value("run", "rules").turns == 4, "a turn still owed on the way to the title is tried once more")

	await leaving()

	# Cut short by any amount, it isn't the save.
	var want := raw()
	put(want.slice(0, want.size() - 1))
	check(not SaveFile.whole(SAVE, want), "a file one byte short isn't taken for the save")
	put(want.slice(0, want.size() / 2))
	check(not SaveFile.whole(SAVE, want), "nor half of one")
	put(want)
	check(SaveFile.whole(SAVE, want), "and the whole one is")

func label(key: String) -> String:
	for b in ep.hud.buttons():
		if b.key == key:
			return b.label
	return ""

func turns_in_save() -> int:
	var cfg := ConfigFile.new()
	return cfg.get_value("run", "rules").get("turns", -1) if cfg.load(SAVE) == OK else -2

## Every way out while the save still can't be written: nobody leaves without being told. (100 bytes: a restart's save is small.)
func leaving() -> void:
	clean()
	saved_run("drift", false)
	await open("resume")
	await to_turn()
	var here := ep
	var whole := raw()
	full_disk(100)
	ep.rules.turns = 5
	ep._save()
	await to_settings()
	await tap("title")
	for k in 5:
		await process_frame
	check(is_instance_valid(here) and current_scene == here and not here.dead, "Title screen stays put when the last turn can't be saved")
	check("Not saved" in label("title") and raw() == whole, "and its button asks for a second tap")
	await tap("close")
	await to_settings()
	check(label("title") == "Title screen", "closing the menu takes the question back")
	await tap("restart")
	await tap("restart")
	check(is_instance_valid(here) and current_scene == here and "Not saved" in label("restart"), "Restart incident asks the same way")
	room_again()
	await tap("set:large")
	check(turns_in_save() == 5, "and the turn is still what's owed, not the restart")

	full_disk(100)
	ep.rules.turns = 6
	ep._save()
	whole = raw()
	await tap("title")
	await tap("title")
	for k in 5:
		await process_frame
	check(not is_instance_valid(here) and raw() == whole, "a second tap leaves, and the old save is whole")

	# A confirmed restart, still with nowhere to write: the incident starts afresh from memory, and is still owed.
	room_again()
	clean()
	saved_run("drift", false)
	await open("resume")
	await to_turn()
	here = ep
	whole = raw()
	full_disk(100)
	ep.rules.turns = 7
	ep.rules.scanned = true
	ep._save()
	await to_settings()
	for k in 3:
		await tap("restart")
	for k in 5:
		await process_frame
	ep = current_scene
	check(not is_instance_valid(here) and ep.hud.card.get("title", "") == Episode.TITLES.drift[0] and ep.saved_rules.is_empty(), "a confirmed restart that can't be written starts the incident afresh, not from the old save")
	check(await tap("card:go") and await to_turn() and ep.rules.turns == 0 and not ep.rules.scanned, "at turn one, with nothing looked at")
	check(raw() == whole and ep.owed != null and ep.hud.run_owed, "the old save is whole, and the restart is still owed")
	room_again()
	ep._save()
	check(turns_in_save() == 0, "with room it is written")

	# The deadline card's own way out, going on without saving.
	saved_run("drift", false)
	await open("resume")
	await to_turn()
	here = ep
	full_disk(100)
	ep.lost()
	await tap("card:retry")
	await tap("card:go")
	for k in 5:
		await process_frame
	ep = current_scene
	check(not is_instance_valid(here) and ep.hud.card.get("title", "") == Episode.TITLES.drift[0], "Go on anyway restarts the incident too")

	# And the same card with room again.
	room_again()
	clean()
	saved_run("drift", false)
	await open("resume")
	await to_turn()
	here = ep
	full_disk(100)
	ep.lost()
	await tap("card:retry")
	check(await tap("card:again") and current_scene == here and ep.hud.card.get("title", "") == "NOT SAVED", "Retry incident stops at NOT SAVED, and trying again on a full disk stays there")
	room_again()
	await tap("card:again")
	for k in 5:
		await process_frame
	check(not is_instance_valid(here) and turns_in_save() == -1, "with room it saves and goes on")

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

func for_secs(s: float) -> void:
	var from: float = ep.clock
	while ep.clock < from + s:
		await process_frame

## Each enemy already in the room when the switch is pressed: moving, still, moving, still.
func switching() -> void:
	for chapter in ["green", "drift", "backlog", "scope"]:
		clean()
		saved_run(chapter, false, chapter == "backlog")
		await open("resume")
		await to_turn()
		await to_settings()
		await for_secs(3.0)      # what was growing or talking has finished
		var who := {}
		match chapter:
			"green": who["False Green"] = ep.stage.false_green
			"drift": who["the Hydra"] = ep.stage.hydra_body
			"scope": who["the Scope Creep"] = ep.stage.creep_model
			"backlog":
				for e in ep.stage.mob_nodes.values():
					who["the " + e.kind] = e.node
				check(who.size() == 3, "a Tick, a Leech and a Brute are out")
		for part in ["to begin with", "switched on", "switched off", "on again"]:
			if part != "to begin with":
				await tap("set:reduce")
				await for_secs(2.0)
			var m := await moved()
			for n in who:
				var at: String = str(ep.stage.get_path_to(who[n]))
				var some: bool = m.any(func(x): return str(x).begins_with(at))
				check(some != ep.prefs.reduce, "%s, %s: %s" % [n, part, "still" if ep.prefs.reduce else "moving"])
