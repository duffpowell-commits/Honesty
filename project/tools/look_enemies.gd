extends SceneTree
## Pictures of the enemies in the studio, one at a time, for judging them close up and at phone size.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 480x480 --script res://tools/look_enemies.gd \
##       -- <out dir> <ids, comma separated, or all> [clip@seconds,clip@seconds...] [yaw degrees]
const D = preload("res://campaign/data.gd")
const Arena = preload("res://campaign/arena.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var ids: Array = D.ENEMY.keys() if a[1] == "all" else Array(a[1].split(","))
	var shots: Array = Array(a[2].split(",")) if a.size() > 2 and a[2] != "" else ["idle@0.3"]
	var yaw := deg_to_rad(float(a[3])) if a.size() > 3 else 0.0
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	arena.go_studio(0, D.ARCS[0].accent)
	arena.glow.visible = false
	for id in ids:
		arena.clear_enemies()
		var e: Dictionary = arena.add_enemy("e", id, Vector3(0, 0, -2.2), yaw)
		var h: float = e.height
		var r := maxf(h, 1.5)
		arena.frame(Vector3(r * 0.25, h * 0.62 + 0.25, -2.2 + r * 1.75 + 0.5), Vector3(0, h * 0.5, -2.2), 0.0, 46)
		for s in shots:
			var clip: String = s.get_slice("@", 0)
			var at := float(s.get_slice("@", 1))
			if e.has("rig") and e.rig != null:
				e.rig.hold(clip, at)
			for f in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s_%s.png" % [a[0], id, clip, str(at)])
	quit(0)
