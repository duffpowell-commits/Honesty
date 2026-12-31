extends RefCounted
## What the cast wears beyond its own model: the studio's exact splash mark as a shoulder patch on
## every fox, and Fable, who is Claude's own model (same face, three eyes, fur, hair, proportions
## and rig) in a dark fitted technical jacket with amber circuitry, cyan trim, a tall collar,
## diagnostic gear and a lit third eye. Also cuts a head off a cast model for the Drift Hydra,
## which is the cast drawn wrong on purpose.

const Kit = preload("res://episode/kit.gd")
const LOGO := preload("res://episode/art/splash_logo.png")
const WRONG := preload("res://episode/art/drift_emblem.png")
const GLOW := preload("res://episode/art/glow.png")
const JACKET := Color("#2a3856")
const PANEL := Color("#2b3447")
const TROUSER := Color("#1d2536")
const AMBER := Color("#ffb432")
const CYAN := Color("#3fe6ff")
const HEAD_BONES := ["head", "jaw", "earL", "earR", "browL", "browR", "eye0", "eye1", "eye2"]

static func mesh_of(fox: Node3D) -> MeshInstance3D:
	return fox.find_children("*", "MeshInstance3D", true, false)[0]

static func skeleton_of(fox: Node3D) -> Skeleton3D:
	return fox.find_children("*", "Skeleton3D", true, false)[0]

static func attach(fox: Node3D, bone: String) -> BoneAttachment3D:
	var skel := skeleton_of(fox)
	var a := BoneAttachment3D.new()
	skel.add_child(a)
	a.bone_name = bone
	return a

## The name of the bone that owns each vertex most.
static func owners(part: MeshInstance3D, arrays: Array) -> PackedStringArray:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / verts.size()
	var out := PackedStringArray()
	out.resize(verts.size())
	for i in verts.size():
		var best := 0
		for k in per:
			if weights[i * per + k] > weights[i * per + best]:
				best = k
		out[i] = str(part.skin.get_bind_name(bones[i * per + best]))
	return out

## The exact studio mark on the upper arm the camera sees (and its twin on the other).
static func patch(fox: Node3D) -> void:
	for side in [-1.0, 1.0]:
		var arm := attach(fox, "armL" if side < 0 else "armR")
		var backing := Kit.box(arm, Vector3(0.012, 0.15, 0.15), Vector3(side * 0.158, -0.13, 0.0), Color("#0c0c0e"))
		var mark := Kit.picture(backing, LOGO, Vector2(0.14, 0.14), Vector3(side * 0.008, 0, 0))
		mark.rotation.y = side * PI / 2

## Builds Fable's version of the Claude mesh and his gear; nothing shows until wear() says so.
## Returns what wear() needs.
static func tailor_fable(fox: Node3D) -> Dictionary:
	var part := mesh_of(fox)
	var plain: ArrayMesh = part.mesh
	var arrays := plain.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var owner := owners(part, arrays)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in colors.size():
		var was := colors[i].to_html(false)
		var bone := owner[i]
		var to = null
		match was:
			"b48c5e": to = JACKET                                    # the tan shirt
			"511109": to = JACKET if bone.begins_with("elbow") else null   # rolled sleeves down; fur stays
			"30150d": to = PANEL                                     # apron bib -> chest plate
			"260f08": to = JACKET                                    # apron skirt
			"2e130b": to = TROUSER if bone.begins_with("thigh") or bone.begins_with("shin") else null
			"b05e18": to = AMBER if bone == "chest" else null         # pocket tools -> diagnostic gear
			"384c52": to = CYAN
			"ba5516": to = CYAN if bone == "eye2" else null           # the third eye lights up
		if bone.begins_with("elbow") and verts[i].y < 0.9:
			to = CYAN                                                 # cuffs
		if to != null:
			colors[i] = (to as Color).srgb_to_linear()
	arrays[Mesh.ARRAY_COLOR] = colors
	var suit := ArrayMesh.new()
	suit.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var gear: Array = []
	var chest := attach(fox, "chest")
	gear.append(chest)
	# Bone space: the chest bone sits at (0, 0.96, 0) of the model.
	for side in [-1.0, 1.0]:
		var wing := Kit.box(chest, Vector3(0.05, 0.26, 0.2), Vector3(side * 0.17, 0.47, -0.02), JACKET)
		wing.rotation_degrees = Vector3(0, 0, side * -24)
		var edge := Kit.box(wing, Vector3(0.056, 0.03, 0.206), Vector3(0, 0.125, 0), CYAN, 1.2)
		edge.name = "edge"
		Kit.box(chest, Vector3(0.016, 0.2, 0.012), Vector3(side * 0.165, 0.2, 0.158), AMBER, 1.4)       # circuit runs
		Kit.box(chest, Vector3(0.06, 0.016, 0.012), Vector3(side * 0.14, 0.1, 0.165), AMBER, 1.4)
		Kit.box(chest, Vector3(0.016, 0.09, 0.012), Vector3(side * 0.112, 0.055, 0.172), AMBER, 1.4)
		Kit.box(chest, Vector3(0.03, 0.03, 0.014), Vector3(side * 0.112, 0.0, 0.176), CYAN, 1.6)           # nodes
	var badge := Kit.box(chest, Vector3(0.1, 0.1, 0.012), Vector3(0.0, 0.3, 0.158), Color("#0c0c0e"))
	Kit.picture(badge, LOGO, Vector2(0.094, 0.094), Vector3(0, 0, 0.008))
	Kit.box(chest, Vector3(0.012, 0.3, 0.012), Vector3(0, 0.14, -0.155), AMBER, 1.4)                       # spine line
	Kit.box(chest, Vector3(0.2, 0.012, 0.012), Vector3(0, 0.3, -0.152), AMBER, 1.4)
	var eye := attach(fox, "eye2")
	gear.append(eye)
	var halo := Kit.picture(eye, GLOW, Vector2(0.34, 0.34), Vector3(0, 0, 0.04), true)
	halo.material_override.albedo_color = CYAN
	halo.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.name = "halo"
	for side in [-1.0, 1.0]:
		var wrist := attach(fox, "elbowL" if side < 0 else "elbowR")
		gear.append(wrist)
		Kit.box(wrist, Vector3(0.19, 0.07, 0.11), Vector3(side * 0.01, -0.07, 0.04), PANEL)               # diagnostic bracer
		Kit.box(wrist, Vector3(0.2, 0.022, 0.05), Vector3(side * 0.01, -0.07, 0.075), CYAN, 1.6)
		var holo := Kit.box(wrist, Vector3(0.008, 0.2, 0.26), Vector3(side * 0.13, 0.02, 0.1), Color(0.25, 0.9, 1.0, 0.42), 1.0)
		holo.name = "holo"
		holo.visible = false
		for bar in 3:
			Kit.box(holo, Vector3(0.012, 0.022, 0.2 - bar * 0.05), Vector3(0, 0.06 - bar * 0.05, -bar * 0.02), AMBER if bar == 1 else CYAN, 1.8)
	for g in gear:
		g.visible = false
	return {"part": part, "plain": plain, "suit": suit, "gear": gear}

