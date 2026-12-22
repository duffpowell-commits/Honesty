extends Node3D
## One enemy: a skinned mesh, one baked picture and its clips, all built from code by tools/foes (see foes/README.md).
## The arena still moves the whole actor (lunges, knock-backs); this plays what the body does about it.
##
## Every enemy has the same six clips. "attack" lands at 0.34 s and "cast" at 0.38 s, when the arena's hits do;
## "down" ends lying down and stays there until rise(); "ko" ends in pieces, then the arena takes it away.

const Table = preload("res://foes/table.gd")
const LOOK = preload("res://foes/foe.gdshader")
const CLIPS := ["idle", "attack", "cast", "hit", "down", "ko"]
## Bigger than life by this much: an enemy has to be nameable on a phone held upright.
const SIZE := 1.25
var height := 1.4
var face := 1.2                # how high the eyes are: where a close-up looks
var mesh: MeshInstance3D
var player: AnimationPlayer
var down := false
var gone := false
var still := false             # reduced motion: no idle, the rest pose instead; moves still play

static func has(id: String) -> bool:
	return Table.FOES.has(id)

func setup(id: String, phase := 0.0) -> void:
	var f: Dictionary = Table.FOES[id]
	var k: float = f.get("k", 1.0) * SIZE
	height = f.h * k
	face = f.face * k
	var scene: Node3D = load("res://foes/%s.glb" % id).instantiate()
	add_child(scene)
	scene.scale = Vector3.ONE * k
	mesh = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var m := ShaderMaterial.new()
	m.shader = LOOK
	m.set_shader_parameter("paint", load("res://foes/%s.webp" % id))
	mesh.material_override = m
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.extra_cull_margin = height          # a lunge or a fall reaches past the resting box
	player = scene.find_children("*", "AnimationPlayer", true, false)[0]
	player.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	player.animation_finished.connect(_finished)
	player.play("idle")
	player.seek(fposmod(phase, player.get_animation("idle").length), true)

## Plays a move over whatever it was doing. A downed enemy only stirs: it doesn't get up to flinch.
func act(clip: String) -> void:
	if gone or (down and clip in ["hit", "attack", "cast"]):
		return
	if clip == "down":
		down = true
	elif clip == "ko":
		gone = true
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
