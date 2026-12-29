extends SceneTree
## Films the crew moving, side by side, for a before-and-after: one picture a frame, for ffmpeg.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 1280x480 --fixed-fps 30 \
##     --script res://tools/look_motion.gd -- <folder> <tails|faces|attack|cast|hit|win|walk|foe:id> [seconds]
const Arena = preload("res://campaign/arena.gd")
const CREW := ["vig", "blitzo", "torque", "claude", "draper"]
var arena: Node3D
var left := 6.0
var going := false
var folder := ""
var n := 0

func _initialize() -> void:
	arena = Arena.new()
	root.add_child(arena)
	_run.call_deferred()

func _process(delta: float) -> bool:
	if going:
		left -= delta
		root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [folder, n], 0.92)
		n += 1
	return left <= 0.0

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	folder = a[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_size = root.size
	var what: String = a[1]
	if a.size() > 2: left = float(a[2])
	await process_frame
	if what.begins_with("foe:"):
		arena.add_enemy("e", what.trim_prefix("foe:"), Vector3.ZERO)
		arena.frame(Vector3(0, 1.6, 4.6), Vector3(0, 1.0, 0), 0.0, 48)
		going = true
		while true:
			for c in ["idle", "attack", "cast", "hit"]:
				arena.actors.e.rig.act(c)
				await create_timer(2.2 if c == "idle" else 1.5).timeout
	var behind := what == "tails"
	for k in CREW.size():
		arena.add_fox(CREW[k], Vector3((k - 2) * 1.35, 0, 1.0), PI if behind else 0.0)
	arena.frame(Vector3(0, 1.5, 6.6), Vector3(0, 0.95, 1.0), 0.0, 62)
	if what in ["attack", "cast", "hit"]:
		arena.hide_foxes()
		for k in CREW.size():
			var x := (k - 2) * 2.2
			arena.add_fox(CREW[k], Vector3(x, 0, 2.0), PI * 0.5 + PI)
			arena.actors[CREW[k]].root.visible = true
			arena.add_enemy("e%d" % k, "tick", Vector3(x - 1.5, 0, 2.0), PI * 0.5)
		arena.frame(Vector3(-0.7, 1.7, 9.6), Vector3(-0.7, 0.9, 2.0), 0.0, 62)
	if what == "faces":
		arena.hide_foxes()
		for k in CREW.size():
			arena.add_fox(CREW[k], Vector3((k - 2) * 0.72, 0, 1.0), 0.0)
			arena.actors[CREW[k]].root.visible = true
		arena.frame(Vector3(0, 1.62, 3.5), Vector3(0, 1.5, 1.0), 0.0, 62)
	for k in 40: await process_frame
	going = true
	while true:
		for k in CREW.size():
			match what:
				"attack": arena.lunge(CREW[k], "e%d" % k)
				"cast": arena.cast(CREW[k], Color("#f2bf73"))
				"hit": arena.flinch(CREW[k], Color("#ff5a4a"), true, "e%d" % k)
				"win": arena.pose(CREW[k], "hero", "happy")
				"faces":
					arena.actors[CREW[k]].act.mood(["", "happy", "angry", "smug", "worried"][k])
					arena.actors[CREW[k]].act.line("Nobody checked the light, so I checked the light.", 2.4)
				"walk": arena.stroll(CREW[k], arena.actors[CREW[k]].home + Vector3(0, 0, 1.2), 0.0, 1.6)
		await create_timer(3.0).timeout
		if what == "walk":
			for k in CREW.size(): arena.place(CREW[k], Vector3((k - 2) * 1.35, 0, 1.0), 0.0)