## Claude back as Fable, on his fighting rig: the third eye is lit.
static func lit_eye(skel: Skeleton3D) -> Node3D:
	var head := BoneAttachment3D.new()
	skel.add_child(head)
	head.bone_name = "Head"
	var halo := Kit.picture(head, GLOW, Vector2(0.16, 0.16), Vector3(0, 0.185, 0.135), true)
	halo.material_override.albedo_color = CYAN
	halo.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return head

## A fox switched off: his own textures, tinted gray.
static func gray(fox: Node, on: bool) -> void:
	for part: MeshInstance3D in fox.find_children("*", "MeshInstance3D", true, false):
		for k in part.mesh.get_surface_count():
			if not on:
				part.set_surface_override_material(k, null)
				continue
			var mat := part.get_active_material(k)
			if mat is BaseMaterial3D:
				var g: BaseMaterial3D = mat.duplicate()
				g.albedo_color = g.albedo_color * Color(0.5, 0.52, 0.58)
				part.set_surface_override_material(k, g)

static func wear(kit: Dictionary, on: bool) -> void:
	kit.part.mesh = kit.suit if on else kit.plain
	for g in kit.gear:
		g.visible = on

static func holo(kit: Dictionary, on: bool) -> void:
	for g in kit.gear:
		var h: Node3D = g.get_node_or_null("holo")
		if h:
			h.visible = on

## A cast fox's head as its own mesh, pivot at the neck, redrawn wrong: `drift` 0 slit-eyed and
## long-eared, 1 with the eyes in the wrong places, 2 serenely shut-eyed. The colours slide off
## model too.
static func drifted_head(scene: PackedScene, drift: int) -> ArrayMesh:
	var fox: Node3D = scene.instantiate()
	var part := mesh_of(fox)
	var skel := skeleton_of(fox)
	var arrays := part.mesh.surface_get_arrays(0)
	var owner := owners(part, arrays)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var pivot := {}
	for b in HEAD_BONES:
		pivot[b] = skel.get_bone_global_rest(skel.find_bone(b)).origin
	var neck: Vector3 = pivot["head"]
	var remap := {}
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var c2 := PackedColorArray()
	for i in verts.size():
		var bone := owner[i]
		if not bone in HEAD_BONES:
			continue
		var p := verts[i]
		var o: Vector3 = pivot[bone]
		match drift:
			0:
				if bone.begins_with("eye"): p = o + (p - o) * Vector3(1.25, 0.3, 1.0)
				if bone.begins_with("ear"): p = o + (p - o) * Vector3(0.8, 1.7, 1.0)
			1:
				if bone == "eye0": p = o + (p - o) * 1.5 + Vector3(-0.03, -0.1, 0.0)
				if bone == "eye1": p = o + (p - o) * 0.6 + Vector3(0.05, 0.09, 0.0)
				if bone == "eye2": p += Vector3(0.12, 0.02, -0.02)
				if bone == "jaw": p = o + (p - o) * Vector3(1.25, 1.5, 1.15)
			2:
				if bone.begins_with("eye"): p = o + (p - o) * Vector3(1.1, 0.16, 1.0)
				if bone.begins_with("ear"): p = o + (p - o) * 0.55
				if bone.begins_with("brow"): p += Vector3(0, 0.05, 0)
		var col := colors[i].linear_to_srgb()
		var hue := fposmod(col.h + [0.09, 0.55, 0.3][drift], 1.0)
		col = Color.from_hsv(hue, clampf(col.s * [0.75, 0.6, 0.85][drift], 0, 1), clampf(col.v * [1.0, 1.1, 1.05][drift] + 0.03, 0, 1))
		remap[i] = v2.size()
		v2.append(p - neck)
		n2.append(normals[i])
		c2.append(col.srgb_to_linear())
	var i2 := PackedInt32Array()
	for t in range(0, index.size(), 3):
		if remap.has(index[t]) and remap.has(index[t + 1]) and remap.has(index[t + 2]):
			i2.append(remap[index[t]])
			i2.append(remap[index[t + 1]])
			i2.append(remap[index[t + 2]])
	fox.free()
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v2
	out[Mesh.ARRAY_NORMAL] = n2
	out[Mesh.ARRAY_COLOR] = c2
	out[Mesh.ARRAY_INDEX] = i2
	var head := ArrayMesh.new()
	head.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return head
