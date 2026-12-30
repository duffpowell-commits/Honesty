extends SceneTree
## False Green's build board, in each of the states the story shows it in (Vig, Dec 23: the evidence under Lunch ran over
## the slate's bottom edge, and the words over it hid the rows they were about).
##   - Everything written on the board stays on the dark slate, clear of its frame.
##   - Held sideways, no line said while the camera is on the board covers any of it, at either text size.
##   godot --headless --fixed-fps 30 --path . --script res://tests/episode_board.gd
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tests/episode_board.gd -- <folder>
## With a window it does that size alone, and with a folder it saves a picture of each state.
## Last line: EPISODE BOARD PASS or EPISODE BOARD FAIL.
const Episode = preload("res://episode/episode.gd")
const Stage = preload("res://episode/stage.gd")
const CLEAR := 0.03          # how far inside the slate's edge the words have to stop, in the board's own metres
var save := "user://episode_board_tests_%d.cfg" % OS.get_process_id()      # its own, so two sizes can run side by side
var fails := 0
var seen := {}               # what the board has said, state by state
var ep: Node

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)

func _initialize() -> void:
	Engine.max_fps = 0
	Episode.save_path = save
	Episode.splashed = true
	_run.call_deferred()

func open(wave: int, large: bool) -> void:
	var cfg := ConfigFile.new()
	var stats: Dictionary = Episode.fresh_stats()
	stats.done = ["patty"]
	for kv in [["chapter", "green"], ["carry", 1], ["stats", stats], ["rules", {"enc": "green", "wave": wave}]]:
		cfg.set_value("run", kv[0], kv[1])
	for kv in [["reduce", true], ["large", large], ["sound", false]]:
		cfg.set_value("prefs", kv[0], kv[1])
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

## Words on the board that the spoken line covers, on a phone held sideways, where they sit over the room.
func covered() -> Array:
	var out := []
	var boxes: Array[Rect2] = []
	for p in ep.hud.box.get_children():
		if p.has_meta("talk") and not p.is_queued_for_deletion():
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

## Through everything said before a wave, with the board up: at every line, is it whole, and can it be read?
func round_of(large: bool, shots: String) -> void:
	var at := "%dx%d, %s text" % [root.size.x, root.size.y, "larger" if large else "normal"]
	for wave in 2:
		await open(wave, large)
		var lines := 0
		var bad := {}
		var end: float = ep.clock + 60.0
		while ep.clock < end and (ep.bout == null or not ep.bout.layer.visible):
			await process_frame
			if not ep.hud.card.is_empty():
				ep.hud.chose.emit(ep.hud.card.buttons[0][0])
			elif ep.hud.waiting:
				for k in 3:
					await process_frame
				lines += 1
				var state := ", ".join(ep.stage.board.find_children("*", "Label3D", true, false).filter(func(l): return l.text != "").map(func(l): return l.text))
				seen[state] = true
				for o in off_the_slate():
					bad[o] = true
				if root.size.x > root.size.y and ep.stage.cam_look.x > 1.0 and "threat" == shot_now():
					for o in covered():
						bad["%s by “%s”" % [o, ep.hud.words.left(30)]] = true
				if shots != "":
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("%s/board-%d-%d-%dx%d%s.png" % [shots, wave, lines, root.size.x, root.size.y, "-large" if large else ""])
				ep.hud._advance()      # as a tap does
		check(lines >= 3, "%s, wave %d: %d lines are said with the board up" % [at, wave + 1, lines])
		check(bad.is_empty(), "%s, wave %d: every word is on the slate and none is covered %s" % [at, wave + 1, str(bad.keys()) if not bad.is_empty() else ""])

## The shot the camera has settled in, by name.
func shot_now() -> String:
	for k in Stage.SHOTS:
		if ep.stage.cam_pos.is_equal_approx(Stage.SHOTS[k][0]):
			return k
	return ""

func _run() -> void:
	var shots: String = "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	var sizes := [root.size]
	if DisplayServer.get_name() == "headless":
		sizes = [Vector2i(844, 390), Vector2i(390, 844)]
	for size in sizes:
		root.size = size
		for large in [false, true]:
			await round_of(large, shots)
	check(seen.size() >= 3, "the board was seen in %d states: all green, two red, two proven" % seen.size())
	DirAccess.remove_absolute(save)
	print("EPISODE BOARD PASS" if fails == 0 else "EPISODE BOARD FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
