extends SceneTree
## Renders the three Foxboard LOD tiers of each Slop Wars fox (cut-in / gameplay / distant) in-engine,
## at phone size (390x844 portrait), in two framings taken from episode/stage.gd:
##   gameplay = the "battle" shot (eye 6.4 m back, 0.95 m above a 1.2 m look point, fov 38 for 16:9)
##   close    = head and shoulders, 1.15 m from the face, vertical fov 60 on the portrait screen
## Both widen the fov for a portrait screen the way stage._aim() does. Godot's own automatic mesh LODs
## are switched off (mesh_lod_threshold = 0) so each picture shows the file's real triangles.
## Writes res://cast/lod/renders/<fox>_<tier>_<framing>.png and res://cast/lod/renders/counts.json.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/render_fox_lods.gd

const SIZE := Vector2i(390, 844)
const OUT := "res://cast/lod/renders/"
const FOXES := {
	"blitzo": ["res://cast/rigs/Blitzo-35k-KinemIQ-talking.glb", "res://cast/lod/blitzo/Blitzo-gameplay-12k.glb", "res://cast/lod/blitzo/Blitzo-distant-3k.glb"],
	"claude": ["res://cast/rigs/Claude-35k-KinemIQ-talking.glb", "res://cast/lod/claude/Claude-gameplay-12k.glb", "res://cast/lod/claude/Claude-distant-3k.glb"],
	"torque": ["res://cast/rigs/Torque-35k-KinemIQ-talking.glb", "res://cast/lod/torque/Torque-gameplay-12k.glb", "res://cast/lod/torque/Torque-distant-3k.glb"],
	"vig": ["res://cast/vig_rig/vig_rig_lidfix.glb", "res://cast/lod/vig/Vig-gameplay-12k.glb", "res://cast/lod/vig/Vig-distant-3k.glb"],
}
const TIERS := ["cutin", "gameplay", "distant"]
const FLEX := {"upperarm_l": Vector3(0, 0, 65), "upperarm_r": Vector3(0, 0, -65), "lowerarm_l": Vector3(0, -85, 0),
	"lowerarm_r": Vector3(0, 85, 0), "thigh_l": Vector3(-55, 0, 0), "calf_l": Vector3(80, 0, 0), "spine_02": Vector3(18, 0, 0),
	"neck_01": Vector3(0, 30, 0), "ear_l": Vector3(25, 0, 0), "tail_01": Vector3(0, 40, 0), "tail_02": Vector3(0, 30, 0)}
const POSE_TIME := 1.1   # seconds into the talking idle: arms and head off their rest pose

var vp: SubViewport
var cam: Camera3D

func _initialize() -> void:
	_run()

func portrait_fov(base: float) -> float:
	var aspect := float(SIZE.x) / SIZE.y
	return clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(base) / 2.0) * 1.7 / aspect)), 10.0, 100.0)

func count(node: Node, info: Dictionary) -> void:
	if node is MeshInstance3D and node.visible and node.mesh:
		var m: Mesh = node.mesh
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			info.tris += (idx.size() if idx.size() > 0 else verts.size()) / 3
			var bones = a[Mesh.ARRAY_BONES]
			if bones != null and verts.size() > 0:
				info.max_influences = maxi(info.max_influences, bones.size() / verts.size())
	if node is Skeleton3D:
		info.bones = node.get_bone_count()
		var names := []
		for b in node.get_bone_count():
			names.append(node.get_bone_name(b))
		info.bone_names = ",".join(names)
		var rests := []
		for b in node.get_bone_count():
			var r: Transform3D = node.get_bone_rest(b)
			rests.append([r.origin.x, r.origin.y, r.origin.z, r.basis.x.x, r.basis.x.y, r.basis.x.z, r.basis.y.x, r.basis.y.y, r.basis.y.z, r.basis.z.x, r.basis.z.y, r.basis.z.z])
		info.rests = rests
	for c in node.get_children():
		count(c, info)

func find_type(node: Node, cls: String) -> Node:
	if node.is_class(cls):
		return node
	for c in node.get_children():
		var f := find_type(c, cls)
		if f:
			return f
	return null

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	vp = SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.mesh_lod_threshold = 0.0
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#6b6f76")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c9ccd2")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.15
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, 200, 0)
	fill.light_energy = 0.35
	vp.add_child(fill)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#8a8d93")
	floor.material_override = fm
	vp.add_child(floor)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	vp.add_child(cam)
	var report := {}
	var only := OS.get_environment("FOX_ONLY")   # render one fox while iterating
	for fox in FOXES:
		if only != "" and fox != only:
			continue
		report[fox] = {}
		for t in 3:
			var path: String = FOXES[fox][t]
			var scene: Node3D = (load(path) as PackedScene).instantiate()
			vp.add_child(scene)
			var info := {"tris": 0, "bones": 0, "max_influences": 0, "bone_names": "", "path": path,
				"bytes": FileAccess.get_file_as_bytes(path).size()}
			count(scene, info)
			var player: AnimationPlayer = find_type(scene, "AnimationPlayer")
			var clip := ""
			if player:
				for a in player.get_animation_list():
					if "talking" in a:
						clip = a
				if clip == "":
					clip = player.get_animation_list()[0]
				player.play(clip)
				player.seek(POSE_TIME, true)
				player.pause()
			info.clip = clip
			report[fox][TIERS[t]] = info
			await process_frame
			var bottom := INF
			for mi in scene.find_children("*", "MeshInstance3D", true, false):
				bottom = minf(bottom, (mi as MeshInstance3D).get_aabb().position.y)
			scene.position.y = -bottom   # paws on the floor, as rig_mover does
			await process_frame
			var skel: Skeleton3D = find_type(scene, "Skeleton3D")
			var head := Vector3(0, 1.55, 0)
			var hb := skel.find_bone("Head") if skel else -1
			if hb >= 0:
				head = (skel.global_transform * skel.get_bone_global_pose(hb)).origin
			var face := head - Vector3(0, 0.12, 0)
			# gameplay: the battle shot
			cam.fov = portrait_fov(38.0)
			cam.look_at_from_position(Vector3(0, 2.15, 6.4), Vector3(0, 1.2, 0))
			await _shot("%s_%s_gameplay" % [fox, TIERS[t]])
			# close: head and shoulders filling the phone's width (vertical fov 60 on the portrait screen)
			cam.fov = 60.0
			var aim := face - Vector3(0, 0.18, 0)
			cam.look_at_from_position(aim + Vector3(0.4, 0.1, 1.5), aim)
			await _shot("%s_%s_close" % [fox, TIERS[t]])
			# flex: one fixed stress pose (same for every tier) that bends shoulders, elbows, hips, knees,
			# spine, neck, ears and tail well past the idle, to show skinning at each tier
			if player:
				player.stop()
			if skel:
				for bn in FLEX:
					var bi := skel.find_bone(bn)
					if bi >= 0:
						var e: Vector3 = FLEX[bn]
						skel.set_bone_pose_rotation(bi, skel.get_bone_rest(bi).basis.get_rotation_quaternion() * Quaternion.from_euler(e * PI / 180.0))
			cam.fov = 50.0
			cam.look_at_from_position(Vector3(1.1, 1.5, 2.9), Vector3(0, 0.85 + 0.0, 0))
			await _shot("%s_%s_flex" % [fox, TIERS[t]])
			scene.queue_free()
			await process_frame
	var f := FileAccess.open(OUT + "counts.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "  "))
	f.close()
	print("FOX LOD RENDER DONE")
	quit()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(OUT + name + ".png")
