extends SceneTree
## The campaign's title, with a run to continue and without one, at every screen shape: each button's words fit
## inside it and it is on the screen. (Codex, Dec 22: with CONTINUE showing at 16:9 the third button was cut off.)
## All five foxes are whole too, tails and elbows, and stay whole when the phone turns. (Vig, Dec 30: upright, the outer
## two ran off the sides.)
##   xvfb-run -a -s "-screen 0 2400x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/campaign_title_fit.gd
## Last line: CAMPAIGN TITLE FIT PASS or FAIL.
const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
const SIZES := [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1560, 720), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1024, 768), Vector2i(2340, 1000)]
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", what)
## All five foxes show, and every point of each one's body as it is posed now lands inside the picture, with his face
## clear of the words above and the buttons below.
func whole(at: String) -> void:
	var arena: Node3D = current_scene.arena
	var view := root.get_visible_rect().size
	var in_view: Transform3D = arena.cam.get_camera_transform().affine_inverse()
	var project: Projection = arena.cam.get_camera_projection()
	var shown := 0
	for key in arena.actors:
		var a: Dictionary = arena.actors[key]
		if not a.root.is_visible_in_tree():
			continue
		shown += 1
		var low := Vector2(INF, INF)
		var high := -low
		var points := 0
		for part: MeshInstance3D in a.root.find_children("*", "MeshInstance3D", true, false):
			if part.skin == null or not part.is_visible_in_tree():
				continue
			var body := part.bake_mesh_from_current_skeleton_pose()
			for surface in body.get_surface_count():
				var skin: PackedVector3Array = (in_view * part.global_transform) * (body.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
				points += skin.size()
				for k in range(0, skin.size(), 3):
					var v := skin[k]
					var p := Vector2(project.x.x * v.x, -project.y.y * v.y) / -v.z * 0.5 + Vector2(0.5, 0.5)
					low = low.min(p)
					high = high.max(p)
		check(points > 1000, "%s: %s has no body to look at" % [at, key])
		check(low.x > 0.005 and high.x < 0.995 and low.y > 0.005 and high.y < 0.995, "%s: %s reaches from %s to %s of the picture" % [at, key, low, high])
		var skel: Skeleton3D = a.root.find_children("*", "Skeleton3D", true, false)[0]
		var face: Vector2 = arena.cam.unproject_position(skel.global_transform * skel.get_bone_global_pose(a.act.bones["head"]).origin)
		for c in current_scene.screen.get_children():
			if c is Control and not c.is_queued_for_deletion() and c.is_visible_in_tree() and (c is Button or c is Panel):
				check(not c.get_global_rect().has_point(face), "%s: %s's face is behind %s" % [at, key, c.text if c is Button else "the words"])
	check(shown == 5, "%s: %d foxes show" % [at, shown])

## Each button's words fit inside it, and it is on the screen. Returns what the buttons say.
func buttons(at: String) -> Array:
	var words := []
	for b in current_scene.find_children("*", "Button", true, false):
		if b.text == "" or not b.is_visible_in_tree() or b.is_queued_for_deletion():
			continue
		words.append(b.text)
		var w: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		var room: float = b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x
		check(w <= room, "%s: “%s” needs %.0f and has %.0f" % [at, b.text, w, room])
		check(root.get_visible_rect().encloses(b.get_global_rect()), "%s: “%s” is off the screen" % [at, b.text])
	return words

func _initialize() -> void:
	State.save_path = "user://campaign_title_fit.cfg"
	_run.call_deferred()
func _run() -> void:
	for saved in [false, true]:
		State.erase()
		if saved:
			State.new(State.fresh("vig")).save()
		for size in SIZES:
			root.size = size
			await process_frame
			change_scene_to_file("res://campaign/campaign.tscn")
			await create_timer(1.0).timeout
			var at := "%dx%d%s" % [root.size.x, root.size.y, ", with a run saved" if saved else ""]
			check(root.size == size, "the window is %s, not %s" % [at, size])
			var words := buttons(at)
			whole(at)
			check(("CONTINUE" in words) == saved and "PROLOGUE: THE MORNING" in words, "%s: the buttons are %s" % [at, str(words)])
	for size in [Vector2i(844, 390), Vector2i(390, 844)]:
		root.size = size
		await create_timer(0.6).timeout
		whole("turned to %dx%d" % [size.x, size.y])
		check(buttons("turned to %dx%d" % [size.x, size.y]).size() == 3, "turned to %dx%d: a button is missing" % [size.x, size.y])
	print("CAMPAIGN TITLE FIT PASS" if fails == 0 else "CAMPAIGN TITLE FIT FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
