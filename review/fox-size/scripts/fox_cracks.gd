extends SceneTree
# holes.gd -- <out>: each fox walking and blinking against flat magenta, from 8 sides at 6 distances. Background showing inside him would be a crack.
const Arena = preload("res://campaign/arena.gd")
func _initialize(): _r.call_deferred()
func _r():
	var out = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(out)
	var a = Arena.new(); root.add_child(a); a.set_process(false); await process_frame
	for id in ["vig","blitzo","torque","claude","draper"]: a.add_fox(id, Vector3.ZERO, 0.0)
	for n in a.find_children("*","VisualInstance3D",true,false):
		if n is GeometryInstance3D and not a.actors.values().any(func(x): return x.root.is_ancestor_of(n)): n.visible = false
	for n in a.find_children("*","WorldEnvironment",true,false): n.free()
	var we = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(1,0,1); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; we.environment = e; root.add_child(we)
	var cam: Camera3D = a.cam; cam.keep_aspect = Camera3D.KEEP_HEIGHT; cam.fov = 40
	for id in a.actors:
		for k in a.actors: a.actors[k].root.visible = k == id
		var x = a.actors[id]; x.mover.carried = 0.94
		var parts = x.root.find_children("*","MeshInstance3D",true,false).filter(func(m): return m.skin != null)
		for d in 6:
			var far = [2.2, 4.0, 7.0, 12.0, 20.0, 34.0][d]
			for s in 8:
				for k in 5: x.mover.step(1.0/30.0); x.act.apply(1.0/30.0)
				for m in parts: for n in ["blink","jaw_open"]: 
					var b = m.find_blend_shape_by_name(n)
					if b >= 0: m.set_blend_shape_value(b, float((s + (1 if n == "blink" else 0)) % 2))
				var ang = TAU * s / 8.0 + 0.2
				cam.position = Vector3(sin(ang) * far, 1.3, cos(ang) * far); cam.look_at(Vector3(0, 1.0, 0))
				await process_frame; await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%d_%d.png" % [out, id, d, s])
	print("DONE"); quit()
