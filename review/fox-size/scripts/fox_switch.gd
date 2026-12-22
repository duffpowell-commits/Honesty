extends SceneTree
# Copy to project/tests/ to run; see README.md next door.
# <out dir> <0|1>: the crew walking in and the fight camera going round them, every frame. 1 holds every fox at full detail.
const Arena = preload("res://campaign/arena.gd")
var a; var out := ""; var n := 0; var far := 0.0
func _initialize(): _r.call_deferred()
func roll(frames: int, shot: String):
	for i in frames:
		await process_frame; await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%04d.png" % [out, n])
		var d := []
		for k in a.actors: if a.actors[k].root.visible: d.append("%s %.2f" % [k, a.cam.global_position.distance_to(a.chest(k))]); far = maxf(far, a.cam.global_position.distance_to(a.chest(k)))
		print("FRAME %04d %s  fov %.1f  triangles %d  metres: %s" % [n, shot, a.cam.fov, RenderingServer.viewport_get_render_info(root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), "  ".join(d)])
		n += 1
func _r():
	var args := OS.get_cmdline_user_args(); out = args[0]; DirAccess.make_dir_recursive_absolute(out)
	a = Arena.new(); root.add_child(a); await process_frame
	a.go_studio()
	for i in 5: await process_frame
	for crew in [["vig","blitzo","torque","claude"],["blitzo","draper","claude","vig"]]:
		a.hide_foxes()
		for i in 4:
			var at: Vector3 = Arena.RING_SPOTS[i]; var to: Vector3 = Arena.FIGHT - at
			a.add_fox(crew[i], at, atan2(to.x, to.z))
		if args[1] == "1":
			for m in a.find_children("*","MeshInstance3D",true,false): if m.skin != null: m.lod_bias = 1000.0
		a.shot_wide(0.0); a.close_in(crew, 1.0); await roll(36, "walk in")
		for k in crew: a.shot_turn(k); await roll(18, "turn " + k)
		for k in [crew[1], crew[2]]: a.shot_face(k); await roll(18, "in on " + k); a.shot_wide(0.6); await roll(20, "back out")
	print("FURTHEST %.2f m" % far); print("DONE"); quit()
