extends Node3D
## One enemy: a skinned mesh, one baked picture and its clips, all built from code by tools/foes (see foes/README.md).
## The arena still moves the whole actor (lunges, knock-backs); this plays what the body does about it.
##
## Every enemy has the same six clips. "attack" lands at 0.34 s and "cast" at 0.38 s, when the arena's hits do;
## "down" ends lying down and stays there until rise(); "ko" ends in pieces, then the arena takes it away.

const Table = preload("res://foes/table.gd")
const LOOK = preload("res://foes/foe.gdshader")
const CLIPS := ["idle", "attack", "cast", "hit", "down", "ko"]
## The small ones are bigger than life by this much: an enemy has to be nameable on a phone held upright.
const SIZE := 1.25
var k := SIZE                  # what this one is scaled by
var height := 1.4
var face := 1.2                # how high the eyes are: where a close-up looks
var girth := 0.5               # half of how wide it stands
var player: AnimationPlayer
var down := false
var gone := false
var still := false             # reduced motion: no idle, the rest pose instead; moves still play

static func has(id: String) -> bool:
	return Table.FOES.has(id)

## `room` is the most it may take up, half its width and its height: a big one comes in smaller when three share the ring.
func setup(id: String, phase := 0.0, room := Vector2.INF) -> void:
	var f: Dictionary = Table.FOES[id]
	var scene: Node3D = load("res://foes/%s.glb" % id).instantiate()
	add_child(scene)
	var parts := scene.find_children("*", "MeshInstance3D", true, false)
	var box: AABB = parts.map(func(p): return p.get_aabb()).reduce(func(a, b): return a.merge(b))
	var half := maxf(box.size.x, box.size.z) / 2.0
	k = minf(f.get("tall", f.h * SIZE) / f.h, minf(room.x / half, room.y / f.h))
	height = f.h * k
	face = f.face * k
	girth = half * k
	scene.scale = Vector3.ONE * k
	for part in parts:
		var m := ShaderMaterial.new()
		m.shader = LOOK
		m.set_shader_parameter("paint", load("res://foes/%s.webp" % id))
		if part.name == "whole":             # the same fox as the crew's, gone cold
			m.set_shader_parameter("paint", load(f.whole))
			m.set_shader_parameter("tint", Color(0.78, 0.9, 1.0))
			m.set_shader_parameter("lift", 2.0)                       # his coat is the brown of the room: open it up
			m.set_shader_parameter("edge_light", Color("#7fe9ff"))    # and light him in his own cold colour
			m.set_shader_parameter("edge", 1.5)
		part.material_override = m
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = height      # a lunge or a fall reaches past the resting box
	player = scene.find_children("*", "AnimationPlayer", true, false)[0]
	player.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	player.animation_finished.connect(_finished)
	player.play("idle")
	player.seek(fposmod(phase, player.get_animation("idle").length), true)

## The same enemy at another height: the prologue stands them on trays and beside boards.
func stand(tall: float) -> void:
	scale = Vector3.ONE * tall / height

## The part of the skin that one bone carries, as a mesh of its own round that bone (the Hydra's loose copies).
func cutting(bone: String) -> ArrayMesh:
	var skin: MeshInstance3D = find_children("body", "MeshInstance3D", true, false)[0]
	var bones: Skeleton3D = skin.get_node(skin.skeleton)
	var b := bones.find_bone(bone)
	var from: Transform3D = bones.get_bone_global_rest(b).affine_inverse()
	var data := skin.mesh.surface_get_arrays(0)
	var per: int = data[Mesh.ARRAY_BONES].size() / data[Mesh.ARRAY_VERTEX].size()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ix: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	for t in range(0, ix.size(), 3):
		if [0, 1, 2].all(func(k): return data[Mesh.ARRAY_WEIGHTS][ix[t + k] * per] > 0.9 and skin.skin.get_bind_name(data[Mesh.ARRAY_BONES][ix[t + k] * per]) == bone):
			for k in 3:
				var v := ix[t + k]
				tool.set_normal(from.basis * data[Mesh.ARRAY_NORMAL][v])
				tool.set_uv(data[Mesh.ARRAY_TEX_UV][v])
				tool.set_color(data[Mesh.ARRAY_COLOR][v])
				tool.add_vertex(from * data[Mesh.ARRAY_VERTEX][v])
	return tool.commit()

## Plays a move over whatever it was doing. A downed enemy only stirs: it doesn't get up to flinch.
func act(clip: String) -> void:
	if gone or (down and clip in ["hit", "attack", "cast"]):
		return
	if clip == "down":
		down = true
	elif clip == "ko":
		gone = true
	player.speed_scale = 1.0
	player.stop(true)
	player.play(clip, 0.06)

func rise() -> void:
	down = false
	_rest(0.35)

func _finished(clip: StringName) -> void:
	if not down and not gone and clip != &"idle":
		_rest(0.2)

func _rest(blend: float) -> void:
	player.play("idle", blend)
	player.speed_scale = 1.0

func _process(_delta: float) -> void:
	# Reduced motion: hold the first idle frame once the blend into it is done.
	if player.current_animation == "idle":
		player.speed_scale = 0.0 if still and player.current_animation_position > 0.4 else 1.0

## Stops a clip at a moment, for pictures and tests.
func hold(clip: String, at: float) -> void:
	player.play(clip, 0.0)
	player.seek(at, true)
	player.pause()
