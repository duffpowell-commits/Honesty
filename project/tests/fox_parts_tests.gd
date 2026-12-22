extends SceneTree
## The hand-built foxes stay small in the download, with every shape they had. Godot stores each shape key for every
## point of the mesh it is on, so the shapes belong on the face and the paws alone (tools/rig/split_shapes.py), and
## the pictures are stored lossy. Where the parts meet, every simplified copy that could be on screen keeps the same edge,
## so no crack opens on a fox further off. Before that each fox took 21 to 24 MB; now it's about 5.
##   godot --headless --path project --script res://tests/fox_parts_tests.gd
## Last line: FOX PARTS PASS or FOX PARTS FAIL.

const FACE := ["blink", "bare", "brow_down", "brow_sad", "brow_up", "frown", "jaw_open", "smile", "snarl", "tongue_out"]
const PAWS := ["open_l", "open_r", "point_l", "point_r"]
const MOST := 6.0              # MB a fox may take: model and pictures, as they ship
const FAR := 0.16
var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func _key(v: Vector3) -> Vector3i:
	return Vector3i((v * 50000.0).round())

## Godot simplifies each part by itself. `edge_length` is about how far a copy strays, in metres, and it is used once that is
## a pixel: the copies past FAR are for a fox a dozen pixels high.
func _cuts(id: String, fox: Node) -> void:
	var parts := {}
	for m in fox.find_children("*", "MeshInstance3D", true, false):
		parts[str(m.name)] = m
	var gone := 0
	var copies := 0
	for other in [id + "_face", id + "_paws"]:
		if not parts.has(id) or not parts.has(other):
			check(false, "%s has a mesh called %s" % [id, other])
			return
		var body := {}
		for v in parts[id].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			body[_key(v)] = true
		var cut := {}
		for v in parts[other].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if body.has(_key(v)):
				cut[_key(v)] = true
		check(cut.size() > 20, "%s and the body meet at %d points" % [other, cut.size()])
		for side in [id, other]:
			var points: PackedVector3Array = parts[side].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for lod in RenderingServer.mesh_get_surface(parts[side].mesh.get_rid(), 0).lods:
				if lod.edge_length > FAR:
					continue
				copies += 1
				var there := {}
				var raw: PackedByteArray = lod.index_data
				var step := 2 if points.size() <= 65536 else 4
				for at in range(0, raw.size(), step):
					there[_key(points[raw.decode_u16(at) if step == 2 else raw.decode_u32(at)])] = true
				gone += cut.keys().filter(func(k): return not there.has(k)).size()
	check(gone == 0 and copies > 0, "%s's parts still meet in all %d simplified copies%s" % [id, copies, "" if gone == 0 else ", but %d points of the cut are missing" % gone])

func _initialize() -> void:
	for id in ["vig", "blitzo", "torque", "claude", "draper"]:
		var fox: Node = load("res://cast/hand/%s.glb" % id).instantiate()
		var has := {}
		var copied := 0
		for m in fox.find_children("*", "MeshInstance3D", true, false):
			var points: int = m.mesh.surface_get_array_len(0)
			for k in m.mesh.get_blend_shape_count():
				has[str(m.mesh.get_blend_shape_name(k))] = m.name
				copied = maxi(copied, points)
		var lost := (FACE + PAWS).filter(func(s): return not has.has(s))
		check(lost.is_empty(), "%s has every face and paw shape%s" % [id, "" if lost.is_empty() else ", but not " + ", ".join(lost)])
		check(copied < 5000, "%s's shapes are only on his face and paws (%d points at most)" % [id, copied])
		_cuts(id, fox)
		fox.free()
		var size := 0
		for f in ["%s.glb" % id, "%s_%s_rep_col.jpg" % [id, id], "%s_%s_rep_nrm.png" % [id, id]]:
			var cfg := ConfigFile.new()
			cfg.load("res://cast/hand/%s.import" % f)
			size += FileAccess.get_file_as_bytes(cfg.get_value("remap", "path", "")).size()
		check(size > 0 and size < MOST * 1048576.0, "%s takes %.1f MB" % [id, size / 1048576.0])
	print("FOX PARTS PASS" if failed == 0 else "FOX PARTS FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
