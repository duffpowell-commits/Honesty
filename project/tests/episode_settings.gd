extends SceneTree
## The opening's settings switches, tapped where they are on screen, and what Reduce motion holds still.
##   - A switch changes its own line in the save and nothing else. A save that can't be read, or can't be written,
##     is left byte for byte as it was, and the menu says the choice wasn't saved. A full disk counts as one that
##     can't be written: the system stops every file of this process at 200 bytes (prlimit, so this needs Linux; the
##     part runs as a process of its own, told to live through it). A turn that didn't reach the
##     file stays owed: the menu says so until a later write carries it in.
##   - A new game over a save that can't be read keeps the old file beside the new one.
##   - With Reduce motion on, in every incident as its card comes up, nothing in the room moves: every bone of the
##     foxes and enemies, every prop, every light. With it off things do move, so the measuring works.
##   - A lost fight with nowhere to save says so before the player is asked what to do.
##   - Switched on with an incident's enemies out, it stops each enemy already in the room, and switched off, each moves.
##   - In the middle of a wave, sideways and upright, MENU is a button of its own, clear of the others. The switches under
##     it work, on the fight too, and neither the fight nor the save's run has moved when it closes, the phone turned
##     round in between or not. The title and Continue go back to that wave with what the crew had when it began, and
##     Restart incident to the incident's card (Codex, Dec 30: a fight had no way to any of that). Those two are tapped
##     as a phone delivers a tap, before the frame and not in the middle of it, during a One More too, and nothing may go
##     wrong behind them: an error line here is a frozen game in a web or phone build (Vig, Dec 30).
##   godot --headless --fixed-fps 30 --path . --script res://tests/episode_settings.gd [-- save|still|switch|fight|disk]
## Last line: EPISODE SETTINGS PASS or EPISODE SETTINGS FAIL.
const Episode = preload("res://episode/episode.gd")
const SaveFile = preload("res://save_file.gd")
const Fights = preload("res://episode/fights.gd")
const D = preload("res://campaign/data.gd")
const UI = preload("res://campaign/ui.gd")
const SAVE := "user://episode_settings_tests.cfg"
const OLD := "user://episode_settings_tests_old.cfg"      # stands in for the earlier build's settings, never the real ones
const INCIDENTS := ["patty", "green", "drift", "backlog", "scope"]
var fails := 0
var ep: Node
var ear := Ear.new()

