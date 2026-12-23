extends SceneTree
## The player's own settings in the campaign, with real taps on the real screens at the real window size:
##   - "Reduce motion" and "Sound" chosen in the opening hold here; the map's MENU switches both and saves them.
##   - Switching never costs the opening's progress: a run halfway through comes back whole, and a save that can't be
##     read, or can't be written, is left as it is.
##   - Reduced motion really is still: every bone of every standing fox and enemy, the banners, the words and numbers
##     that pop out of a hit, and the credits. (With it off the same bones do move, so the measuring works.)
##
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 844x390 --script res://tests/campaign_settings.gd
##
## Prints one line per check, then "CAMPAIGN SETTINGS PASS (<size>)" (exit 0) or "CAMPAIGN SETTINGS FAIL" (exit 1).

const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
const Story = preload("res://campaign/story.gd")
const UI = preload("res://campaign/ui.gd")
const D = preload("res://campaign/data.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Episode = preload("res://episode/episode.gd")
const PREFS := "user://settings_test_episode.cfg"
const OLD := "user://settings_test_old.cfg"
const RUN := "user://settings_test_campaign.cfg"

var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for k in n:
		await process_frame

func _wait(s: float) -> void:
	await create_timer(s).timeout

# ---------------------------------------------------------------- taps

func _button(c: Node, starts: String) -> Button:
	for b in c.screen.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and not b.disabled and b.text.begins_with(starts):
			return b
	return null

## Waits for the button to be there and at rest, then taps the middle of it on the glass. False if it never shows.
func _tap(c: Node, starts: String) -> bool:
	var was := Rect2()
	for k in 400:
		await process_frame
		var b := _button(c, starts)
		if b == null:
			continue
		var at := b.get_global_rect()
		if at != was or not root.get_visible_rect().encloses(at.grow(-2.0)):
			was = at
			continue
		var hit := [false]
		b.pressed.connect(func(): hit[0] = true, CONNECT_ONE_SHOT)
		for down in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			ev.position = at.get_center()
			ev.global_position = at.get_center()
			root.push_input(ev, true)
		await _frames(3)
		return hit[0]
	return false

func _open() -> Node:
	var c := Campaign.new()
	root.add_child(c)
	await _frames(4)
	return c

func _close(c: Node) -> void:
	c.queue_free()
	await _frames(3)

func _to_settings(c: Node) -> bool:
	return await _tap(c, "CONTINUE") and await _tap(c, "MENU") and await _tap(c, "Settings")

# ---------------------------------------------------------------- files

## The opening's own save, written by the opening: the second incident under way, two turns in.
func _opening_save(reduce: bool, sound: bool, turns := 9, carry := 2) -> Dictionary:
	var ep := Episode.new()
	ep.chapter = "green"
	ep.carry = carry
	ep.rules.start("green")
	ep.rules.turns = 2
	ep.stats.turns = turns
	ep.stats.done = ["patty"]
	ep.prefs = {"reduce": reduce, "large": true, "sound": sound}
	ep._save()
	var d: Dictionary = ep.rules.to_dict()
	ep.free()
	return d

func _as_the_opening_reads_it() -> Dictionary:
	var ep := Episode.new()
	ep._load()
	var out := {"chapter": ep.chapter, "carry": ep.carry, "turns": ep.stats.turns, "done": ep.stats.done, "rules": ep.saved_rules,
		"prefs": ep.prefs, "resumes": ep.has_run()}
	ep.free()
	return out

func _saved(key: String):
	var cfg := ConfigFile.new()
	cfg.load(PREFS)
	return cfg.get_value("prefs", key, null)

func _raw() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(PREFS)

func _remove(path: String) -> void:
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

# ---------------------------------------------------------------- stillness

## Every bone of every fox and enemy on show, and every shape key, as it stands this frame.
func _bones(arena: Node) -> Dictionary:
	var out := {}
	for k in arena.actors:
		if not arena.actors[k].root.visible:
			continue
		for s in arena.actors[k].root.find_children("*", "Skeleton3D", true, false):
			for b in s.get_bone_count():
				out["%s/%s" % [k, s.get_bone_name(b)]] = s.global_transform * s.get_bone_global_pose(b)
	return out

## The most any bone's place or direction changes over `time`, and which one.
func _stirs(arena: Node, time := 1.2) -> Array:
	var first := _bones(arena)
	var most := 0.0
	var which := "(no bones)" if first.is_empty() else ""
	var end := Time.get_ticks_msec() + int(time * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		var at := _bones(arena)
		for b in first:
			var d: float = (at[b].origin - first[b].origin).length()
			for axis in 3:
				d = maxf(d, (at[b].basis[axis] - first[b].basis[axis]).length())
			if d > most:
				most = d
				which = b
	return [most, which]

## Watches what `show` puts under `holder` until it is gone: [most it moved or grew, faintest it got, frames seen].
## A slow machine moves the game on 0.13 s a frame, however long the frame took. That stepped right over a banner's
## 0.2 s fade, and a limit by the clock ran out before a number had faded (CI, build 80). So what is watched plays five
## times slower, and `limit` is in the game's own seconds.
func _watch(holder: Node, show: Callable, limit := 4.0) -> Array:
	var before := holder.get_children()
	var pace := Engine.time_scale
	Engine.time_scale = pace * 0.2
	show.call()
	var start := {}
	var most := 0.0
	var faintest := 1.0
	var frames := 0
	var left := limit
	while left > 0.0:
		await process_frame
		left -= maxf(root.get_process_delta_time(), 0.001)
		var there := holder.get_children().filter(func(n): return not n in before and not n.is_queued_for_deletion())
		if there.is_empty():
			break
		frames += 1
		for n in there:
			var p = n.position
			var s = n.scale
			if not start.has(n):
				start[n] = [p, s]
			most = maxf(most, maxf((p - start[n][0]).length(), (s - start[n][1]).length()))
			if "modulate" in n:
				faintest = minf(faintest, n.modulate.a)
	Engine.time_scale = pace
	return [most, faintest, frames]

# ---------------------------------------------------------------- the checks

func _run() -> void:
	State.save_path = RUN
	Episode.save_path = PREFS
	Campaign.prefs_path = PREFS
	Campaign.old_prefs_path = OLD
	for f in [PREFS, PREFS + ".new", OLD]:
		_remove(f)
	var s := State.new(State.fresh("vig"))
	s.start_arc(0)
	s.data.step = "field"
	s.save()
	if "disk" in OS.get_cmdline_user_args():
		await _full_disk()
	else:
		await _settings_hold()
		await _progress_is_safe()
		await _newer_copy_in_a_browser()
		# On its own, because going past the size limit would end this run.
		var out := []
		var line := "trap '' XFSZ; exec '%s' --headless --path '%s' --script res://tests/campaign_settings.gd -- disk" % [OS.get_executable_path(), ProjectSettings.globalize_path("res://")]
		var code := OS.execute("bash", ["-c", line], out, true)
		for l in str(out[0]).split("\n"):
			if l.begins_with("PASS") or l.begins_with("FAIL") or "SCRIPT ERROR" in l:
				print(l)
		check(code == 0 and "CAMPAIGN SETTINGS PASS" in out[0] and not "SCRIPT ERROR" in out[0], "all of that on a full disk")
		await _nothing_stirs()
	for f in [PREFS, PREFS + ".new", OLD, RUN]:
		_remove(f)
	var size := "%dx%d" % [root.size.x, root.size.y]
	print("CAMPAIGN SETTINGS PASS (%s)" % size if failed == 0 else "CAMPAIGN SETTINGS FAIL (%s, %d)" % [size, failed])
	quit(0 if failed == 0 else 1)

func _settings_hold() -> void:
	# Chosen in the opening: on from the first frame here.
	_opening_save(true, false)
	var c := await _open()
	check(c.arena.reduced and not c.prefs.sound, "reduce motion on and sound off, chosen in the opening, hold when the campaign opens")
	await _close(c)

	# Off, then switched with taps on the map.
	var rules := _opening_save(false, true)
	c = await _open()
	check(not c.arena.reduced, "it is off when the opening has it off")
	check(await _to_settings(c), "CONTINUE, MENU, Settings, by tap")
	check(await _tap(c, "Reduce motion: off") and c.arena.reduced and _saved("reduce") == true, "one tap turns it on and saves it")
	await _frames(20)
	check(_button(c, "Reduce motion: on") != null, "and the button says so")
	# A fox who isn't in the scene yet, built from nothing.
	var id := "torque"
	if c.arena.actors.has(id):
		c.arena.actors[id].root.free()
		c.arena.actors.erase(id)
	var late: Dictionary = c.arena.add_fox(id, Vector3(4, 0, 0), 0.0)
	check(late.act.still, "a fox who is made afterwards holds still too")
	var moved := await _watch(late.root.get_parent(), func(): c.arena.hop(id), 0.6)
	check(late.root.position.y < 0.001 and moved[0] < 0.001, "and doesn't hop")
	check(await _tap(c, "Sound: on") and not c.prefs.sound and _saved("sound") == false and c.music.volume_db < -60.0, "the sound switches off there too")
	check(await _tap(c, "Reduce motion: on") and not c.arena.reduced and _saved("reduce") == false, "a second tap turns the motion back on")
	check(await _tap(c, "Reduce motion: off") and await _tap(c, "Back"), "on again, and Back")
	await _frames(20)
	check(_button(c, "MENU") != null, "Back goes to the map")
	await _close(c)
	var now := _as_the_opening_reads_it()
	check(now.resumes and now.chapter == "green" and now.carry == 2 and now.turns == 9 and now.done == ["patty"] and var_to_str(now.rules) == var_to_str(rules),
		"after five switches the opening resumes the same incident, turn and score")
	check(now.prefs == {"reduce": true, "large": true, "sound": false}, "and has the new settings, its own third one untouched")
	c = await _open()
	check(c.arena.reduced and not c.prefs.sound, "both still hold the next time")
	await _close(c)

func _progress_is_safe() -> void:
	# No save yet, but the earlier build's choice: it counts, and switching the sound alone doesn't lose it.
	_remove(PREFS)
	var old := ConfigFile.new()
	old.set_value("accessibility", "reduce_motion", true)
	old.save(OLD)
	var c := await _open()
	check(c.arena.reduced, "with no save, reduce motion from the earlier build counts here as in the opening")
	check(await _to_settings(c) and await _tap(c, "Sound: on"), "the sound is switched off")
	await _close(c)
	check(_as_the_opening_reads_it().prefs == {"reduce": true, "large": false, "sound": false}, "and the opening still has reduce motion on")
	_remove(OLD)

	# A save that is there but can't be read: a bad line in the middle of a real one.
	_opening_save(false, true)
	var text := FileAccess.get_file_as_string(PREFS)
	var f := FileAccess.open(PREFS, FileAccess.WRITE)
	f.store_string(text.replace("[prefs]", "carry=((\n[prefs]"))
	f.close()
	var before := _raw()
	check(ConfigFile.new().load(PREFS) != OK, "(the damaged save really can't be read)")
	c = await _open()
	check(not c.arena.reduced and c.prefs.sound, "a damaged save counts as no settings")
	check(await _to_settings(c) and await _tap(c, "Reduce motion: off") and c.arena.reduced, "reduce motion can be switched on anyway")
	check(_raw() == before, "and the damaged save is left byte for byte as it was")
	await _frames(20)
	check(_says(c, "couldn't be saved"), "the screen says it wasn't saved")
	await _close(c)

	# A save that can be read, but the new one can't be written.
	_opening_save(false, true)
	before = _raw()
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(PREFS + ".new"))
	c = await _open()
	check(await _to_settings(c) and await _tap(c, "Reduce motion: off") and c.arena.reduced, "with nowhere to write, the switch still works")
	check(_raw() == before, "and the opening's save is as it was")
	await _frames(20)
	check(_says(c, "couldn't be saved"), "the screen says so")
	_remove(PREFS + ".new")
	check(await _tap(c, "Reduce motion: on"), "switched again once there is room")
	await _frames(20)
	check(_saved("reduce") == false and not _says(c, "couldn't be saved"), "it saves, and the note goes away")
	await _close(c)

	# A setting of the wrong kind counts as not set.
	var bad := ConfigFile.new()
	bad.set_value("prefs", "reduce", "yes please")
	bad.save(PREFS)
	c = await _open()
	check(not c.arena.reduced and c.prefs.sound, "a setting of the wrong kind counts as not set")
	await _close(c)

## A full disk cuts the new file short and ConfigFile still says OK.
func _full_disk() -> void:
	_opening_save(false, true)
	var text := ConfigFile.new()
	text.load(PREFS)
	text.set_value("run", "padding", "x".repeat(2000))      # a run with some weight, so the cut goes through it
	text.save(PREFS)
	var before := _raw()
	var c := await _open()
	check(await _to_settings(c), "Settings, by tap")
	OS.execute("prlimit", ["--pid", str(OS.get_process_id()), "--fsize=600:unlimited"])
	var cut := PREFS + ".cut"
	check(text.save(cut) == OK and FileAccess.get_file_as_bytes(cut).size() == 600, "a full disk cuts a file short and calls it saved (or this test tests nothing)")
	_remove(cut)
	check(await _tap(c, "Reduce motion: off") and c.arena.reduced, "on a full disk the switch still works")
	check(_raw() == before, "and the opening's save stays whole")
	await _frames(20)
	check(_says(c, "couldn't be saved"), "and the screen says it wasn't saved")
	OS.execute("prlimit", ["--pid", str(OS.get_process_id()), "--fsize=unlimited:unlimited"])
	check(await _tap(c, "Sound: on"), "another switch once there is room")
	await _frames(20)
	check(_saved("reduce") == true and _saved("sound") == false and not _says(c, "couldn't be saved"), "carries both, and the note goes away")
	var now := ConfigFile.new()
	check(now.load(PREFS) == OK and now.get_value("run", "padding", "").length() == 2000, "with the run still in it")
	await _close(c)

func _says(c: Node, words: String) -> bool:
	return c.screen.find_children("*", "Label", true, false).any(func(l): return not l.is_queued_for_deletion() and words in l.text)

## The browser's own storage, for a test.
class Browser extends RefCounted:
	var items := {}
	var told := 0
	func take(key: String) -> String:
		return items.get(key, "")
	func put(key: String, text: String) -> bool:
		items[key] = text
		return true
	func moved() -> void:
		told += 1

## In a browser the file reaches the disk late, and web_save.gd's copy can be a step ahead of it. The switches come from the
## newer of the two, and writing them must not put the older one's run back.
func _newer_copy_in_a_browser() -> void:
	var web := preload("res://web_save.gd")
	_remove(PREFS)
	web.stand_in = Browser.new()
	web.seen = {}
	_opening_save(false, true)
	var late := _raw()
	_opening_save(false, false, 12, 5)
	var f := FileAccess.open(PREFS, FileAccess.WRITE)
	f.store_buffer(late)
	f.close()
	web.seen = {}
	var c := await _open()
	check(not c.prefs.sound, "in a browser, a choice only the newer copy has holds in the campaign")
	check(await _to_settings(c) and await _tap(c, "Reduce motion: off") and c.arena.reduced, "reduce motion switched on there")
	var got := _as_the_opening_reads_it()
	check(got.carry == 5 and got.turns == 12 and got.prefs.reduce and not got.prefs.sound, "the opening goes on from the newer copy, with both choices (%d, %d, %s)" % [got.carry, got.turns, got.prefs])
	await _close(c)

	# The other way round: the browser didn't take the last two saves' copies, so the file is ahead. The switch has to be
	# newer than the file, or the next visit goes on without it.
	_remove(PREFS)
	web.stand_in = Browser.new()
	web.seen = {}
	_opening_save(false, true, 9, 2)
	var held: Dictionary = web.stand_in.items.duplicate()
	_opening_save(false, true, 11, 4)
	_opening_save(false, true, 12, 5)
	web.stand_in.items = held
	web.seen = {}
	late = _raw()
	c = await _open()
	check(await _to_settings(c) and await _tap(c, "Reduce motion: off"), "with the file two saves ahead, reduce motion switched on")
	f = FileAccess.open(PREFS, FileAccess.WRITE)          # closed before the browser has the file: only the copy got there
	f.store_buffer(late)
	f.close()
	web.seen = {}
	got = _as_the_opening_reads_it()
	check(got.carry == 5 and got.turns == 12 and got.prefs.reduce, "and the next visit has it, with the file's run (%d, %d, %s)" % [got.carry, got.turns, got.prefs])
	await _close(c)

	# Two tabs: this one opened with the sound on, and the other has turned it off since.
	_remove(PREFS)
	web.stand_in = Browser.new()
	web.seen = {}
	_opening_save(false, true)
	web.seen = {}
	c = await _open()
	var mine: Dictionary = web.seen.duplicate()
	_opening_save(false, false, 10, 3)                    # the other tab
	web.seen = mine
	var there: String = web.stand_in.items["save:" + PREFS]
	late = _raw()
	check(await _to_settings(c) and await _tap(c, "Reduce motion: off"), "another tab turned the sound off, and this one switches reduce motion on")
	await _frames(20)
	check(web.stand_in.items["save:" + PREFS] == there and _raw() == late and web.stand_in.told > 0, "nothing is written over the other tab's save, and the player is told")
	check(_says(c, "couldn't be saved"), "the screen says so too")
	web.seen = {}
	web.behind = false
	got = _as_the_opening_reads_it()
	check(got.carry == 3 and got.turns == 10 and not got.prefs.sound, "the other tab's choice and run stay (%d, %d, %s)" % [got.carry, got.turns, got.prefs])
	await _close(c)
	web.stand_in = null
	web.seen = {}
	web.behind = false
	web.thin = false
	_remove(PREFS)

func _nothing_stirs() -> void:
	_opening_save(false, true)
	var c := await _open()
	await _tap(c, "CONTINUE")
	await _wait(1.0)
	var got := await _stirs(c.arena)
	check(got[0] > 0.002, "(motion on: standing foxes breathe, %.4f at %s)" % got)
	c._switch("reduce")
	await _wait(1.0)
	got = await _stirs(c.arena)
	check(got[0] < 0.0001, "motion reduced: every bone of every fox on the map stands still (%.5f at %s)" % got)
	c.arena.pose("vig", "think")
	await _wait(0.6)
	got = await _stirs(c.arena, 0.8)
	check(got[0] < 0.0001, "and in a gesture (%.5f at %s)" % got)

	# A fight: the crew, three enemies, one fox and one enemy down.
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	c.arena.go_studio(0, D.ARCS[0].accent)
	var team := []
	for id in D.ARCS[0].pool[0]:
		team.append([id, 1])
	var view := BattleView.new()
	view.core = st.new_battle(team, 5, false)
	view.arena = c.arena
	view.game = c
	view.lead = "vig"
	c.layer.add_child(view)
	view.stand()
	var fox: String = view.keys[view.core.front[1]]
	var foe: String = view.keys[view.core.alive(1)[0]]
	c.arena.knock_down(fox)
	c.arena.knock_down(foe)
	await _wait(2.5)
	got = await _stirs(c.arena)
	check(got[0] < 0.0001, "in a fight, everyone stands or lies still (%.5f at %s)" % got)
	for one in [["a banner", view.over, func(): view._banner("GUARD HOOK caught it", UI.CYAN)], ["a line of floating words", view.over, func(): view._float_text("Vig guards", UI.DIM)],
			["a number off a hit", c.arena.fx, func(): c.arena.number(Vector3(0, 1, 0), "42", UI.RED)], ["a ring on the floor", c.arena.fx, func(): c.arena.ring_burst(Vector3.ZERO, UI.RED)]]:
		var w := await _watch(one[1], one[2])
		check(w[0] < 0.001 and w[2] >= 2, "%s stays where it is (moved %.3f in %d frames)" % [one[0], w[0], w[2]])
		if one[0] != "a ring on the floor":
			check(w[1] < 0.5, "and fades out")
	var a: Dictionary = c.arena.actors[fox]
	c.arena.stand_up(fox)
	check(absf(a.root.rotation.x) < 0.001, "a fox getting up is up at once")
	var other: String = view.keys[view.core.front[2]]
	var there: Vector3 = c.arena.actors[other].home
	c.arena.swap_places(fox, other)
	await _frames(2)
	check(a.root.position.is_equal_approx(there), "two foxes trading places are simply there")
	c.arena.cast(fox, UI.GOLD)
	var high := 0.0
	for k in 30:
		await process_frame
		high = maxf(high, a.root.position.y - there.y)
	check(high < 0.001, "a cast has no hop in it")
	view.queue_free()

	# The credits.
	var over := [false]
	c.redraw = Callable()
	var roll := func(): await c.credits(); over[0] = true
	roll.call()
	var read := []
	for page in Story.CREDITS.size() + 1:
		await _frames(20)
		var rows: Array = c.screen.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion() and l.text in Story.CREDITS)
		var ys := rows.map(func(l): return l.global_position.y)
		await _wait(0.4)
		check(not rows.is_empty() and rows.all(func(l): return is_instance_valid(l)) and rows.map(func(l): return l.global_position.y) == ys \
			and rows.all(func(l): return root.get_visible_rect().encloses(l.get_global_rect().grow(-2.0))), "credits, page %d: %d lines on the screen, standing still" % [page + 1, rows.size()])
		read.append_array(rows.map(func(l): return l.text))
		var last := _button(c, "DONE") != null
		if not await _tap(c, "DONE" if last else "NEXT") or last:
			break
	await _frames(3)
	check(read == Story.CREDITS and over[0], "every line of the credits was on a page, once, and DONE ends them")
	await _close(c)
	UI.still = false
