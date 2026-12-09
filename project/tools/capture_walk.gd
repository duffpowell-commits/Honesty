extends SceneTree
## Renders the walk test at a fixed 30 fps into PNG frames (needs a display: xvfb-run, opengl3).
##   godot --path . --rendering-driver opengl3 --resolution 960x540 --script res://tools/capture_walk.gd -- OUT_DIR [focus]
## focus = vig|blitzo|torque|claude follows one fox up close from the side.
var stage: Node3D
var out := "/tmp/walk_frames"
var focus := ""
var n := 0
var cam: Camera3D

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: focus = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	stage = load("res://fox_walk/walk_test.tscn").instantiate()
	stage.auto_drive = false
	get_root().add_child(stage)
	if focus != "":
		cam = Camera3D.new()
		stage.add_child(cam)
		cam.fov = 30.0
		cam.current = true
	RenderingServer.frame_post_draw.connect(_grab)

func _grab() -> void:
	if n > 0:
		get_root().get_texture().get_image().save_png("%s/f%04d.png" % [out, n])
	n += 1
	if stage.finished() or n > 900:
		print("frames ", n - 1, " finished ", stage.finished())
		quit()
		return
	stage.step(1.0 / 30.0)
	if cam:
		cam.make_current()
		var m: Node3D = stage.movers[["vig", "blitzo", "torque", "claude"].find(focus)]
		for other in stage.movers:
			other.visible = other == m
		cam.position = m.position + Vector3(4.6, 1.3, 0.9)
		cam.look_at(m.position + Vector3(0, 1.0, 0))
