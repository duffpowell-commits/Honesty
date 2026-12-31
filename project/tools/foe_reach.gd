extends SceneTree
## How far in front of itself each enemy's two blows get, at the moment they land: arena.gd stops it just short enough to
## touch whoever it is hitting. Writes foes/reach.gd (metres, for a model of its own size; Foe multiplies by its scale).
##   godot --headless --path . --script res://tools/foe_reach.gd
const Table = preload("res://foes/table.gd")
const Foe = preload("res://campaign/foe.gd")
const Moves = preload("res://foes/moves.gd")
const LOW := 0.45              # what counts is what would meet a fox: between his knees and his ears, in front of him
const HIGH := 1.65
const WIDE := 0.42

func _initialize() -> void:
	_run.call_deferred()

## The foremost point of the skin as it is posed now, in the enemy's own space.
## With `as_big`, as it would be at that scale: several come in smaller when they share the ring.
static func foremost(foe: Node3D, as_big := 0.0) -> float:
	var best := 0.0
	for part: MeshInstance3D in foe.find_children("*", "MeshInstance3D", true, false):
		var bones: Skeleton3D = part.get_node(part.skeleton)
		var to: Array = []
		for b in part.skin.get_bind_count():
			var at := part.skin.get_bind_bone(b)
			if at < 0:
				at = bones.find_bone(part.skin.get_bind_name(b))
			to.append(bones.get_bone_global_pose(at) * part.skin.get_bind_pose(b))
		var out: Transform3D = foe.global_transform.affine_inverse() * bones.global_transform
		var data := part.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var per: int = data[Mesh.ARRAY_BONES].size() / verts.size()
		for v in range(0, verts.size(), 3):
			var p := Vector3.ZERO
			for k in per:
				var w: float = data[Mesh.ARRAY_WEIGHTS][v * per + k]
				if w > 0.0:
					p += to[data[Mesh.ARRAY_BONES][v * per + k]] * verts[v] * w
			p = out * p
			if as_big > 0.0:
				p *= as_big / foe.k
			if p.y > LOW and p.y < HIGH and absf(p.x) < WIDE:
				best = maxf(best, p.z)
	return best

func _run() -> void:
	var out := "extends RefCounted\n## Written by tools/foe_reach.gd: how far in front each enemy's blows get as they land, [its first, its second].\nconst REACH := {\n"
	for id in Table.FOES:
		var foe := Foe.new()
		root.add_child(foe)
		foe.setup(id)
		var two := []
		for clip in ["attack", "heavy"]:
			foe.hold(foe.called(clip), Moves.LANDS)
			await process_frame
			two.append(snappedf([0.8, 1.0, 1.25].map(func(k): return foremost(foe, k) / k).min(), 0.01))
		out += '\t"%s": [%.2f, %.2f],\n' % [id, two[0], two[1]]
		print(id, " ", two, " girth ", snappedf(foe.girth / foe.k, 0.01))
		foe.free()
	var f := FileAccess.open("res://foes/reach.gd", FileAccess.WRITE)
	f.store_string(out + "}\n")
	f.close()
	quit()
