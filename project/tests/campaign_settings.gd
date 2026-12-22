extends SceneTree
## The player's own settings in the campaign, through the real buttons: "Reduce motion" chosen in the opening
## holds here, the map's MENU switches it (and the sound), it is saved where the opening reads it, and it
## reaches the foxes, the ones added later too.
##
##   godot --headless --path project --script res://tests/campaign_settings.gd
##
## Prints one line per check, then "CAMPAIGN SETTINGS PASS" (exit 0) or "CAMPAIGN SETTINGS FAIL" (exit 1).

const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
const Episode = preload("res://episode/episode.gd")
const PREFS := "user://settings_test_episode.cfg"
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

func _button(c: Node, starts: String) -> Button:
	for b in c.screen.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and not b.disabled and b.text.begins_with(starts):
			return b
	return null

## Waits for the button and presses it, as a tap does. False if it never shows.
func _tap(c: Node, starts: String) -> bool:
	for k in 240:
		var b := _button(c, starts)
		if b != null:
			b.pressed.emit()
			await _frames(3)
			return true
		await process_frame
	return false

func _open() -> Node:
	var c := Campaign.new()
	root.add_child(c)
	await _frames(4)
	return c

func _write(reduce: bool, sound: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "chapter", "opening")
	cfg.set_value("prefs", "reduce", reduce)
	cfg.set_value("prefs", "sound", sound)
	cfg.set_value("prefs", "large", true)
	cfg.save(PREFS)

func _saved(key: String):
	var cfg := ConfigFile.new()
	cfg.load(PREFS)
	return cfg.get_value("prefs", key, null)

func _run() -> void:
	State.save_path = RUN
	Episode.save_path = PREFS
	Campaign.prefs_path = PREFS
	var s := State.new(State.fresh("vig"))
	s.start_arc(0)
	s.data.step = "field"
	s.save()

	# Chosen in the opening: on from the first frame here.
	_write(true, false)
	var c := await _open()
	check(c.arena.reduced, "reduce motion, chosen in the opening, is on when the campaign opens")
	check(not c.prefs.sound, "and so is the sound being off")
	check(c.arena.actors.size() > 0 and c.arena.actors.values().all(func(a): return a.act == null or a.act.still), "the foxes on the title hold still")
	c.queue_free()
	await _frames(3)

	# Off, then switched on with the real buttons on the map.
	_write(false, true)
	c = await _open()
	check(not c.arena.reduced, "it is off when the opening has it off")
	check(await _tap(c, "CONTINUE"), "CONTINUE opens the saved run")
	check(await _tap(c, "MENU"), "the map has a MENU")
	var there := await _tap(c, "Settings")
	check(there, "the MENU has Settings")
	if there:
		check(await _tap(c, "Reduce motion: off"), "Settings offers Reduce motion, and says it is off")
		check(c.arena.reduced and _saved("reduce") == true, "one tap turns it on and saves it")
		check(_button(c, "Reduce motion: on") != null, "and the button says so")
		check(_saved("large") == true and _saved("sound") == true, "the opening's other settings are left alone")
		var late: Dictionary = c.arena.add_fox("blitzo" if not c.arena.actors.has("blitzo") else "draper", Vector3(4, 0, 0), 0.0)
		check(late.act.still, "a fox who comes in afterwards holds still too")
		var from: Vector3 = late.root.position
		var up := 0.0
		c.arena.hop(c.arena.actors.find_key(late))
		for k in 20:
			await process_frame
			up = maxf(up, late.root.position.y - from.y)
		check(up < 0.001, "and he doesn't hop (%.2f m)" % up)
		check(await _tap(c, "Sound: on") and not c.prefs.sound and _saved("sound") == false and c.music.volume_db < -60.0, "the sound switches off there too")
		check(await _tap(c, "Reduce motion: on") and not c.arena.reduced and _saved("reduce") == false, "a second tap turns the motion back on")
		check(await _tap(c, "Reduce motion: off") and await _tap(c, "Back") and _button(c, "MENU") != null, "Back goes to the map")
	c.queue_free()
	await _frames(3)

	# It holds in the opening, and the next time the campaign opens.
	var cfg := ConfigFile.new()
	cfg.load(PREFS)
	check(cfg.get_value("run", "chapter", "") == "opening", "the opening's own save is untouched")
	c = await _open()
	check(c.arena.reduced, "it is still on the next time")
	c.queue_free()
	await _frames(2)

	# The file may be missing or nonsense.
	var bad := ConfigFile.new()
	bad.set_value("prefs", "reduce", "yes please")
	bad.save(PREFS)
	c = await _open()
	check(not c.arena.reduced and c.prefs.sound, "a setting of the wrong kind counts as not set")
	c.queue_free()
	await _frames(2)
	for f in [PREFS, RUN]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("CAMPAIGN SETTINGS PASS" if failed == 0 else "CAMPAIGN SETTINGS FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
