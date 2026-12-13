extends RefCounted
## One fox's acting, laid over whatever the walk and Idle are doing: arm and head gestures, brows
## and ears, a talking jaw, where it looks, and a small habit of its own. Call apply(delta) once a
## frame after the crew has stepped; it only ever touches the upper body, so the paws stay planted.
##
##   var a := Acting.new(mover, Acting.BLITZO)
##   a.gesture("stamp_up")        # hold a pose (blends from the last one)
##   a.play(["stamp_up", 0.25, "stamp_down", 0.6, ""])   # a little sequence, then back to neutral
##   a.talk(1.8); a.look_at(point); a.mood("worried")

const VIG := 0
const BLITZO := 1
const TORQUE := 2
const CLAUDE := 3
## Degrees about each bone's own X, Y, Z (the rig's rest axes are the world's: +Z is the nose,
## +Y up). An arm hangs down: X below zero swings it forward and up; Z swings it out to the side.
const POSES := {
	"": {},
	"point": {"armR": [-78, 0, 8], "elbowR": [-8, 0, 0], "chest": [0, -10, 0]},
	"point_up": {"armR": [-150, 0, 10], "elbowR": [-10, 0, 0], "head": [-12, 0, 0]},
	"think": {"armR": [-38, 0, -18], "elbowR": [-128, 0, 0], "head": [8, 0, 7], "armL": [-22, 0, 30], "elbowL": [-70, 0, 0]},
	"steeple": {"armL": [-42, 0, 26], "elbowL": [-96, 0, 0], "armR": [-42, 0, -26], "elbowR": [-96, 0, 0], "head": [6, 0, 0]},
	"cross": {"armL": [-34, 0, 34], "elbowL": [-88, 0, 0], "armR": [-30, 0, -34], "elbowR": [-92, 0, 0], "chest": [-4, 0, 0]},
	"facepalm": {"armL": [-58, 0, 30], "elbowL": [-138, 0, 0], "head": [24, 0, 0], "chest": [8, 0, 0], "earL": [0, 0, 38], "earR": [0, 0, -38]},
	"head_grab": {"armL": [-150, 0, 22], "elbowL": [-112, 0, 0], "armR": [-150, 0, -22], "elbowR": [-112, 0, 0], "head": [-6, 0, 0], "earL": [-20, 0, 44], "earR": [-20, 0, -44]},
	"shrug": {"armL": [-18, 0, -34], "elbowL": [-74, 0, 0], "armR": [-18, 0, 34], "elbowR": [-74, 0, 0], "head": [0, 0, 9], "earL": [0, 0, 22], "earR": [0, 0, -22]},
	"arms_up": {"armL": [-168, 0, -16], "armR": [-168, 0, 16], "head": [-14, 0, 0], "chest": [-8, 0, 0]},
	"recoil": {"chest": [-16, 0, 0], "head": [-10, 0, 0], "armL": [-40, 0, -48], "elbowL": [-60, 0, 0], "armR": [-40, 0, 48], "elbowR": [-60, 0, 0], "earL": [-34, 0, 20], "earR": [-34, 0, -20]},
	"slump": {"chest": [17, 0, 0], "head": [22, 0, 0], "armL": [6, 0, 6], "armR": [6, 0, -6], "earL": [0, 0, 48], "earR": [0, 0, -48], "tail": [22, 0, 0]},
	"stamp_up": {"armR": [-158, 0, 6], "elbowR": [-36, 0, 0], "chest": [-6, 12, 0], "head": [-8, 0, 0]},
	"stamp_down": {"armR": [-62, 0, 4], "elbowR": [-14, 0, 0], "chest": [14, -6, 0], "head": [12, 0, 0]},
	"type": {"armL": [-50, 0, 12], "elbowL": [-52, 0, 0], "armR": [-50, 0, -12], "elbowR": [-52, 0, 0], "head": [14, 0, 0], "chest": [6, 0, 0]},
	"scan": {"armR": [-88, 0, 6], "elbowR": [-22, 0, 0], "head": [8, 0, -8], "chest": [6, -8, 0], "armL": [-20, 0, 24], "elbowL": [-80, 0, 0]},
	"write": {"armL": [-46, 0, 26], "elbowL": [-84, 0, 0], "armR": [-54, 0, -20], "elbowR": [-78, 0, 0], "head": [16, 0, 0]},
	"present": {"armL": [-66, 0, -30], "elbowL": [-30, 0, 0], "armR": [-66, 0, 30], "elbowR": [-30, 0, 0], "chest": [-4, 0, 0]},
	"hold_out": {"armR": [-74, 0, 2], "elbowR": [-30, 0, 0], "armL": [-74, 0, -2], "elbowL": [-30, 0, 0]},
	"check_hands": {"armL": [-62, 0, 14], "elbowL": [-74, 0, 0], "armR": [-62, 0, -14], "elbowR": [-74, 0, 0], "head": [26, 0, 0]},
	"stumble": {"chest": [26, 0, 8], "head": [-18, 0, 0], "armL": [-60, 0, -62], "armR": [-34, 0, 70], "earL": [-30, 0, 0], "earR": [-30, 0, 0]},
	"reach": {"armR": [-96, 0, 4], "elbowR": [-4, 0, 0], "chest": [12, -14, 0], "head": [4, 0, 0]},
	"hero": {"armL": [-8, 0, -26], "elbowL": [-96, 0, 0], "armR": [-8, 0, 26], "elbowR": [-96, 0, 0], "chest": [-9, 0, 0], "head": [-7, 0, 0]},
	"stop": {"armR": [-92, 0, 10], "elbowR": [-6, 0, 0], "pawR": [-70, 0, 0], "head": [-4, 0, 0], "chest": [-4, 0, 0]},
	"sign": {"armR": [-64, 0, -16], "elbowR": [-64, 0, 0], "armL": [-50, 0, 20], "elbowL": [-80, 0, 0], "head": [18, 0, 0]},
	"salute": {"armR": [-120, 0, 40], "elbowR": [-118, 0, 0], "chest": [-6, 0, 0]},
	"sticker": {"armR": [-70, 0, 2], "elbowR": [-20, 0, 0], "chest": [10, 0, 0], "head": [10, 0, 0]},
}
const MOODS := {
	"": {},
	"angry": {"browL": [0, 0, -20], "browR": [0, 0, 20], "earL": [-14, 0, 0], "earR": [-14, 0, 0]},
	"worried": {"browL": [0, 0, 20], "browR": [0, 0, -20], "earL": [0, 0, 26], "earR": [0, 0, -26]},
	"smug": {"browL": [0, 0, -12], "browR": [0, 0, -12], "head": [0, 0, -6]},
	"happy": {"browL": [0, 0, 8], "browR": [0, 0, -8], "earL": [6, 0, -6], "earR": [6, 0, 6]},
}
## Each fox carries itself differently: how the tail goes, how still the head is, what the ears do.
const HABITS := [
	{"tail": [14.0, 0.9], "sway": 1.2, "ear": 0.0, "bob": 0.0},     # Vig: unhurried
	{"tail": [30.0, 3.1], "sway": 3.0, "ear": 0.0, "bob": 2.4},     # Blitzo: can't stand still
	{"tail": [5.0, 0.6], "sway": 0.6, "ear": 14.0, "bob": 0.0},     # Torque: ears like radar dishes
	{"tail": [10.0, 1.6], "sway": 1.6, "ear": 6.0, "bob": 0.6},     # Claude: a twitch when he thinks
]
const BLEND := 0.22
## Vig's approved rig (T-057) has UE-style bone names and rotated rests. The poses above are written
## for the cast rig, whose "L" side is -X and whose rests are the world's axes, so on Vig each name maps
## to the bone on the same side (-X is "_r" there) and each turn is taken in the world frame of that
## bone's rest. He has no jaw, brow or paw bones; those keys are skipped.
const RIG_NAMES := {"armL": "upperarm_r", "elbowL": "lowerarm_r", "pawL": "hand_r", "armR": "upperarm_l",
	"elbowR": "lowerarm_l", "pawR": "hand_l", "earL": "ear_r", "earR": "ear_l", "head": "Head",
	"chest": "spine_03", "tail": "tail_01", "brush": "tail_02"}

