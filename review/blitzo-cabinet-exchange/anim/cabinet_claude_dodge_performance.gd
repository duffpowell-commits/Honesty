extends Node
## Blitzo's cabinet-exchange pass 1 (Slop Wars opening, build 7a6aa21): Claude on his approved rig
## (Claude-35k-KinemIQ-talking.glb) hears "Claude, tell me that noise came from the coffee machine.",
## lets the silence land, then dodges with "I would love to tell you that."
## This file IS the editable motion: a cue sheet on the game's own Acting API (look_at) plus keyed
## bone offsets and an idle hold, laid over the build at run time. No game file is changed.
## Times are seconds from T0, the frame the cabinet beat starts (the tap past Claude's printer-driver
## line); the build then moves the camera to "cabinet" (0.9 s), pauses 0.9 s and shows Vig's line.
##
## Claude's rig has no jaw, eye, eyelid, brow, finger bones or any blend shape, so the face can't move;
## the acting is head and neck aim (his eye-line), ears, chest/breath, and how much of his talking idle plays.
## Offsets use acting.gd's convention (degrees about the bone's rest X/Y/Z in the world frame; head X > 0
## dips the chin, Y turns, Z tilts); pose names map to the rig's bones as acting.gd's RIG_NAMES.

const C := 3
const V := 0
const LINE_CLAUDE := 4.6        # when the harness taps past Vig's line (the player decides this in game)
const SHOT_END := 10.0

## Where Claude looks: "vig" = Vig's head (off screen left), "printer" = the cabinet's printer,
## "desk" = his own desk top, null = straight ahead.
const LOOKS := [
	[1.0, "vig"],          # hears his name
	[2.45, "printer"],     # THE TELL: a glance at the thing that is making the noise
	[3.25, "vig"],         # back to Vig, chin down (see KEYS)
	[5.85, "desk"],        # "that." eyes off Vig, onto his desk
	[8.6, "vig"],          # a quick check that Vig is still looking...
	[9.2, "desk"],         # ...he is
]

## How much of the talking idle is held still (0 = idle as built, 1 = fully held at the pose it had
## when the hold began). Smoothstep between keys. Head and neck are never held (they carry the looks).
const HOLD := [[0.0, 0.0], [1.05, 0.0], [1.45, 0.82], [4.5, 0.82], [4.85, 0.35], [6.3, 0.35], [7.0, 0.7], [10.0, 0.7]]

const KEYS := {
	"head": [[2.9, Vector3.ZERO], [3.35, Vector3(7, 0, -4)], [4.5, Vector3(6, 0, -4)],            # held beat: chin down, slight tilt
		[4.75, Vector3(2, 0, -2)], [5.05, Vector3(-4, 0, 3)], [5.35, Vector3(-2, 0, 2)],           # "love" lifts, a touch too sincere
		[5.75, Vector3(1, 0, 0)], [6.0, Vector3(6, 0, -3)], [7.0, Vector3(5, 0, -3)], [10.0, Vector3(4, 0, -2)]],   # "that." drops away
	# the hold caught his talking idle with both paws out: bring them in to his sides while he's caught,
	# let them half open again for the line (the idle gesture he talks with), then in again.
	"armL": [[1.1, Vector3.ZERO], [1.6, Vector3(10, 0, 26)], [4.5, Vector3(10, 0, 26)], [4.9, Vector3(4, 0, 12)], [6.3, Vector3(4, 0, 12)], [7.1, Vector3(8, 0, 22)], [10.0, Vector3(8, 0, 22)]],
	"armR": [[1.1, Vector3.ZERO], [1.6, Vector3(10, 0, -26)], [4.5, Vector3(10, 0, -26)], [4.9, Vector3(4, 0, -12)], [6.3, Vector3(4, 0, -12)], [7.1, Vector3(8, 0, -22)], [10.0, Vector3(8, 0, -22)]],
	"chest": [[3.7, Vector3.ZERO], [4.3, Vector3(-3, 0, 0)], [4.7, Vector3(-2, 0, 0)], [6.2, Vector3(1.5, 0, 0)], [7.2, Vector3(1, 0, 0)], [10.0, Vector3(1, 0, 0)]],
}
## Ears (loose bones on this rig: set absolutely from rest, so they can't drift). Degrees as above.
const EARS := [[1.4, 0.0], [2.2, 1.0], [4.9, 1.0], [5.1, 0.55], [5.4, 0.85], [10.0, 0.8]]   # 1 = flat back
const EAR_FLAT := Vector3(-40, 0, 26)    # for earL; earR mirrors Z

var stage: Node
var now_t := -1.0
var after: Callable
var held := {}          # bone -> Quaternion captured when the hold starts
var _li := -1

func setup(s: Node) -> void:
	stage = s
	process_priority = 1000

func _process(_d: float) -> void:
	if now_t >= 0.0:
		perform(now_t)
		if after.is_valid():
			after.call()

func _point(name):
	match name:
		"vig": return stage.head_point(V)
		"printer": return stage.CAB + Vector3(-0.25, 1.15, 0.35)
		"desk":
			var m: Node3D = stage.mover(C)
			return m.global_position + m.global_transform.basis.z * 0.7 + Vector3(0, 0.85, 0)
	return null

static func _curve(keys: Array, t: float):
	if t <= keys[0][0]:
		return keys[0][1]
	for k in range(1, keys.size()):
		if t < keys[k][0]:
			var u: float = (t - keys[k - 1][0]) / (keys[k][0] - keys[k - 1][0])
			u = u * u * (3.0 - 2.0 * u)
			var a = keys[k - 1][1]
			var b = keys[k][1]
			return a.lerp(b, u) if a is Vector3 else lerpf(a, b, u)
	return keys[-1][1]

func _turn(a, name: String, deg: Vector3, absolute := false) -> void:
	if not a.bones.has(name):
		return
	var b: int = a.bones[name]
	var turn := Quaternion.from_euler(deg * (PI / 180.0))
	if a.rest_frame.has(b):
		var r: Quaternion = a.rest_frame[b]
		turn = r.inverse() * turn * r
	var base: Quaternion = a.loose.get(b, a.skel.get_bone_rest(b).basis.get_rotation_quaternion()) if absolute else a.skel.get_bone_pose_rotation(b)
	a.skel.set_bone_pose_rotation(b, base * turn)

func perform(t: float) -> void:
	var a = stage.acts[C]
	a.talking = 0.0          # the build's 1.6 deg talk nod is replaced by KEYS (this rig has no jaw)
	# looks
	var li := -1
	for k in LOOKS.size():
		if t >= LOOKS[k][0]:
			li = k
	if li != _li and li >= 0:
		_li = li
		a.look_at(_point(LOOKS[li][1]))
	# the hold: damp the talking idle on everything but head and neck
	var w: float = _curve(HOLD, t)
	var skel: Skeleton3D = a.skel
	if w > 0.001 and held.is_empty():
		for b in skel.get_bone_count():
			held[b] = skel.get_bone_pose_rotation(b)
	if not held.is_empty():
		for b in skel.get_bone_count():
			var n := skel.get_bone_name(b)
			if n == "Head" or n == "neck_01" or a.loose.has(b):
				continue
			skel.set_bone_pose_rotation(b, skel.get_bone_pose_rotation(b).slerp(held[b], w))
	for name in KEYS:
		_turn(a, name, _curve(KEYS[name], t))
	var e: float = _curve(EARS, t)
	_turn(a, "earL", EAR_FLAT * e, true)
	_turn(a, "earR", Vector3(EAR_FLAT.x, -EAR_FLAT.y, -EAR_FLAT.z) * e, true)
