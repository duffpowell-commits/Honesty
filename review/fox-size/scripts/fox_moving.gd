extends SceneTree
# Copy to project/tests/ to run; see README.md next door.
# <out dir>: the crew moving on the game's own camera: walking in to a fight, then talking in close-up.
const Arena = preload("res://campaign/arena.gd")
var a; var out := ""
func _initialize(): _r.call_deferred()
func step(n: int):
	for i in n: await process_frame
func snap(name: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	var far := []
	for k in a.actors: if a.actors[k].root.visible: far.append("%s %.1f" % [k, a.cam.global_position.distance_to(a.chest(k))])
	print("SNAP %s  %s" % [name, "  ".join(far)])
func _r():
	out = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(out)
	a = Arena.new(); root.add_child(a); await process_frame
	a.go_studio(); await step(5)
	for take in 2:
		var crew: Array = [["vig","blitzo","torque","claude"],["draper","blitzo","torque","vig"]][take]
		a.hide_foxes()
		for i in 4:
			var at: Vector3 = Arena.RING_SPOTS[i]; var to: Vector3 = Arena.FIGHT - at
			a.add_fox(crew[i], at, atan2(to.x, to.z))
		a.shot_wide(0.0); a.close_in(crew, 1.0)
		for f in 6: await step(5); await snap("walk%d_%d" % [take, f])
		await step(30)
	a.hide_foxes()
	for id in ["vig","blitzo","torque","claude","draper"]:
		a.hide_foxes(); a.add_fox(id, Vector3(0, 0, 1.5), 0.0); a.shot_face(id, 0.0); await step(20)
		var parts: Array = a.actors[id].root.find_children("*","MeshInstance3D",true,false).filter(func(m): return m.skin != null)
		var jaw := [0.0]
		var hold := func():
			for m in parts:
				for n in ["jaw_open", "blink"]:
					var b: int = m.find_blend_shape_by_name(n)
					if b >= 0: m.set_blend_shape_value(b, jaw[0] if n == "jaw_open" else maxf(0.0, jaw[0] * 2.0 - 1.0))
		RenderingServer.frame_pre_draw.connect(hold)
		a.pose(id, "shrug")
		for f in 5:
			await step(5); jaw[0] = [0.25, 0.6, 1.0, 0.6, 0.0][f]; await step(1); await snap("talk_%s_%d" % [id, f])
		RenderingServer.frame_pre_draw.disconnect(hold)
	print("DONE"); quit()