var mover: Node3D
var skel: Skeleton3D
var who := 0
var bones := {}          # bone name -> index
var loose := {}          # bone index -> rest rotation, for bones no clip drives
var now := {}            # bone -> Vector3 degrees, the gesture as it stands this frame
var from := {}
var to := {}
var t := 1.0
var span := BLEND
var queue: Array = []    # [pose, hold seconds, pose, hold, ...]
var pose_name := ""
var hold := 0.0
var face_now := {}
var face_to := {}
var talking := 0.0
var clock := 0.0
var look := Vector2.ZERO       # yaw, pitch in degrees, where the head is turned now
var look_goal := Vector2.ZERO
var look_point = null          # world point to keep looking at, or null
var frozen := {}               # bone index -> pose transform, while the fox is switched off
var still := false             # reduced motion: poses snap, nothing oscillates
var twitch := 0.0
var pop := 0.0                 # a hop of surprise, 1 -> 0
var mirror := false            # play the next pose with the other arm (the one the camera sees)
var rest_frame := {}           # bone index -> global rest rotation, only on a rig with rotated rests
var body: Node3D               # where the fox's body is (Vig's moves away from his mover in the cinematic)

func _init(fox_mover: Node3D, index: int) -> void:
	mover = fox_mover
	who = index
	skel = mover.skel
	for b in skel.get_bone_count():
		bones[skel.get_bone_name(b)] = b
	body = mover.get("ground") if mover.get("ground") != null else mover
	if not bones.has("armR") and bones.has("upperarm_l"):
		for n in RIG_NAMES:
			if bones.has(RIG_NAMES[n]):
				var b: int = bones[RIG_NAMES[n]]
				bones[n] = b
				rest_frame[b] = skel.get_bone_global_rest(b).basis.get_rotation_quaternion()
	var driven := {}
	var player: AnimationPlayer = mover.fox.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in player.get_animation_list():
		var anim := player.get_animation(clip)
		for track in anim.get_track_count():
			driven[str(anim.track_get_path(track)).get_slice(":", 1)] = true
	for b in skel.get_bone_count():
		if not driven.has(skel.get_bone_name(b)):
			loose[b] = skel.get_bone_rest(b).basis.get_rotation_quaternion()
	clock = index * 1.7

