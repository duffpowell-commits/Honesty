extends SceneTree
## Duff's burger, by real taps on the screen (Codex, Dec 22, on 39d9f3d).
## Leaving: each of the three taps is made where its button is, and the save is copied before another frame runs, as
## if the phone died under the thumb. Coming back from the copy must never ask for that tap again. What to expect is
## the list of taps this test has made, never the game's own count.
## Skip: tapped at points all through the printer's swap. Once the rings are up the burgers stay where they are, each
## ring is round its own burger, and a tap on the marked one serves it.
##   xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 --resolution 844x390 --script res://tests/episode_burger_taps.gd
## Last line: EPISODE BURGER TAPS PASS or EPISODE BURGER TAPS FAIL.
const Episode = preload("res://episode/episode.gd")
const ORDER := ["look", "mark", "lines"]
const SAVE := "user://episode_burger_taps_%s.cfg"
const SKIP_AT := [0.0, 0.2, 0.5, 0.7, 0.88, 1.05, 1.25]      # seconds into the swap: signs down by 0.45, burgers round by 1.35
var fails := 0
var ep: Node

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", what)

func _initialize() -> void:
	Episode.splashed = true
	_run.call_deferred()

func open(save: PackedByteArray) -> void:
	var f := FileAccess.open(Episode.save_path, FileAccess.WRITE)
	f.store_buffer(save)
	f.close()
	Episode.boot = "resume"
	if current_scene != null:
		current_scene.dead = true      # leaving: nothing of it may write the save again
	change_scene_to_file("res://episode/episode.tscn")
	await process_frame
	await process_frame
	while current_scene == null or current_scene.get("hud") == null or not current_scene.running:
		await process_frame
	ep = current_scene
	ep.prefs.sound = false

func at_burger(tapped: int) -> PackedByteArray:
	var stats := Episode.fresh_stats()
	stats.lunch = tapped
	var cfg := ConfigFile.new()
	cfg.set_value("run", "chapter", "patty")
	cfg.set_value("run", "carry", 1)
	cfg.set_value("run", "stats", stats)
	cfg.set_value("run", "rules", {})
	return cfg.encode_to_text().to_utf8_buffer()

func find(key: String) -> Dictionary:
	for b in ep.hud.buttons():
		if (b.key == key or b.label == key) and not b.disabled:
			return b
	return {}

func tap(at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)

## Taps past lines until one of these buttons can be pressed. "" if none comes, or the burger is over.
func wait_for(keys: Array, secs := 40.0) -> String:
	var end: float = ep.clock + secs
	while ep.clock < end and ep.chapter == "patty":
		await process_frame
		if ep.hud._held():
			continue
		for k in keys:
			if not find(k).is_empty():
				return k
		var on := find("continue")
		if ep.hud.waiting and not on.is_empty():
			tap(on.rect.get_center())
	return ""

## Where a burger is on the screen now.
func burger(p: int) -> Vector2:
	var view: Rect2 = ep.hud.stage_rect
	return view.position + ep.burger_at(p)[0] * view.size

func moved(p: int, was: Vector3) -> bool:
	return ep.stage.patties[p].node.position.distance_to(was) > 0.002

func _run() -> void:
	Episode.save_path = SAVE % ("%dx%d" % [root.size.x, root.size.y])      # its own, so both shapes can run at once
	# ---- leaving the instant a tap is taken
	var made: Array = []
	var save := at_burger(0)
	while made.size() < ORDER.size():
		await open(save)
		var asked := await wait_for(ORDER.map(func(k): return "choice:" + k))
		check(asked == "choice:" + ORDER[made.size()], "after tapping %s and leaving at once, it asked for %s" % [made, asked])
		if asked == "":
			break
		tap(find(asked).rect.get_center())
		save = FileAccess.get_file_as_bytes(Episode.save_path)      # the same instant: no frame has run
		made.append(asked.trim_prefix("choice:"))
		if made.size() > ORDER.size() * 2:
			break
	check(made == ORDER, "the taps it took, leaving after each: %s" % str(made))
	await open(save)
	check(ep.chapter != "patty", "served, left at once, and it wants the burger again")

	# ---- Skip in the middle of the swap
	for at in SKIP_AT:
		for first in ["lines", "plain"]:
			await open(at_burger(2))
			var who := "Skip %.2f s into the swap, then the %s one" % [at, first]
			var bits: Array = ep.stage.patties
			var end: float = ep.clock + 20.0
			while bits[0].card.position.is_equal_approx(bits[0].card_at) and ep.clock < end:
				await process_frame
			var began: float = ep.clock
			while ep.clock < began + at:
				await process_frame
			var skip := find("skip")
			check(not skip.is_empty(), who + ": there is no Skip to tap")
			if skip.is_empty():
				continue
			var half: bool = moved(0, bits[0].at) and moved(0, bits[1].at)
			check(half == (at > 0.46), "%s: the burgers were %s" % [who, "between places" if half else "in place"])
			tap(skip.rect.get_center())
			check(await wait_for(["choice:lines"]) != "", who + ": never asked which one")
			check(not moved(0, bits[1].at) and not moved(1, bits[0].at), who + ": the burgers hadn't changed places when the rings came up")
			# A slow thumb: 1.5 s with the rings up.
			var stay: float = ep.clock + 1.5
			var slid := 0.0
			while ep.clock < stay:
				await process_frame
				for p in 2:
					slid = maxf(slid, bits[p].node.position.distance_to(bits[1 - p].at))
			check(slid < 0.002, "%s: a burger slid %.2f m with the rings up" % [who, slid])
			for p in 2:
				var ring: Rect2 = find("choice:" + ["plain", "lines"][p]).rect
				check(ring.get_center().distance_to(burger(p)) < 4.0, "%s: the ring for %s is %.0f px off its burger" % [who, ["the plain one", "the marked one"][p], ring.get_center().distance_to(burger(p))])
			# The thumb goes for the burger it sees, not for a button.
			if first == "plain":
				tap(burger(0))
				check(ep.chapter == "patty", who + ": the raw one was served")
				check(ep.hud.words.begins_with("Not that one."), "%s: nobody stopped the raw one; the words up are “%s”" % [who, ep.hud.words])
				check(await wait_for(["choice:lines"]) != "", who + ": no second try after the raw one")
			tap(burger(1))
			await process_frame
			check(ep.chapter == "greenlight", who + ": a tap on the marked one didn't serve it")
	print("EPISODE BURGER TAPS PASS (%dx%d)" % [root.size.x, root.size.y] if fails == 0 else "EPISODE BURGER TAPS FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