class Ear extends Logger:
	var heard: PackedStringArray = []
	func _log_error(function: String, file: String, line: int, code: String, why: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			heard.append("%s (%s:%d %s)" % [why if why != "" else code, file, line, function])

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
	if only.is_empty() or "fight" in only:
		for shape in [Vector2i(844, 390), Vector2i(390, 844)]:
			await in_a_fight(shape)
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

## A run at the start of `chapter`, as the game itself writes it.
func saved_run(chapter: String, reduce: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "chapter", chapter)
	cfg.set_value("run", "carry", 2)
	cfg.set_value("run", "stats", {"turns": 9, "mistakes": 1, "done": INCIDENTS.slice(0, INCIDENTS.find(chapter)), "seen": INCIDENTS.duplicate(),
		"safe": false, "ship_its": 0, "shipped": false, "play": 60.0, "total": 90.0, "lunch": 0})
	cfg.set_value("run", "rules", {})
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

## Where the player next has something to decide in the room: an incident's card, or a tap in Duff's burger.
func to_turn(secs := 60.0) -> bool:
	var end: float = ep.clock + secs
	while ep.clock < end:
		await process_frame
		if not ep.stage.crew.busy() and (ep.at_controls and not ep.hud.cinema or not ep.hud.card.is_empty()):
			return true
		if ep.hud.waiting:
			ep.hud.advanced.emit()
	return false

## Into the fight and out of it on the losing side. The next card is up when this returns.
func lose(secs := 200.0) -> bool:
	await tap("card:go")
	var end: float = ep.clock + secs
	while ep.clock < end:
		await process_frame
		if ep.hud.waiting:
			ep.hud.advanced.emit()
		if ep.bout == null:
			continue
		if not ep.bout.layer.visible:
			if not ep.hud.card.is_empty():
				return true
			continue
		if ep.bout.card != "":
			ep.bout.met.emit()
		var b = ep.bout.view.core
		if b.phase == "input" and ep.bout.view.menu.get_child_count() > 0:
			for i in b.front:
				if not b.units[i].ko:
					b.units[i].hp = 1
			ep.bout.view.chosen.emit({"kind": "attack", "target": b.alive(1)[0]})
	return false

# ---------------------------------------------------------------- the checks

func saves() -> void:
	clean()
	saved_run("drift", false)
	var run := run_in_save()
	await open("resume")
	check(await to_turn(), "a run comes back at its incident")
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

func full_disk(bytes := 200) -> void:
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
	check(said == OK and raw(".cut").size() == 200 and whole.size() > 200, "a full disk cuts a file short and calls it saved (or this test tests nothing)")
	check(await tap("set:sound") and raw() == whole, "on a full disk a switch leaves the save whole")
	check("Not saved" in words(), "and says so")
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
	check(cfg.load(SAVE) == OK and cfg.get_value("run", "stats").turns == 11, "with room again, the next switch carries the turn that was owed")
	check(cfg.get_value("prefs", "sound") == ep.prefs.sound and cfg.get_value("prefs", "large") == ep.prefs.large, "and every switch made meanwhile")
	check(not "Not saved" in words(), "Settings has nothing to say")
	await tap("tab:Progress")
	check("Saved automatically" in words(), "and Progress promises again")
	full_disk()
	ep.stats.turns = 14
	ep._save()
	room_again()
	await tap("tab:Settings")
	await tap("title")
	for k in 5:
		await process_frame
	cfg = ConfigFile.new()
	check(cfg.load(SAVE) == OK and cfg.get_value("run", "stats").turns == 14, "a turn still owed on the way to the title is tried once more")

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
	return cfg.get_value("run", "stats").get("turns", -1) if cfg.load(SAVE) == OK else -2

## Every way out while the save still can't be written: nobody leaves without being told. (100 bytes: a restart's save is small.)
func leaving() -> void:
	clean()
	saved_run("drift", false)
	await open("resume")
	await to_turn()
	var here := ep
	var whole := raw()
	full_disk(100)
	ep.stats.turns = 15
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
	check(turns_in_save() == 15, "and the turn is still what's owed, not the restart")

	full_disk(100)
	ep.stats.turns = 16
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
	ep.stats.turns = 17
	ep._save()
	await to_settings()
	for k in 3:
		await tap("restart")
	for k in 5:
		await process_frame
	ep = current_scene
	check(not is_instance_valid(here) and ep.hud.card.get("title", "") == Episode.TITLES.drift[0] and ep.stats.turns == 17, "a confirmed restart that can't be written goes on from memory, not from the old save")
	check(raw() == whole and ep.owed != null and ep.hud.run_owed, "the old save is whole, and the restart is still owed")
	room_again()
	ep._save()
	check(turns_in_save() == 17, "with room it is written")

	# A fight lost with nowhere to write it: that is said first, and going on without saving gets to the choice.
	saved_run("green", false)
	await open("resume")
	await to_turn()
	full_disk(100)
	check(await lose() and ep.hud.card.get("title", "") == "NOT SAVED", "a lost fight that can't be saved says so (%s)" % ep.hud.card.get("title", ""))
	check(await tap("card:again") and ep.hud.card.get("title", "") == "NOT SAVED", "trying again on a full disk stays there")
	await tap("card:go")
	check(ep.hud.card.get("title", "") == "THE CREW IS DOWN" and ep.stats.mistakes == 2, "Go on anyway gets to the choice, and the loss counts")
	room_again()
	check(await tap("card:safe") and ep.stats.safe, "Safe Mode is taken")
	for k in 5:
		await process_frame
	var kept := ConfigFile.new()
	check(kept.load(SAVE) == OK and kept.get_value("run", "stats").safe and kept.get_value("run", "stats").mistakes == 2, "and with room again both are saved")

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
		saved_run(chapter, false)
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
				check(who.size() == 1 and ep.stage.mob_nodes.size() == 3, "the Ticks are out")
		for part in ["to begin with", "switched on", "switched off", "on again"]:
			if part != "to begin with":
				await tap("set:reduce")
				await for_secs(2.0)
			var m := await moved()
			for n in who:
				var at: String = str(ep.stage.get_path_to(who[n]))
				var some: bool = m.any(func(x): return str(x).begins_with(at))
				check(some != ep.prefs.reduce, "%s, %s: %s" % [n, part, "still" if ep.prefs.reduce else "moving"])

# ---------------------------------------------------------------- from a fight

func press(at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
	for f in 3:
		await process_frame

## The same button tapped the way a phone's own taps come in: the engine hands them out before the frame begins.
func finger(key: String) -> void:
	for b in ep.hud.buttons():
		if b.key == key:
			for down in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = down
				ev.position = root.get_final_transform() * b.rect.get_center()
				ev.global_position = ev.position
				Input.parse_input_event(ev)
			for f in 3:
				await process_frame
			return
	print("no button ", key)

## Waits for the scene that comes after this one, with its card up.
func next_scene() -> void:
	var here := ep
	for k in 90:
		await process_frame
		if current_scene != null and current_scene != here and current_scene.get("hud") != null and not current_scene.hud.card.is_empty():
			break
	ep = current_scene

## The fight's commands that are up now: {words: button}.
func commands() -> Dictionary:
	var out := {}
	if ep.bout != null and ep.bout.layer.visible and ep.bout.view != null:
		for b in ep.bout.view.menu.find_children("*", "Button", true, false):
			if not b.is_queued_for_deletion():
				out[b.text] = b
	return out

func to_commands(secs := 90.0) -> bool:
	var end: float = ep.clock + secs
	while ep.clock < end:
		await process_frame
		if ep.hud.waiting:
			ep.hud.advanced.emit()
		if ep.bout != null and ep.bout.card != "":
			ep.bout.met.emit()
		if commands().has("ATTACK"):
			await for_secs(0.8)      # they have slid in
			return true
	return false

func press_command(words: String) -> bool:
	var b = commands().get(words)
	if b == null or b.disabled:
		return false
	await press(b.get_global_rect().get_center())
	return true

## All there is to know about the fight.
func fight_now() -> String:
	var b = ep.bout.view.core
	return var_to_str([b.units, b.cur, b.round_no, b.phase, b.queue, b.items, b.known, b.stats, b.events.size()])

func in_a_fight(shape: Vector2i) -> void:
	var at := "%dx%d" % [shape.x, shape.y]
	clean()
	root.size = shape
	saved_run("backlog", false)
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	var crew := {"foxes": {}, "items": {"coffee": 1}, "known": {"tick": {"break": true}}}
	for id in D.FOXES:
		crew.foxes[id] = [31, 9]
	cfg.set_value("run", "rules", {"enc": "backlog", "wave": 1, "crew": crew})
	cfg.save(SAVE)
	await open("resume")
	var got_there := await to_commands()
	var first := fight_now()
	check(got_there and await press_command("GUARD") and await to_commands(), "%s: into the second wave, and a turn taken" % at)
	var run := run_in_save()
	var was := fight_now()
	var all := commands()
	check(all.has("MENU"), "%s: there is a MENU" % at)
	if not all.has("MENU"):
		return
	var r: Rect2 = all.MENU.get_global_rect()
	check(ep.bout.screen.get_global_rect().encloses(r) and minf(r.size.x, r.size.y) >= 60.0, "%s: it's whole and a thumb wide (%s)" % [at, r])
	for b in all:
		if b != "MENU":
			check(not all[b].get_global_rect().intersects(r), "%s: clear of %s" % [at, b])
	check(ep.bout.view.intel == null or not ep.bout.view.intel.get_global_rect().intersects(r), "%s: and of the warning" % at)
	await press_command("MENU")
	check(ep.hud.visible and ep.hud.phone and not ep.bout.layer.visible, "%s: a tap opens the menu" % at)
	await tap("tab:Settings")
	for key in ["reduce", "large", "sound"]:
		var before: bool = ep.prefs[key]
		check(await tap("set:" + key) and ep.prefs[key] == not before, "%s: %s switches" % [at, key])
		cfg = ConfigFile.new()
		cfg.load(SAVE)
		check(cfg.get_value("prefs", key, before) == not before and run_in_save() == run, "%s: %s is in the save, and the run is as it was" % [at, key])
	check(ep.bout.arena.reduced and UI.still, "%s: Reduce motion has reached the fight" % at)
	await for_secs(3.0)
	check(fight_now() == was, "%s: the fight has waited" % at)
	root.size = Vector2i(shape.y, shape.x)      # the phone turns while the menu is up
	for k in 5:
		await process_frame
	await tap("close")
	for k in 5:
		await process_frame
	check(not ep.hud.visible and ep.bout.layer.visible and fight_now() == was, "%s: closed, the fight is back as it was" % at)
	all = commands()
	check(all.has("ATTACK") and all.values().all(func(b): return ep.bout.screen.get_global_rect().encloses(b.get_global_rect())), "%s: its commands fit the turned phone" % at)
	root.size = shape
	await for_secs(0.8)
	check(await press_command("GUARD") and await to_commands() and fight_now() != was, "%s: and it goes on" % at)
	# Out from the middle of a One More, with somebody on the floor: whoever is up has just what the Tick hates.
	var core = ep.bout.view.core
	for i in core.alive(1):
		if core.units[i].id == "tick":
			for f in core.front:
				if not "smash_stamp" in core.units[f].skills:
					core.units[f].skills = core.units[f].skills + ["smash_stamp"]
				core.units[f].sp = 30
			ep.bout.view.chosen.emit({"kind": "skill", "skill": "smash_stamp", "target": i})
	check(await to_commands() and core.extra, "%s: a weak hit, and One More" % at)

	await press_command("MENU")
	await tap("tab:Settings")
	OS.add_logger(ear)
	await finger("title")
	await next_scene()
	OS.remove_logger(ear)
	check(ear.heard.is_empty(), "%s: nothing went wrong on the way to the title: %s" % [at, " | ".join(ear.heard)])
	ear.heard.clear()
	check(ep.hud.card.get("title_art", false) and ep.bout == null and run_in_save() == run, "%s: Title screen goes there, and the wave's start is still in the save" % at)
	var on: Array = ep.hud.card.buttons.map(func(b): return b[0])
	check(on[0] in ["resume", "continue"] and await tap("card:" + on[0]), "%s: Continue is there (%s)" % [at, on])
	check(await to_commands(), "%s: Continue gets to the fight" % at)
	check(ep.fight.wave == 1 and ep.fight.crew.foxes == crew.foxes and fight_now() == first, "%s: the second wave, with what the crew had when it began, and the same dice" % at)

	await press_command("MENU")
	await tap("tab:Settings")
	await tap("restart")
	OS.add_logger(ear)
	await finger("restart")
	await next_scene()
	OS.remove_logger(ear)
	check(ear.heard.is_empty(), "%s: nor on the way to a restart: %s" % [at, " | ".join(ear.heard)])
	ear.heard.clear()
	check(ep.hud.card.get("title", "") == Episode.TITLES.backlog[0] and ep.bout == null, "%s: Restart incident goes back to its card (%s)" % [at, ep.hud.card.get("title", "")])
	root.size = Vector2i(844, 390)
