extends SceneTree
## Poses the rigged Fable with the cast's acting poses and renders each, front and side.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 512x512 --script res://tools/look_fable_rig.gd -- <out folder>
const Acting = preload("res://episode/acting.gd")
const POSES := ["", "arms_up", "check_hands", "stumble", "hero", "point", "walk"]
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#2a2433")
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.7
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	world.add_child(sun)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var fable: Node3D = load("res://episode/bosses/fable_rigged.glb").instantiate()
	world.add_child(fable)
	var skel: Skeleton3D = fable.find_children("*", "Skeleton3D", true, false)[0]
	var bad := 0
	for b in skel.get_bone_count():
		if not skel.get_bone_rest(b).basis.is_equal_approx(Basis()):
			bad += 1
	print("FABLE RIG bones %d, rotated rests %d" % [skel.get_bone_count(), bad])
	for pose in POSES:
		skel.reset_bone_poses()
		var p: Dictionary = Acting.POSES.get(pose, {})
		if pose == "walk":
			p = {"thighL": [-30, 0, 0], "shinL": [40, 0, 0], "thighR": [25, 0, 0], "armL": [20, 0, 0], "armR": [-20, 0, 0]}
		for bone in p:
			var b := skel.find_bone(bone)
			if b >= 0:
				var v: Array = p[bone]
				skel.set_bone_pose_rotation(b, Quaternion.from_euler(Vector3(v[0], v[1], v[2]) * (PI / 180.0)))
		for view in [[0.0, "front"], [PI / 2, "side"]]:
			cam.position = Vector3(sin(view[0]), 0.45, cos(view[0])) * 2.3 + Vector3(0, 0.9, 0)
			cam.look_at(Vector3(0, 0.95, 0))
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png("%s/fable_%s_%s.png" % [out, pose if pose != "" else "rest", view[1]])
	print("FABLE LOOK DONE")
	quit()
