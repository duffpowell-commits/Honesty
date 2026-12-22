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
## Arms on the approved rigs (the hand-built foxes). They have no finger bones and their rests are turned, so
## their arms aren't turned bone by bone like POSES: each arm is nine plain numbers, and it is always the
## whole arm that moves, shoulder first, elbow after, paw last (see _swing_arms).
##   [upper arm forward of hanging, out from the body, elbow bend, forearm turned in, wrist bend, forearm
##    roll (the back of the paw), wrist out, shoulder raised, paw: 0 relaxed, 1 open, 2 one finger out]
## R is the arm on the fox's own left (+X), as in POSES. An arm a pose doesn't name keeps to how the fox stands.
## The numbers come from where the paw should be (tools/rig/solve_arm.py).
const HANG := [1, 11, 17, 6, 8, 0, 0, 0, 0]
const ARMS := {
	"point": {"R": [33, 13, 73, 30, -15, 61, 15, 0, 2]},
	"point_up": {"R": [41, 17, 132, 28, -1, 84, 8, 0, 2]},
	"think": {"R": [50, 22, 127, 73, -6, -31, 30, 0, 0], "L": [23, 6, 85, 74, 33, -5, -13, 0, 0]},
	"steeple": {"R": [10, 16, 101, 65, 21, -7, 15, 0, 0], "L": [10, 16, 101, 65, 21, -7, 15, 0, 0]},
	"cross": {"R": [54, -1, 133, 81, 11, -22, 1, 0, 0], "L": [42, 2, 78, 80, 40, -27, -5, 0, 0]},
	"facepalm": {"L": [71, 26, 102, 78, 9, -50, 26, 0, 1]},
	"head_grab": {"R": [110, 46, 101, 86, -24, 4, 3, 4, 0], "L": [110, 46, 101, 86, -24, 4, 3, 4, 0]},
	"shrug": {"R": [-23, 16, 104, 12, 16, -78, 24, 9, 1], "L": [-23, 16, 104, 12, 16, -78, 24, 9, 1]},
	"arms_up": {"R": [125, 29, 71, 39, -20, 65, 4, 6, 0], "L": [125, 29, 71, 39, -20, 65, 4, 6, 0]},
	"recoil": {"R": [0, 21, 133, 38, 26, 77, 21, 6, 1], "L": [6, 25, 118, 34, 22, 77, 18, 6, 1]},
	"slump": {"R": [9, 8, 10, 4, 6, 0, 0, -7, 0], "L": [9, 8, 10, 4, 6, 0, 0, -7, 0]},
	"stamp_up": {"R": [127, 22, 72, 46, -30, 76, 10, 5, 0]},
	"stamp_down": {"R": [15, 13, 79, 34, -30, 54, 12, 0, 0]},
	"type": {"R": [8, 13, 85, 36, -10, 80, 15, 0, 0], "L": [8, 13, 85, 36, -10, 80, 15, 0, 0]},
	"scan": {"R": [40, 20, 108, 56, -6, -8, 22, 0, 0], "L": [23, 6, 85, 74, 33, -5, -13, 0, 0]},
	"write": {"R": [6, 14, 92, 46, -27, 48, 5, 0, 0], "L": [2, 12, 94, 48, 0, -78, 5, 0, 1]},
	"present": {"R": [-10, 14, 105, 7, 3, -64, 13, 0, 1]},
	"hold_out": {"R": [5, 12, 102, 38, -5, -37, 8, 0, 0], "L": [5, 12, 102, 38, -5, -37, 8, 0, 0]},
	"check_hands": {"R": [5, 11, 108, 31, -2, -94, 11, 0, 1], "L": [5, 11, 108, 31, -2, -94, 11, 0, 1]},
	"stumble": {"R": [-20, 40, 70, 11, 8, 40, 20, 5, 1], "L": [20, 44, 50, 18, -7, 40, 18, 5, 1]},
	"reach": {"R": [49, 11, 58, 29, -20, 56, 15, 0, 0]},
	"hero": {"R": [-15, 44, 37, 95, 26, 41, 14, 0, 0], "L": [-15, 44, 37, 95, 26, 41, 14, 0, 0]},
	"stop": {"R": [30, 15, 102, 30, 29, 98, 15, 0, 1]},
	"sign": {"R": [6, 14, 92, 46, -27, 48, 5, 0, 0], "L": [2, 12, 94, 48, 0, -78, 5, 0, 1]},
	"salute": {"R": [98, 43, 91, 99, -17, -17, 21, 0, 1]},
	"sticker": {"R": [30, 13, 74, 36, -8, 57, 18, 0, 0]},
	"say": {"R": [-20, 12, 102, 18, 16, -36, 12, 0, 1]},
}
## How each fox stands when nothing is asked of him.
const STAND := [
	{"R": [2, 10, 14, 5, 8, 0, 0, 0, 0], "L": [-22, 19, 73, 29, -12, 14, -10, 0, 0]},      # Vig: a paw at his pocket
	{"R": [-15, 44, 37, 95, 26, 41, 14, 0, 0], "L": [4, 13, 24, 8, 10, 0, 0, -3, 0]},      # Blitzo: a paw on his hip
	{"R": [-2, 13, 20, 8, 10, 0, 0, 0, 0], "L": [-2, 13, 20, 8, 10, 0, 0, 0, 0]},          # Torque: square and still
	{"R": [6, 12, 26, 10, 14, -10, 0, -4, 0], "L": [3, 11, 20, 8, 10, 0, 0, -4, 0]},       # Claude: tired shoulders
]
## Small talk, each in his own way; the second one is the other arm, so two lines in a row don't look the same.
const SAY := [
	[{"R": [-20, 12, 102, 18, 16, -36, 12, 0, 1]}, {"R": [-16, 11, 78, 20, 10, -20, 8, 0, 0]}],
	[{"L": [-14, 18, 108, 16, 10, -50, 16, 0, 1]}, {"L": [0, 16, 84, 24, -10, 20, 8, 3, 0]}],
	[{"R": [-12, 13, 88, 26, 14, 24, 8, 0, 1]}, {"L": [-14, 13, 74, 24, 10, 10, 6, 0, 0]}],
	[{"R": [-18, 13, 92, 22, 14, -60, 14, 3, 1]}, {"L": [-16, 13, 96, 20, 14, -50, 12, 0, 1]}],
]
const ASK := [
	{"R": [-22, 13, 96, 10, 14, -72, 18, 2, 1]},
	{"R": [-23, 16, 100, 12, 16, -78, 24, 8, 1], "L": [-23, 16, 100, 12, 16, -78, 24, 8, 1]},
	{"R": [-20, 13, 90, 12, 10, -60, 14, 0, 1]},
	{"R": [-23, 15, 92, 12, 16, -76, 20, 7, 1], "L": [-21, 15, 86, 14, 16, -70, 18, 7, 1]},
]
## A gesture is a moment: after this many seconds the arms go back to how the fox stands. A pose that isn't
## here is a way of standing and lasts until the next one.
const MOMENTS := {"point": 0.9, "point_up": 1.0, "shrug": 0.9, "arms_up": 1.3, "recoil": 0.5, "stamp_down": 0.6, "stamp_up": 1.6,
	"present": 1.0, "hold_out": 2.4, "check_hands": 1.8, "stumble": 1.0, "reach": 0.7, "stop": 0.9, "sign": 1.4, "salute": 1.2,
	"sticker": 0.9, "facepalm": 1.6, "head_grab": 1.6, "say": 0.8, "ask": 0.9}