func gesture(pose: String, time := BLEND) -> void:
	queue = []
	_go(pose, time)

## Poses and holds in turn: ["stamp_up", 0.3, "stamp_down", 0.5, ""].
func play(steps: Array) -> void:
	queue = steps.duplicate()
	_advance()

func mood(name: String) -> void:
	face_to = MOODS.get(name, {})

func talk(seconds: float) -> void:
	talking = seconds

func hop() -> void:
	pop = 1.0

func look_at(point) -> void:
	look_point = point
	if point == null:
		look_goal = Vector2.ZERO

func busy() -> bool:
	return not queue.is_empty() or hold > 0.0 or t < 1.0

## Switched off where it stands (Claude's outage): every bone holds this instant's pose.
func freeze(on: bool) -> void:
	frozen = {}
	if on:
		for b in skel.get_bone_count():
			frozen[b] = skel.get_bone_pose(b)

func _go(pose: String, time: float) -> void:
	from = now.duplicate()
	to = POSES.get(pose, {})
	pose_name = pose
	if mirror:
		var flipped := {}
		for n in to:
			var v := _v(to[n])
			var m: String = n
			if n.ends_with("L"): m = n.trim_suffix("L") + "R"
			elif n.ends_with("R"): m = n.trim_suffix("R") + "L"
			flipped[m] = Vector3(v.x, -v.y, -v.z)
		to = flipped
	span = maxf(time, 0.001)
	t = 0.0 if not still else 1.0

func _advance() -> void:
	if queue.is_empty():
		return
	var pose: String = queue.pop_front()
	hold = float(queue.pop_front()) if not queue.is_empty() else 0.0
	_go(pose, BLEND if hold <= 0.0 or hold > BLEND else hold)

