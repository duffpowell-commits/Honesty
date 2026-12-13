extends Node
## Blitzo's T-057 animation-contest test shot: the opening's first office dialogue (desk_row), acted.
## This file IS the editable animation source: a cue sheet on the game's own Acting API plus keyed
## bone offsets, restrained jaw syllables, eye blinks and Vig's third-eye blink, laid over the frozen
## build (acd24326) at run time. It changes no game file. Times are seconds from the New game tap at
## the game's fixed 30 fps (the same clock as review/t057's clips).
##
## Fox indexes follow episode/stage.gd: 0 Vig (approved rig, vig_rig_lidfix.glb), 1 Blitzo, 2 Torque, 3 Claude.
## Offsets use acting.gd's convention: degrees about each bone's rest X/Y/Z in the world frame
## (X < 0 swings an arm forward/up, head X > 0 dips the chin). Pose names map to Vig's bones the same
## way acting.gd's RIG_NAMES does.
##
## Clip names (baked by tools/capture_t057_test_shot.gd into anim/*.tres):
##   t057_desk_row_vig_quiet_morning      speaker of line 1, listener of line 2
##   t057_desk_row_blitzo_no_bugs         listener of line 1 (stamp freeze), speaker of line 2
##   t057_desk_row_torque_listen          silent listener
##   t057_desk_row_claude_hands_off       silent listener (stops typing on "Nobody touch anything")

const V := 0
const B := 1
const T := 2
const C := 3
const SHOT_END := 10.5
## The tap-paced line strip: Vig's line shows at 0.87 s (the game's own 0.8 s pause); the harness
## taps past it at LINE_2 to show Blitzo's reply. Text, order and camera are the build's.
const LINE_2 := 6.0

## Acting API cues: [time, fox, call, arg...]. call is gesture/play/mood/look (look: fox index to look
## at, -1 = straight ahead, "cam" = the lens).
const CUES := [
	# Blitzo was mid-stamp when the line lands: the stamp hangs in the air on "Nobody touch anything"...
	[0.9, B, "play", ["stamp_up", 0.3, "stamp_down", 0.4, "think", 1.8, "stamp_up", 0.0]],
	[3.85, B, "gesture", "stamp_up", 0.18],
	[3.9, B, "look", V],
	[4.0, B, "mood", "worried"],
	[5.05, B, "gesture", "", 0.9],          # ...and comes down slowly, unstamped
	[5.6, B, "mood", ""],
	# Torque thinks, then clocks the boss.
	[0.9, T, "gesture", "think", 0.3],
	[4.1, T, "look", V],
	[4.5, T, "gesture", "", 0.5],
	[7.25, T, "look", B],
	# Claude types until he hears "touch", then lifts his paws off the keys. Payoff: his printer fix.
	[0.9, C, "gesture", "type", 0.25],
	[4.35, C, "gesture", "hold_out", 0.35],
	[4.4, C, "look", V],
	[6.4, C, "look", B],
	[6.9, C, "gesture", "type", 0.5],
	# Vig: surveys the room as he lands, says it to the room, then turns to Blitzo for the reply.
	[1.2, V, "look", T],
	[2.3, V, "look", C],
	[3.05, V, "look", -1],
	[6.2, V, "look", B],
	[8.45, V, "mood", ""],
	[9.4, V, "look", -1],
	[7.0, B, "look", -1],
	[9.2, B, "look", V],
]