const FAST := ["reach", "stamp_down", "stamp_up", "recoil", "stumble", "stop"]
const EASY := 7.5              # how briskly an arm goes, FAST poses, and the way back down
const BRISK := 14.5
const SETTLE := 5.0
## How much later the elbow and then the wrist follow the shoulder.
const TRAIL := [1.0, 1.0, 0.86, 0.86, 0.66, 0.8, 0.66, 1.0, 0.9]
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
var arms := {}                 # "R"/"L" -> the arm's bones and rest, only on an approved rig
var arm_goal := {}             # "R"/"L" -> the nine numbers it is going to
var arm_is := {}               # where it is, and how fast each number is changing
var arm_rate := {}
var arm_pace := EASY
var moment := 0.0              # seconds the gesture still has, 0 when it has none
var walking := 0.0             # 0 standing, 1 walking: the arms swing against the legs
var lines := 0                 # small gestures made while talking, so they take turns
var spoken := 0                # lines said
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
		_find_arms()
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

## Says a line. If nothing else is asked of him, it may get a small gesture (hand-built foxes only).
func line(words: String, seconds: float) -> void:
	talk(seconds)
	spoken += 1
	if not arms.is_empty() and pose_name == "" and queue.is_empty():
		gesture(for_line(words, spoken))

## The small gesture for a line: a question opens a paw, every other line of some length gets a turn of the
## wrist, and the rest are said with the arms down.
static func for_line(words: String, count: int) -> String:
	var w := words.strip_edges()
	if w.ends_with("?"):
		return "ask"
	return "say" if count % 2 == 1 and w.length() > 24 else ""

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
	if not arms.is_empty():
		_aim_arms(pose)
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
	if moment > 0.0 and queue.is_empty():
		moment -= delta
		if moment <= 0.0:                # the gesture is over: arms down, back upright
			pose_name = ""
			_aim_arms("")
			from = now.duplicate()
			to = {}
			span = 0.5
			t = 0.0 if not still else 1.0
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
			if not bones.has(n) or (not arms.is_empty() and str(n).left(-1) in ["arm", "elbow", "paw"]):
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
	if not arms.is_empty():
		_swing_arms(delta)
	if pop > 0.0:
		pop = maxf(0.0, pop - delta * 3.2)
	mover.fox.position.y = 0.0 if still else 0.16 * sin(pop * PI) * pop