func apply(delta: float) -> void:
	if not frozen.is_empty():
		for b in frozen:
			skel.set_bone_pose(b, frozen[b])
		return
	clock += delta
	if t < 1.0:
		t = minf(1.0, t + delta / span)
	elif hold > 0.0:
		hold -= delta
		if hold <= 0.0:
			_advance()
	elif not queue.is_empty():
		_advance()
	var e := t * t * (3.0 - 2.0 * t)
	now = _mix(from, to, e)
	face_now = _mix(face_now, face_to, 1.0 if still else minf(1.0, delta * 9.0))
	var habit: Dictionary = HABITS[who]
	var live := 0.0 if still else 1.0
	# Where the head is turned: toward a point if it was given one, and never past the shoulders.
	if look_point != null:
		var local: Vector3 = body.global_transform.affine_inverse() * (look_point as Vector3) - Vector3(0, 1.75, 0)
		look_goal = Vector2(clampf(rad_to_deg(atan2(local.x, local.z)), -62, 62),
			clampf(rad_to_deg(-atan2(local.y, Vector2(local.x, local.z).length())), -28, 30))
	look = look.lerp(look_goal, 1.0 if still else minf(1.0, delta * 6.0))
	var extra := {}
	extra["head"] = Vector3(look.y * 0.75 + habit.bob * sin(clock * 5.2) * live, look.x * 0.72, 0)
	extra["chest"] = Vector3(look.y * 0.2, look.x * 0.28 + habit.sway * sin(clock * 0.8) * live, 0)
	extra["tail"] = Vector3(0, habit.tail[0] * sin(clock * habit.tail[1] * TAU * 0.5) * live, 0)
	extra["brush"] = Vector3(0, habit.tail[0] * 0.8 * sin(clock * habit.tail[1] * TAU * 0.5 - 0.9) * live, 0)
	if habit.ear > 0.0 and live > 0.0:
		twitch -= delta
		if twitch < -0.35:
			twitch = 1.6 + fmod(clock * 7.3, 2.4)
		var flick: float = habit.ear * (1.0 if twitch < 0.0 else 0.0)
		extra["earL" if who == TORQUE else "earR"] = Vector3(0, flick * 1.4, flick if who == TORQUE else -flick)
	if talking > 0.0:
		talking -= delta
		extra["jaw"] = Vector3(9.0 + 8.0 * sin(clock * 19.0) * live, 0, 0)
		extra["head"] += Vector3(1.6 * sin(clock * 6.5) * live, 0, 0)
	if pose_name == "type" and live > 0.0:
		extra["pawL"] = Vector3(14.0 * sin(clock * 23.0), 0, 0)
		extra["pawR"] = Vector3(14.0 * sin(clock * 23.0 + 1.9), 0, 0)
	if pose_name == "write" and live > 0.0:
		extra["elbowL" if mirror else "elbowR"] = Vector3(0, 9.0 * sin(clock * 15.0), 0)
	for layer in [now, face_now, extra]:
		for n in layer:
			if not bones.has(n):
				continue
			var b: int = bones[n]
			var v: Vector3 = layer[n]
			var base: Quaternion = loose[b] if loose.has(b) and layer == now else skel.get_bone_pose_rotation(b)
			var turn := Quaternion.from_euler(v * (PI / 180.0))
			if rest_frame.has(b):
				var r: Quaternion = rest_frame[b]
				turn = r.inverse() * turn * r
			skel.set_bone_pose_rotation(b, base * turn)
	for b in loose:
		if not now.has(skel.get_bone_name(b)) and not extra.has(skel.get_bone_name(b)):
			skel.set_bone_pose_rotation(b, loose[b])
	if pop > 0.0:
		pop = maxf(0.0, pop - delta * 3.2)
	mover.fox.position.y = 0.0 if still else 0.16 * sin(pop * PI) * pop

func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for n in a:
		out[n] = _v(a[n]).lerp(_v(b.get(n, Vector3.ZERO)), w)
	for n in b:
		if not a.has(n):
			out[n] = Vector3.ZERO.lerp(_v(b[n]), w)
	return out

static func _v(x) -> Vector3:
	return x if x is Vector3 else Vector3(x[0], x[1], x[2])