## Keyed offsets: fox -> pose-name bone -> [[time, Vector3 degrees], ...]. Smoothstep between keys,
## zero before the first and after the last. Applied after the game's acting each frame.
const KEYS := {
	V: {
		"head": [[2.7, Vector3(0, 0, 0)], [3.05, Vector3(-6, 0, 3)], [3.55, Vector3(-4, 0, 2)],     # "Quiet morning." chin up
			[4.05, Vector3(2, 0, 0)], [4.3, Vector3(7, 0, 0)], [4.75, Vector3(1, 0, 0)],          # "Nobody touch anything." dip on touch
			[8.35, Vector3(0, 0, 0)], [8.75, Vector3(3, 0, 6)], [9.6, Vector3(2, 0, 4)], [10.4, Vector3(0, 0, 0)]],   # tilt at "unwell"
		"chest": [[2.6, Vector3(0, 0, 0)], [3.0, Vector3(-3, 0, 0)], [3.6, Vector3(-2, 0, 0)], [4.8, Vector3(0, 0, 0)]],  # a breath before speaking
		"armR": [[3.6, Vector3(0, 0, 0)], [4.05, Vector3(-32, 0, 6)], [4.75, Vector3(-30, 0, 6)], [5.7, Vector3(0, 0, 0)]],
		"elbowR": [[3.6, Vector3(0, 0, 0)], [4.05, Vector3(-38, 0, 0)], [4.75, Vector3(-36, 0, 0)], [5.7, Vector3(0, 0, 0)]],
		"pawR": [[3.6, Vector3(0, 0, 0)], [4.1, Vector3(0, 0, -20)], [4.75, Vector3(0, 0, -20)], [5.7, Vector3(0, 0, 0)]],   # palm down: "leave it"
		"earL": [[8.3, Vector3(0, 0, 0)], [8.6, Vector3(-16, 0, 14)], [9.8, Vector3(-12, 0, 10)], [10.5, Vector3(0, 0, 0)]],
		"earR": [[8.3, Vector3(0, 0, 0)], [8.6, Vector3(-16, 0, -14)], [9.8, Vector3(-12, 0, -10)], [10.5, Vector3(0, 0, 0)]],
	},
	B: {
		"head": [[6.0, Vector3(0, 0, 0)], [6.35, Vector3(12, 0, -4)], [6.7, Vector3(8, 0, -3)],     # the beat: looks at his own stamp
			[7.05, Vector3(-2, 0, 0)], [7.5, Vector3(0, 0, 0)], [7.75, Vector3(4, 0, 7)], [8.4, Vector3(5, 0, 8)], [9.3, Vector3(0, 0, 0)]],
		"earL": [[3.9, Vector3(0, 0, 0)], [4.15, Vector3(-24, 0, 18)], [5.2, Vector3(-18, 0, 14)], [5.9, Vector3(0, 0, 0)],
			[7.7, Vector3(0, 0, 0)], [8.1, Vector3(0, 0, 30)], [9.4, Vector3(0, 0, 0)]],
		"earR": [[3.9, Vector3(0, 0, 0)], [4.15, Vector3(-24, 0, -18)], [5.2, Vector3(-18, 0, -14)], [5.9, Vector3(0, 0, 0)],
			[7.7, Vector3(0, 0, 0)], [8.1, Vector3(0, 0, -30)], [9.4, Vector3(0, 0, 0)]],
		"armL": [[7.6, Vector3(0, 0, 0)], [8.0, Vector3(-48, 0, 26)], [8.9, Vector3(-46, 0, 26)], [9.6, Vector3(0, 0, 0)]],   # paw to chest on "unwell"
		"elbowL": [[7.6, Vector3(0, 0, 0)], [8.0, Vector3(-110, 0, 0)], [8.9, Vector3(-108, 0, 0)], [9.6, Vector3(0, 0, 0)]],
		"chest": [[7.6, Vector3(0, 0, 0)], [8.05, Vector3(7, 0, 0)], [9.0, Vector3(5, 0, 0)], [9.7, Vector3(0, 0, 0)]],
	},
	T: {
		"head": [[4.1, Vector3(0, 0, 0)], [4.35, Vector3(-5, 0, 0)], [5.0, Vector3(0, 0, 0)], [8.2, Vector3(0, 0, 0)], [8.5, Vector3(3, 0, -5)], [9.5, Vector3(0, 0, 0)]],
	},
	C: {
		"head": [[4.35, Vector3(0, 0, 0)], [4.6, Vector3(-6, 0, 0)], [6.4, Vector3(-3, 0, 0)], [7.0, Vector3(0, 0, 0)]],
	},
}

## Restrained jaw (cast rig only; Vig has no jaw): [syllable time, opening in degrees]. Each opens in
## 0.06 s and closes in 0.11 s; the full stop after "nine" is a closed mouth.
const JAW := {
	B: [[6.72, 6.0], [6.9, 7.0], [7.1, 5.0], [7.3, 7.5], [7.78, 4.0], [7.95, 6.0], [8.14, 4.5], [8.3, 6.5]],
}
## Eye blinks: [start, seconds closed+open]. Cast foxes close eye0-eye2; Vig's third eye uses its own
## ThirdEyeClosed blend shape (the clip's blink stays as authored; this is one extra slow blink).
const BLINKS := {
	B: [[2.1, 0.2], [5.55, 0.2], [9.45, 0.22]],
	T: [[1.6, 0.2], [4.62, 0.2], [8.85, 0.2]],
	C: [[3.3, 0.2], [5.3, 0.2], [9.7, 0.2]],
}
const VIG_SLOW_BLINK := [8.55, 0.55]     # deadpan, at "I feel unwell."
## Damp the habit head bob (acting.gd HABITS) to a quarter while in this shot: no constant bobbing.
const BOB_KEEP := 0.25