# ---------------------------------------------------------------- arms on the approved rigs

func _find_arms() -> void:
	for side in ["R", "L"]:
		var s: String = "_l" if side == "R" else "_r"
		var a := {"m": 1.0 if side == "R" else -1.0, "open": -1, "point": -1, "mesh": null}
		for b in ["clavicle", "upperarm", "lowerarm", "hand", "thigh"]:
			if not bones.has(b + s):
				arms = {}
				return
			a[b] = bones[b + s]
			a[b + "_rest"] = skel.get_bone_global_rest(bones[b + s])
		var back := Vector3(a.m * 0.86, 0.28, 0.42)      # the back of the paw as it was modelled
		var upper: Vector3 = a.lowerarm_rest.origin - a.upperarm_rest.origin
		var lower: Vector3 = a.hand_rest.origin - a.lowerarm_rest.origin
		a["upper_from"] = _facing(upper, back).inverse()
		a["lower_from"] = _facing(lower, back).inverse()
		for part in mover.fox.find_children("*", "MeshInstance3D", true, false):
			if part.find_blend_shape_by_name("open" + s) >= 0:
				a.mesh = part
				a.open = part.find_blend_shape_by_name("open" + s)
				a.point = part.find_blend_shape_by_name("point" + s)
		arms[side] = a
	_aim_arms("")
	for side in arms:
		arm_is[side] = arm_goal[side].duplicate()
		arm_rate[side] = PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

