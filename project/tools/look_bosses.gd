extends SceneTree
## Renders each delivered boss model on its own and prints what it holds (nodes, size, clips).
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 640x640 --script res://tools/look_bosses.gd -- <out folder>
const FILES := ["Drift-Five", "False-Green", "Scope-Creep-70k-768-mobile", "Fable-35k-768-mobile"]
var out := "/tmp"
func _initialize() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()
func _box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#2a2433")
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment.ambient_light_energy = 0.6
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	world.add_child(sun)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	for f in FILES:
		var scene: Node3D = load("res://episode/bosses/%s.glb" % f).instantiate()
		world.add_child(scene)
		await process_frame
		var box := _box(scene)
		var tris := 0
		for m in scene.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count():
				var a: Array = m.mesh.surface_get_arrays(s)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
		print("MODEL %s  size %s  tris %d" % [f, box.size, tris])
		for p in scene.find_children("*", "AnimationPlayer", true, false):
			for clip in p.get_animation_list():
				var an: Animation = p.get_animation(clip)
				var paths := []
				for t in an.get_track_count():
					paths.append("%s(%d)" % [an.track_get_path(t), an.track_get_type(t)])
				print("  clip %s %.2fs loop=%d tracks %s" % [clip, an.length, an.loop_mode, paths])
		var c := box.get_center()
		var r := box.size.length() * 0.75
		for view in [[0.0, "front"], [0.8, "three_quarter"]]:
			cam.position = c + Vector3(sin(view[0]), 0.25, cos(view[0])) * r * 1.4
			cam.look_at(c)
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, f, view[1]])
		scene.queue_free()
		await process_frame
	print("LOOK DONE")
	quit()
