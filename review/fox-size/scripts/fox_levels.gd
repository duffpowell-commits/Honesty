extends SceneTree
# Copy to project/tests/ to run; see README.md next door.
# <out dir> <level shots 0|1>: forced detail levels close up, and what the game itself picks at each distance.
const Arena = preload("res://campaign/arena.gd")
func _initialize(): _r.call_deferred()
func copies(m: MeshInstance3D) -> Array:
	var mesh: ArrayMesh = m.mesh
	var full := mesh.surface_get_arrays(0)
	var shapes := mesh.surface_get_blend_shape_arrays(0)
	var out := [{mesh = mesh, tris = full[Mesh.ARRAY_INDEX].size() / 3, edge = 0.0}]
	for lod in RenderingServer.mesh_get_surface(mesh.get_rid(), 0).lods:
		var raw: PackedByteArray = lod.index_data
		var step := 2 if full[Mesh.ARRAY_VERTEX].size() <= 65536 else 4
		var ix := PackedInt32Array()
		for at in range(0, raw.size(), step): ix.append(raw.decode_u16(at) if step == 2 else raw.decode_u32(at))
		var a := full.duplicate(); a[Mesh.ARRAY_INDEX] = ix
		var n := ArrayMesh.new(); n.blend_shape_mode = mesh.blend_shape_mode
		for k in mesh.get_blend_shape_count(): n.add_blend_shape(mesh.get_blend_shape_name(k))
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes)
		n.surface_set_material(0, mesh.surface_get_material(0))
		n.custom_aabb = mesh.get_aabb()
		out.append({mesh = n, tris = ix.size() / 3, edge = lod.edge_length})
	return out
func _r():
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]; DirAccess.make_dir_recursive_absolute(out)
	var a = Arena.new(); root.add_child(a); a.set_process(false); await process_frame
	for id in ["vig","blitzo","torque","claude","draper"]: a.add_fox(id, Vector3.ZERO, 0.0)
	for n in a.find_children("*","VisualInstance3D",true,false):
		if n is GeometryInstance3D and not a.actors.values().any(func(x): return x.root.is_ancestor_of(n)): n.visible = false
	for n in a.find_children("*","WorldEnvironment",true,false): n.free()
	var we = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45,0.5,0.55); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; we.environment = e; root.add_child(we)
	var cam: Camera3D = a.cam; cam.keep_aspect = Camera3D.KEEP_HEIGHT; cam.fov = 50
	for id in a.actors:
		for k in a.actors: a.actors[k].root.visible = k == id
		var x = a.actors[id]; x.mover.carried = 0.94
		for k in 9: x.mover.step(1.0/30.0); x.act.apply(1.0/30.0)
		var parts = x.root.find_children("*","MeshInstance3D",true,false).filter(func(m): return m.skin != null)
		var sets = parts.map(copies)
		var most := 0
		for i in parts.size():
			most = maxi(most, sets[i].size())
			print("LEVELS %s %s: %s" % [id, parts[i].name, " ".join(sets[i].map(func(c): return "%d@%.4f" % [c.tris, c.edge]))])
		for d in [1.6, 2.2, 3.0, 3.4, 4.5, 6.0, 8.0, 10.0, 12.0, 16.0, 20.0, 26.0, 34.0]:
			cam.position = Vector3(sin(0.6) * d, 1.3, cos(0.6) * d); cam.look_at(Vector3(0, 0.95, 0))
			await process_frame; await RenderingServer.frame_post_draw
			await process_frame; await RenderingServer.frame_post_draw
			print("DRAWN %s %.1f m %d" % [id, d, RenderingServer.viewport_get_render_info(root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		if args[1] == "1":
			cam.position = Vector3(sin(0.6) * 2.7, 1.2, cos(0.6) * 2.7); cam.look_at(Vector3(0, 0.92, 0))
			for l in most:
				var tris := 0
				for i in parts.size():
					var c = sets[i][mini(l, sets[i].size() - 1)]
					parts[i].mesh = c.mesh; parts[i].lod_bias = 1000.0; tris += c.tris
				await process_frame; await RenderingServer.frame_post_draw
				await process_frame; await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_L%d.png" % [out, id, l])
				print("SHOT %s L%d %d" % [id, l, tris])
	print("DONE"); quit()