var stage: Node
var t := 0.0
var lid: MeshInstance3D
var lid_shape := -1
var _done := {}
var now_t := -1.0          # set by the harness each frame (seconds from New game)
var after: Callable       # the harness's recorder, called once the pose is final

func _process(_d: float) -> void:
	if now_t >= 0.0:
		perform(now_t)
		if after.is_valid():
			after.call()

func setup(s: Node) -> void:
	stage = s
	process_priority = 1000      # after the stage's crew and acting
	for m in stage.mover(V).find_children("ThirdEyeUpperLid", "MeshInstance3D", true, false):
		lid = m
	if lid != null:
		lid_shape = lid.find_blend_shape_by_name(&"ThirdEyeClosed")

func _look(i: int, who) -> void:
	if who is String and who == "cam":
		stage.acts[i].look_at(stage.cam.global_position)
	elif int(who) < 0:
		stage.acts[i].look_at(null)
	else:
		stage.acts[i].look_at(stage.head_point(int(who)))

func cue(now: float) -> void:
	for k in CUES.size():
		var c: Array = CUES[k]
		if _done.has(k) or now < c[0]:
			continue
		_done[k] = true
		var a = stage.acts[c[1]]
		match c[2]:
			"gesture": a.gesture(c[3], c[4] if c.size() > 4 else 0.22)
			"play": a.play(c[3])
			"mood": a.mood(c[3])
			"look": _look(c[1], c[3])

static func _key(keys: Array, now: float) -> Vector3:
	if keys.is_empty() or now <= keys[0][0] or now >= keys[-1][0]:
		return Vector3.ZERO
	for k in range(1, keys.size()):
		if now < keys[k][0]:
			var a: Array = keys[k - 1]
			var b: Array = keys[k]
			var u: float = (now - a[0]) / (b[0] - a[0])
			u = u * u * (3.0 - 2.0 * u)
			return (a[1] as Vector3).lerp(b[1], u)
	return Vector3.ZERO

func _turn(a, name: String, deg: Vector3) -> void:
	if deg == Vector3.ZERO or not a.bones.has(name):
		return
	var b: int = a.bones[name]
	var turn := Quaternion.from_euler(deg * (PI / 180.0))
	if a.rest_frame.has(b):
		var r: Quaternion = a.rest_frame[b]
		turn = r.inverse() * turn * r
	a.skel.set_bone_pose_rotation(b, a.skel.get_bone_pose_rotation(b) * turn)

static func _env(list: Array, now: float, open_t: float, close_t: float) -> float:
	var v := 0.0
	for s in list:
		var d: float = now - s[0]
		if d >= 0.0 and d < open_t:
			v = maxf(v, d / open_t * s[1])
		elif d >= open_t and d < open_t + close_t:
			v = maxf(v, (1.0 - (d - open_t) / close_t) * s[1])
	return v

func perform(now: float) -> void:
	t = now
	cue(now)
	for i in 4:
		var a = stage.acts[i]
		a.talking = 0.0                    # the generic 19 rad/s jaw flap is replaced by JAW below
		var habit: Dictionary = a.HABITS[i]
		if habit.bob > 0.0:
			_turn(a, "head", Vector3(-(1.0 - BOB_KEEP) * habit.bob * sin(a.clock * 5.2), 0, 0))
		for name in KEYS.get(i, {}):
			_turn(a, name, _key(KEYS[i][name], now))
		if a.bones.has("jaw"):
			var jb: int = a.bones["jaw"]
			var rest: Quaternion = a.loose.get(jb, a.skel.get_bone_rest(jb).basis.get_rotation_quaternion())
			var deg := _env(JAW.get(i, []), now, 0.06, 0.11)
			a.skel.set_bone_pose_rotation(jb, rest * Quaternion.from_euler(Vector3(deg * PI / 180.0, 0, 0)))
		if a.bones.has("eye0"):
			var shut := 0.0
			for bl in BLINKS.get(i, []):
				var d: float = now - bl[0]
				if d >= 0.0 and d <= bl[1]:
					shut = maxf(shut, 1.0 - absf(d / bl[1] * 2.0 - 1.0))
			for e in ["eye0", "eye1", "eye2"]:
				if a.bones.has(e):
					a.skel.set_bone_pose_scale(a.bones[e], Vector3(1, lerpf(1.0, 0.12, shut), 1))
	if lid != null and lid_shape >= 0:
		var d: float = now - VIG_SLOW_BLINK[0]
		if d >= 0.0 and d <= VIG_SLOW_BLINK[1]:
			var u: float = 1.0 - absf(d / VIG_SLOW_BLINK[1] * 2.0 - 1.0)
			lid.set_blend_shape_value(lid_shape, clampf(u * 1.6, 0.0, 1.0))
