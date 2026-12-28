extends SceneTree
## The Foundry's rule through a real loss, on the real campaign screens with autoplay off: the warning before floor 4's last
## fight, a Scan in a fight that is then lost, Retry, the warning again, a win without a Scan, and floor 5 opening the way the
## win says and not the loss. Then the same with the choices swapped. Nobody's hit points are touched: the crew loses by
## guarding until it is down, and wins with the autoplayer's moves. Buttons are pressed as a finger would.
##   godot --headless --path project --script res://tests/foundry_retry_route.gd [-- <folder for pictures, with a window>]
## Last line: FOUNDRY RETRY ROUTE PASS or FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Campaign = preload("res://campaign/campaign.gd")
const Auto = preload("res://campaign/autoplayer.gd")
const LIMIT := 180.0      # real seconds for each half
var game: Node
var fails := 0
var started := 0
var folder := ""
var shots := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0] if args.size() > 0 else ""
	_run.call_deferred()

func ok(good: bool, what: String) -> void:
	print("PASS  " if good else "FAIL  ", what)
	fails += int(not good)

func stuck() -> bool:
	return Time.get_ticks_msec() - started > LIMIT * 1000

func picture(what: String) -> void:
	if folder == "":
		return
	var speed := Engine.time_scale
	Engine.time_scale = 1.0
	await create_timer(0.6).timeout
	shots += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [folder, shots, what])
	Engine.time_scale = speed

func shown(kind: String) -> Array:
	return game.screen.find_children("*", kind, true, false).filter(func(c): return c.is_visible_in_tree() and not c.is_queued_for_deletion())

func words() -> String:
	return " ".join(shown("Label").map(func(l): return l.text))

func button(text: String) -> Button:
	for b in shown("Button"):
		if b.text == text and not b.disabled:
			return b
	return null

func press(text: String) -> void:
	while button(text) == null and not stuck():
		await process_frame
	if button(text) == null:
		ok(false, "never saw \"%s\" (showing %s)" % [text, shown("Button").map(func(b): return b.text)])
		return
	button(text).pressed.emit()
	await process_frame

func view() -> Node:
	for c in game.screen.get_children():
		if "core" in c and not c.is_queued_for_deletion():
			return c
	return null

## Fights what's up. `scan`: the Reviewer scans once, by the SCAN button and a target. `win`: or guard until down.
func fight(win: bool, scan: bool) -> void:
	while view() == null and not stuck():
		await process_frame
	var v := view()
	if v == null:
		ok(false, "no fight came up")
		return
	var core = v.core
	var turn := -1
	while is_instance_valid(v) and not v.is_queued_for_deletion() and not stuck():
		if core.phase == "input" and v.menu.get_child_count() > 0 and turn != core.events.size():
			turn = core.events.size()
			if scan and core.stats.scans == 0 and core.units[core.cur].role == "reviewer":
				await press("SCAN")
				var target: Button = null
				while target == null and not stuck():
					await process_frame
					for b in shown("Button"):
						if b.text.begins_with("SCAN\n"):
							target = b
				if target != null:
					target.pressed.emit()
			elif win:
				var a := Auto.choose(core)
				v.chosen.emit(Auto.choose(core, "mash") if a.kind == "scan" else a)
			else:
				v.chosen.emit({"kind": "guard"})
		await process_frame
	ok(core.phase == ("won" if win else "lost") and (core.stats.scans > 0) == scan,
		"the fight was %s, %s a Scan" % [core.phase, "with" if scan else "without"])

func half(room: int, scan_the_win: bool) -> void:
	started = Time.get_ticks_msec()
	var s := State.new(State.fresh("vig"))
	s.start_arc(4)
	s.data.step = "field"
	for id in D.FOXES:
		s.data.foxes[id].lv = 24      # about where a run gets here, and low enough to lose by guarding
	for i in 3:
		s.next_floor()
	s.data.field.done = [0, 1, 4]
	s.data.field.at = room
	s.save()
	change_scene_to_file("res://campaign/campaign.tscn")
	await process_frame
	while current_scene == null or current_scene.get("arena") == null:
		await process_frame
	game = current_scene
	game.prefs.sound = false
	Engine.time_scale = 8.0
	await press("CONTINUE")
	while button("Fight") == null and not stuck():
		await process_frame
	ok("Reviewer’s Scan" in words(), "room %d warns what a Scan does before the fight" % room)
	await picture("warning")
	await press("Fight")
	await fight(false, not scan_the_win)
	while button("Retry the fight") == null and not stuck():
		await process_frame
	ok(not game.state.data.field.has("foundry_scanned"), "a lost fight's Scan isn't remembered")
	await picture("lost")
	await press("Retry the fight")
	while button("Fight") == null and not stuck():
		await process_frame
	ok("Reviewer’s Scan" in words(), "the retry warns again")
	await press("Fight")
	await fight(true, scan_the_win)
	await press("Continue")
	while button("MENU") == null and not stuck():
		await process_frame
	ok(State.load_run().field.get("foundry_scanned") == scan_the_win and game.state.data.stats.losses == 1, "the save keeps the win's answer (%s) and one loss" % scan_the_win)
	game.tapped.emit("n8")      # the rest, then the stairs, then floor 5's fight
	await press("Move on")
	while button("MENU") == null and not stuck():
		await process_frame
	game.tapped.emit("n9")
	while (game.state.data.field.floor != 4 or button("MENU") == null) and not stuck():
		if button("SKIP") != null:
			button("SKIP").pressed.emit()
		await process_frame
	game.tapped.emit("n1")
	while button("Fight") == null and not stuck():
		await process_frame
	ok(("One fox acts first" if scan_the_win else "The enemies act first") in words(), "floor 5 says: " + words().substr(0, 110))
	await picture("floor5")
	await press("Fight")
	while view() == null and not stuck():
		await process_frame
	ok(view() != null and view().core.units[view().core.cur].side == (0 if scan_the_win else 1), "and %s first" % ("a fox goes" if scan_the_win else "the enemies go"))
	await picture("opening")
	ok(not stuck(), "inside %d seconds" % LIMIT)
	Engine.time_scale = 1.0

func _run() -> void:
	State.save_path = "user://foundry_retry_route.cfg"
	Campaign.autoplay = false
	if folder != "":
		DirAccess.make_dir_recursive_absolute(folder)
	await half(6, false)
	await half(7, true)
	State.erase()
	print("FOUNDRY RETRY ROUTE PASS" if fails == 0 else "FOUNDRY RETRY ROUTE FAIL (%d)" % fails)
	quit(int(fails > 0))
