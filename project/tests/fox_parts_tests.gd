extends SceneTree
## The hand-built foxes stay small in the download, with every shape they had. Godot stores each shape key for every
## point of the mesh it is on, so the shapes belong on the face and the paws alone (tools/rig/split_shapes.py), and
## the pictures are stored lossy. Before that each fox took 21 to 24 MB; now it's about 5.
##   godot --headless --path project --script res://tests/fox_parts_tests.gd
## Last line: FOX PARTS PASS or FOX PARTS FAIL.

const FACE := ["blink", "bare", "brow_down", "brow_sad", "brow_up", "frown", "jaw_open", "smile", "snarl", "tongue_out"]
const PAWS := ["open_l", "open_r", "point_l", "point_r"]
const MOST := 6.0              # MB a fox may take: model and pictures, as they ship
var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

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
		fox.free()
		var size := 0
		for f in ["%s.glb" % id, "%s_%s_rep_col.jpg" % [id, id], "%s_%s_rep_nrm.png" % [id, id]]:
			var cfg := ConfigFile.new()
			cfg.load("res://cast/hand/%s.import" % f)
			size += FileAccess.get_file_as_bytes(cfg.get_value("remap", "path", "")).size()
		check(size > 0 and size < MOST * 1048576.0, "%s takes %.1f MB" % [id, size / 1048576.0])
	print("FOX PARTS PASS" if failed == 0 else "FOX PARTS FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