## Nine numbers -> ten: the last one is split into how open the paw is and how much it points.
static func _arm(v: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array(v.slice(0, 8))
	out.append(1.0 if v[8] == 1 else 0.0)
	out.append(1.0 if v[8] == 2 else 0.0)
	return out

func _aim_arms(pose: String) -> void:
	var set_to: Dictionary = ARMS.get(pose, {})
	if pose == "say":
		set_to = SAY[who][lines % 2]
		lines += 1
	elif pose == "ask":
		set_to = ASK[who]
	for side in ["R", "L"]:
		var from_side: String = side if not mirror or pose in ["", "say"] else ("L" if side == "R" else "R")
		arm_goal[side] = _arm(set_to.get(from_side, STAND[who][side]))
	arm_pace = BRISK if pose in FAST else (SETTLE if pose == "" else EASY)
	moment = MOMENTS.get(pose, 0.0)

## A turn that points X along `d` with Y toward `up`, as near as it can.
static func _facing(d: Vector3, up: Vector3) -> Basis:
	var x := d.normalized()
	var y := (up - x * up.dot(x)).normalized()
	return Basis(x, y, x.cross(y))

static func _down(m: float, forward: float, out: float) -> Vector3:
	var f := deg_to_rad(forward)
	var o := deg_to_rad(out)
	return Vector3(m * sin(o), -cos(f) * cos(o), sin(f) * cos(o))

func _turned(b: int) -> Quaternion:
	var q := skel.get_bone_pose_rotation(b)
	var p := skel.get_bone_parent(b)
	return q if p < 0 else _turned(p) * q

## Each number is on a spring of its own: the shoulder leads, the elbow and the paw follow and settle.
func _swing_arms(delta: float) -> void:
	var legs := {}
	for side in arms:
		var a: Dictionary = arms[side]
		var leg: Vector3 = Basis(_turned(a.thigh)) * a.thigh_rest.basis.inverse() * Vector3.DOWN
		legs[side] = rad_to_deg(atan2(leg.z, -leg.y))
	var stride: float = legs["R"] - legs["L"]
	var on_foot: bool = mover.has_method("state") and mover.state() in ["walk", "cinematic"] and absf(stride) > 4.0
	walking = move_toward(walking, 1.0 if on_foot else 0.0, delta * (5.0 if on_foot else 1.6))
	var live := 0.0 if still else 1.0
	var chest: Quaternion = _turned(bones["chest"]) * rest_frame[bones["chest"]].inverse()
	var heading := Basis(Vector3.UP, Basis(chest).get_euler().y)
	for side in arms:
		var a: Dictionary = arms[side]
		var x: PackedFloat32Array = arm_is[side]
		var v: PackedFloat32Array = arm_rate[side]
		var goal: PackedFloat32Array = arm_goal[side].duplicate()
		var swing := clampf(stride * (-0.5 if side == "R" else 0.5), -24.0, 24.0)
		if walking > 0.0 and moment <= 0.0:
			var stroll := _arm(HANG)
			stroll[0] += swing * 0.8
			stroll[2] += 4.0 + maxf(swing, 0.0) * 0.5
			for k in goal.size():
				goal[k] = lerpf(goal[k], stroll[k], walking)
		var breath := sin(clock * 1.5 + (0.0 if side == "R" else 0.5)) * live
		goal[0] += breath * 1.0
		goal[1] += breath * 0.7
		goal[2] += sin(clock * 1.5 - 0.6) * 1.4 * live
		if pose_name == "type" and moment <= 0.0:
			goal[4] += 13.0 * sin(clock * 23.0 + (0.0 if side == "R" else 1.9)) * live
		if pose_name in ["write", "sign"] and side == ("L" if mirror else "R"):
			goal[6] += 9.0 * sin(clock * 15.0) * live
		if still:
			x = goal
			v.fill(0.0)
		else:
			var pace := maxf(arm_pace, 11.0 * walking)
			var left := minf(delta, 0.25)
			while left > 0.0:
				var h := minf(left, 1.0 / 60.0)
				left -= h
				for k in x.size():
					var w: float = pace * TRAIL[mini(k, 8)]
					v[k] += (w * w * (goal[k] - x[k]) - 2.0 * 0.82 * w * v[k]) * h
					x[k] += v[k] * h
		arm_is[side] = x
		arm_rate[side] = v
		_pose_arm(a, x, heading)

func _pose_arm(a: Dictionary, x: PackedFloat32Array, heading: Basis) -> void:
	var m: float = a.m
	var spine := _turned(skel.get_bone_parent(a.clavicle))
	var shoulder := spine * skel.get_bone_rest(a.clavicle).basis.get_rotation_quaternion()
	shoulder = Quaternion(Vector3.BACK, m * deg_to_rad(x[7])) * shoulder
	var d1 := _down(m, x[0], x[1])
	var d2 := _down(m, x[0] + x[2], x[1] - x[3])
	var d3 := _down(m, x[0] + x[2] + x[4], x[1] - x[3] + x[6])
	var back := Vector3(m, 0.05, 0.28)
	var roll := -m * deg_to_rad(x[5])
	var up1 := (back - d1 * back.dot(d1)).normalized().rotated(d1, roll * 0.25)
	var up2 := (back - d2 * back.dot(d2)).normalized().rotated(d2, roll)
	var up3 := (back - d3 * back.dot(d3)).normalized().rotated(d3, roll)
	var upper: Quaternion = (heading * _facing(d1, up1) * (a.upper_from as Basis) * a.upperarm_rest.basis).get_rotation_quaternion()
	var lower: Quaternion = (heading * _facing(d2, up2) * (a.lower_from as Basis) * a.lowerarm_rest.basis).get_rotation_quaternion()
	var paw: Quaternion = (heading * _facing(d3, up3) * (a.lower_from as Basis) * a.hand_rest.basis).get_rotation_quaternion()
	skel.set_bone_pose_rotation(a.clavicle, spine.inverse() * shoulder)
	skel.set_bone_pose_rotation(a.upperarm, shoulder.inverse() * upper)
	skel.set_bone_pose_rotation(a.lowerarm, upper.inverse() * lower)
	skel.set_bone_pose_rotation(a.hand, lower.inverse() * paw)
	if a.mesh != null:
		a.mesh.set_blend_shape_value(a.open, clampf(x[8], 0.0, 1.0))
		a.mesh.set_blend_shape_value(a.point, clampf(x[9], 0.0, 1.0))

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
