extends SceneTree
## Matching close-ups of the four foxes in the real office, for texture A/B checks (load-size work).
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 640x640 --script res://tools/look_foxes.gd -- <out dir>
## Each fox stands on its desk mark in its idle at a fixed time; two shots each: face, and body.
const Stage = preload("res://episode/stage.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var stage := Stage.new()
	root.add_child(stage)
	stage.set_process(false)
	await process_frame
	stage.formation("desk", false)
	for k in 45:
		stage.step(1.0 / 30.0)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.current = true
	for i in 4:
		var m: Node3D = stage.mover(i)
		var body: Vector3 = m.body_position() if m.has_method("body_position") else m.global_position
		var fwd: Vector3 = (m.global_transform.basis * Vector3.BACK).normalized()
		for shot in [["face", 1.6, 0.95, 24.0], ["body", 1.0, 1.9, 40.0]]:
			var aim := body + Vector3(0, shot[1], 0)
			cam.fov = shot[3]
			cam.look_at_from_position(aim + fwd * shot[2] + Vector3(0, 0.05, 0), aim)
			for f in 4:
				await process_frame
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, Stage.NAMES[i], shot[0]])
	print("LOOK FOXES DONE")
	quit()
