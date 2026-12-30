extends RefCounted
## One fox's whole body in a fight: how he stands ready, and every move he makes, legs, hips, back, arms, head
## and tail. (Duff, Dec 30: "the foxes look great but they need combat animations". Until then a move was the arms
## and chest alone, over legs that never left their idle.) What each fox does is in fight_book.gd.
##
##   ready(true)            he takes his fighting stance and breathes in it
##   start("attack")        plays that move from however he stands now; false if he has none or motion is reduced
##   step(delta, reduced)   once a frame, after the rig's own clip has stepped and before Acting.apply
##
## The feet are held by two-bone legs, so a planted paw stays where it is whatever the hips do. A move only says where
## the body is over its own spot; arena.gd carries the spot itself across the ring while the paws are off the floor.
const Acting = preload("res://episode/acting.gd")
const Book = preload("res://campaign/fight_book.gd")

## A pose is one flat row of numbers, so two of them mix with a lerp:
const HIP := 0        # 3: metres right(+x is his left), up, forward
const HIP_TURN := 3   # 3: degrees leaning forward, turned to his left, tilted to his right
const CHEST := 6      # 3: the same, on top of the hips
const HEAD := 9       # 3: the same, on top of the chest
const ARM_L := 12     # 10: his left arm, the ten numbers of Acting._arm, forward meaning the way the fox faces
const ARM_R := 22     # 10
const FOOT_L := 32    # 5: metres from where the paw stands at rest, then toes down, toes out to his left
const FOOT_R := 37    # 5
const TAIL := 42      # 2: degrees down, to his left
const SPIN := 44      # 3: the whole fox about his middle: forward, to his left, to his right
const SIZE := 47
## The hips start a move and everything after them follows, a few hundredths late: that is what makes it a throw and
## not a slide. Seconds ahead (+) or behind (-) of the move's clock.
const LEAD := [[HIP, 6, 0.03], [CHEST, 3, 0.012], [HEAD, 3, -0.02], [ARM_L, 20, 0.0], [FOOT_L, 10, 0.03], [TAIL, 2, -0.07], [SPIN, 3, 0.0]]
const HELD := ["guard", "block", "down", "ko", "win"]      # these last until something else is asked of him
const MIDDLE := 0.95                                    # the height he spins about

var act                       # his Acting
var id := ""
var pivot: Node3D             # between his spot and his rig: what SPIN turns
var skel: Skeleton3D
var clip := ""                # the move being played, "" when he only stands
var at := 0.0
var length := 0.0
var keys := []                # [[seconds, easing, row], ...], the first one is how he stood when it began
var is_ready := false
var keep := false             # his guard is really up: after a blow on it he goes back behind it
var tired := 0.0              # nearly out: 0 to 1, how much of it shows
var spent := false
var breath := 0.0             # turns of his own rocking
var weight := 0.0             # how much of the legs is this and not the rig's own clip
var now := PackedFloat32Array()
var stance := PackedFloat32Array()
var clock := 0.0
var legs := []
var drag := Vector2.ZERO      # the tail lags behind the hips and swings past them
var drag_rate := Vector2.ZERO
var last_hip := Vector3.ZERO
var mine := false             # his arms and back are ours, not a gesture's
var catch := 1.0              # taking them over: 0 where the gesture had them, 1 where the move does
var caught := {}
var rows := {}                # move -> its keys as rows, built once

func _init(fox_id: String, fox_act, middle: Node3D) -> void:
	id = fox_id
	act = fox_act
	pivot = middle
	skel = act.skel
	stance = _row(Book.STANCE[id])
	now = stance.duplicate()
	clock = Book.STANCE.keys().find(id) * 0.77
	breath = clock * Book.BOB[id].pace
	for s in ["_l", "_r"]:
		var leg := {"m": 1.0 if s == "_l" else -1.0}
		for b in ["thigh", "calf", "foot"]:
			leg[b] = skel.find_bone(b + s)
			leg[b + "_rest"] = skel.get_bone_global_rest(leg[b])
		leg.upper = leg.thigh_rest.origin.distance_to(leg.calf_rest.origin)
		leg.lower = leg.calf_rest.origin.distance_to(leg.foot_rest.origin)
		leg.upper_from = Acting._facing(leg.calf_rest.origin - leg.thigh_rest.origin, Vector3.BACK).inverse()
		leg.lower_from = Acting._facing(leg.foot_rest.origin - leg.calf_rest.origin, Vector3.BACK).inverse()
		legs.append(leg)

## A pose from the book, as numbers. Whatever it doesn't name is as in the stance (or, for the stance, at rest).
func _row(p: Dictionary) -> PackedFloat32Array:
	var r := stance.duplicate()
	if r.is_empty():
		r.resize(SIZE)
	for part in [["hip", HIP], ["turn", HIP_TURN], ["chest", CHEST], ["head", HEAD], ["fl", FOOT_L], ["fr", FOOT_R], ["tail", TAIL], ["spin", SPIN]]:
		if p.has(part[0]):
			for k in p[part[0]].size():
				r[part[1] + k] = p[part[0]][k]
	for arm in [["al", ARM_L], ["ar", ARM_R]]:
		if p.has(arm[0]):
			var v = p[arm[0]]
			var ten := Acting._arm(Book.ARM[v] if v is String else v)
			for k in 10:
				r[arm[1] + k] = ten[k]
	return r

func has(move: String) -> bool:
	return Book.MOVES[id].has(move)

## What the arena needs to know about a move: "hit" (when it lands), "go" and "back" (when he leaves his spot and comes
## home, [from, to]), "hop" (how high), "len", "arcs" (what the strike draws in the air).
func facts(move: String) -> Dictionary:
	return Book.MOVES[id].get(move, {})

func ready(on: bool) -> void:
	is_ready = on

func start(move: String, reduced := false) -> bool:
	if reduced or not has(move) or act == null or act.arms.size() != 2 or act.mirror:
		if reduced:
			reset()
		return false
	if not rows.has(move):
		var out := []
		for k in Book.MOVES[id][move].keys:
			out.append([k[0], k[1], _row(k[2])])
		rows[move] = out
	_take()
	var from := now.duplicate()
	# A turn that ended all the way round is no turn at all.
	for k in 3:
		from[SPIN + k] = wrapf(from[SPIN + k], -180.0, 180.0)
	keys = [[0.0, "s", from]]
	keys.append_array(rows[move])
	clip = move
	at = 0.0
	length = facts(move).len
	act.gesture("")
	act.hold = 0.0
	act.queue = []
	return true

## His arms and back were somebody else's: go on from where they are.
func _take() -> void:
	if mine:
		return
	mine = true
	catch = 0.0
	caught = act.now.duplicate()
	for a in [["R", ARM_L], ["L", ARM_R]]:
		for k in 10:
			now[a[1] + k] = act.arm_is[a[0]][k]
	if act.pose_name != "":
		act.gesture("")

## Something of Acting's is asked of him: it takes his arms and back from where they are; his legs stay ready.
func release() -> void:
	clip = ""
	keys = []
	mine = false

## The held move is over: back to standing ready.
func end() -> void:
	clip = ""
	keys = []

## Over, or called off, at once.
func reset() -> void:
	release()
	now = stance.duplicate()
	weight = 0.0
	catch = 1.0
	caught = {}
	drag = Vector2.ZERO
	drag_rate = Vector2.ZERO
	if pivot != null:
		pivot.transform = Transform3D()
	if act != null:
		act.gesture("")
		act.hold = 0.0
		act.from = {}
		act.now = {}
		act.to = {}
		act.t = 1.0
		act.arm_front = 0.0
		for s in act.arm_is:
			act.arm_is[s] = act.arm_goal[s].duplicate()
			act.arm_rate[s].fill(0.0)

static func ease_by(how: String, w: float) -> float:
	match how:
		"i": return w * w * w                          # winds up, then goes
		"o": return 1.0 - pow(1.0 - w, 3.0)            # goes, then settles
		"x": return 1.0 - pow(1.0 - w, 5.0)            # a snap
		"l": return w
		"b":                                            # past it and back
			var c := 1.9
			return 1.0 + (c + 1.0) * pow(w - 1.0, 3.0) + c * pow(w - 1.0, 2.0)
	return w * w * (3.0 - 2.0 * w)

func _sample(t: float, from: int, count: int, out: PackedFloat32Array) -> void:
	var i := 0
	while i < keys.size() - 1 and t > keys[i + 1][0]:
		i += 1
	if i >= keys.size() - 1:
		for k in count:
			out[from + k] = keys[-1][2][from + k]
		return
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var w := ease_by(b[1], clampf((t - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0))
	for k in range(from, from + count):
		out[k] = lerpf(a[2][k], b[2][k], w)

## A paw that goes from one spot on the floor to another picks itself up on the way.
func _step_over(t: float, foot: int, pose: PackedFloat32Array) -> void:
	for i in keys.size() - 1:
		if t >= keys[i][0] and t <= keys[i + 1][0]:
			var a: PackedFloat32Array = keys[i][2]
			var b: PackedFloat32Array = keys[i + 1][2]
			var far := Vector2(b[foot] - a[foot], b[foot + 2] - a[foot + 2]).length()
			if a[foot + 1] < 0.1 and b[foot + 1] < 0.1 and far > 0.015:
				var w := ease_by(keys[i + 1][1], clampf((t - keys[i][0]) / maxf(keys[i + 1][0] - keys[i][0], 0.001), 0.0, 1.0))
				pose[foot + 1] += 4.0 * w * (1.0 - w) * clampf(far * 0.6, 0.035, 0.12)
			return

func step(delta: float, reduced: bool) -> void:
	if act == null:
		return
	if reduced or not is_finite(delta) or delta < 0.0:
		if weight > 0.0 or clip != "":
			reset()
		return
	clock += delta
	breath += delta * lerpf(Book.BOB[id].pace, Book.TIRED.pace, tired)
	var walking: bool = act.mover.has_method("state") and act.mover.state() != "idle"
	var want := 1.0 if clip != "" or (is_ready and not walking) else 0.0
	weight = move_toward(weight, want, delta * (9.0 if clip != "" else 5.0))
	if weight <= 0.0:
		if mine:                     # nothing left of the fight in him: Acting has all of him again
			mine = false
			act.gesture("")
		act.arm_front = move_toward(act.arm_front, 0.0, delta * 5.0)
		pivot.transform = Transform3D()
		return
	if clip == "" and act.pose_name == "" and want > 0.0:
		_take()
	var pose := now
	if clip != "":
		at += delta
		if clip == "win" and at > length:      # a win goes on: the last beats over and over
			at = facts(clip).loop + fmod(at - length, length - facts(clip).loop)
		for part in LEAD:
			_sample(clampf(at + part[2] * minf(1.0, at * 8.0), 0.0, length), part[0], part[1], pose)
		for foot in [FOOT_L, FOOT_R]:
			_step_over(clampf(at + 0.03 * minf(1.0, at * 8.0), 0.0, length), foot, pose)
		if at >= length and (clip not in HELD or (clip == "block" and not keep)):
			clip = ""
			keys = []
			for k in 3:
				pose[SPIN + k] = 0.0
	elif is_ready:
		tired = move_toward(tired, 1.0 if spent else 0.0, delta * 1.5)
		var to := _breathing()
		var w := 1.0 - exp(-10.0 * delta)
		for k in SIZE:
			pose[k] = lerpf(pose[k], to[k], w)
	now = pose
	_tail_drag(delta)
	_legs()
	_upper(delta)
	var turn := Basis.from_euler(Vector3(pose[SPIN], pose[SPIN + 1], pose[SPIN + 2]) * (PI / 180.0))
	var mid := Vector3(0, MIDDLE, 0)
	pivot.transform = Transform3D(turn, mid - turn * mid)

## Standing ready isn't standing still: he rocks on bent knees, each fox at his own pace.
func _breathing() -> PackedFloat32Array:
	var b: Dictionary = Book.BOB[id]
	var out := stance.duplicate()
	if clip in HELD:
		return out
	var t: Dictionary = Book.TIRED
	var s := sin(breath * TAU)
	var c := cos(breath * PI)      # half as fast: the weight goes from paw to paw
	out[HIP] += c * b.sway
	out[HIP + 1] += -absf(s) * b.dip
	out[HIP + 2] += s * b.sway * 0.5
	out[HIP_TURN + 1] += c * b.turn
	out[CHEST] += s * 1.2
	out[CHEST + 1] -= c * b.turn * 0.6
	out[HEAD + 1] -= c * b.turn * 0.4
	for arm in [ARM_L, ARM_R]:
		out[arm] += s * b.paws * (1.0 if arm == ARM_L else -1.0)
		out[arm + 2] += absf(s) * b.paws
		out[arm] += t.arms * tired
	for k in 3:
		out[HIP + k] += t.hip[k] * tired
		out[HIP_TURN + k] += t.turn[k] * tired
		out[CHEST + k] += (t.chest[k] + (t.heave * s if k == 0 else 0.0)) * tired
		out[HEAD + k] += (t.head[k] - (t.heave * 0.6 * s if k == 0 else 0.0)) * tired
	out[TAIL] += t.tail[0] * tired
	if b.get("feet", 0.0) > 0.0:          # Blitzo: never both paws down
		out[FOOT_L + 1] += maxf(0.0, s) * b.feet
		out[FOOT_R + 1] += maxf(0.0, -s) * b.feet
	return out

## The tail is behind whatever the hips did a moment ago, and swings on past.
func _tail_drag(delta: float) -> void:
	var hip := Vector3(now[HIP_TURN + 1], now[HIP + 1], now[HIP + 2])
	var v := (hip - last_hip) / maxf(delta, 0.001)
	last_hip = hip
	var goal := Vector2(clampf(v.y * 16.0, -34.0, 34.0), clampf(-v.x * 0.07, -38.0, 38.0))
	var left := minf(delta, 0.1)
	while left > 0.0:
		var h := minf(left, 1.0 / 60.0)
		left -= h
		drag_rate += (110.0 * (goal - drag) - 13.0 * drag_rate) * h
		drag += drag_rate * h

func _turned(b: int) -> Quaternion:
	var q := skel.get_bone_pose_rotation(b)
	var p := skel.get_bone_parent(b)
	return q if p < 0 else _turned(p) * q

static func _euler(r: PackedFloat32Array, i: int, k := 1.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(r[i], r[i + 1], r[i + 2]) * (PI / 180.0 * k))

func _legs() -> void:
	var pelvis := 0
	var base := skel.get_bone_pose(pelvis)
	var hips := Quaternion.IDENTITY.slerp(_euler(now, HIP_TURN), weight) * base.basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(pelvis, hips)
	skel.set_bone_pose_position(pelvis, base.origin + Vector3(now[HIP], now[HIP + 1], now[HIP + 2]) * weight)
	var root := skel.get_bone_pose(pelvis)
	for i in 2:
		var leg: Dictionary = legs[i]
		var f := FOOT_L if i == 0 else FOOT_R
		var joint: Vector3 = root * skel.get_bone_pose_position(leg.thigh)
		var paw: Vector3 = leg.foot_rest.origin + Vector3(now[f], now[f + 1], now[f + 2])
		var reach: float = (leg.upper + leg.lower) * 0.998
		var d := paw - joint
		var far := clampf(d.length(), absf(leg.upper - leg.lower) + 0.02, reach)
		d = d.normalized()
		# The knee points the way the paw does, half as much as the hips.
		var yaw := deg_to_rad(now[f + 4] * 0.6 + now[HIP_TURN + 1] * 0.4)
		var ahead := Vector3(sin(yaw), 0.12, cos(yaw))
		ahead = (ahead - d * ahead.dot(d)).normalized()
		var along: float = (leg.upper * leg.upper - leg.lower * leg.lower + far * far) / (2.0 * far)
		var knee: Vector3 = d * along + ahead * sqrt(maxf(leg.upper * leg.upper - along * along, 0.0))
		var shin: Vector3 = d * far - knee
		var upper: Quaternion = (Acting._facing(knee, ahead) * (leg.upper_from as Basis) * leg.thigh_rest.basis).get_rotation_quaternion()
		var lower: Quaternion = (Acting._facing(shin, ahead) * (leg.lower_from as Basis) * leg.calf_rest.basis).get_rotation_quaternion()
		var foot: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(now[f + 3]), deg_to_rad(now[f + 4]), 0)) * leg.foot_rest.basis.get_rotation_quaternion()
		_turn(leg.thigh, hips.inverse() * upper)
		_turn(leg.calf, upper.inverse() * lower)
		_turn(leg.foot, lower.inverse() * foot)

func _turn(b: int, to: Quaternion) -> void:
	skel.set_bone_pose_rotation(b, skel.get_bone_pose_rotation(b).slerp(to, weight) if weight < 1.0 else to)

## The back, the arms and the head go through Acting, which lays his breathing, his ears and his tail's own habit on top.
func _upper(delta: float) -> void:
	var low := skel.find_bone("spine_01")
	var p := _turned(skel.get_bone_parent(low))
	var bend := Quaternion.IDENTITY.slerp(_euler(now, CHEST, 0.45), weight)
	skel.set_bone_pose_rotation(low, p.inverse() * bend * p * skel.get_bone_pose_rotation(low))
	act.arm_front = move_toward(act.arm_front, weight if mine else 0.0, delta * 8.0)
	if not mine:                     # a gesture has them: only his legs are still in the fight
		for k in 6:
			now[CHEST + k] = lerpf(now[CHEST + k], 0.0, 1.0 - exp(-8.0 * delta))
		return
	catch = move_toward(catch, 1.0, delta * 9.0)
	var tail := Vector2(now[TAIL], now[TAIL + 1]) + drag
	var to := {"chest": _three(CHEST, 0.55), "head": _three(HEAD, 1.0),
		"tail": Vector3(tail.x, tail.y, 0) * weight, "brush": Vector3(tail.x * 0.6, tail.y * 0.8, 0) * weight}
	act.from = {}
	act.to = act._mix(caught, to, catch) if catch < 1.0 else to
	act.t = 1.0
	for a in [["R", ARM_L], ["L", ARM_R]]:
		var v := now.slice(a[1], a[1] + 10)
		act.arm_is[a[0]] = v
		act.arm_goal[a[0]] = v.duplicate()
		act.arm_rate[a[0]].fill(0.0)

func _three(i: int, k: float) -> Vector3:
	return Vector3(now[i], now[i + 1], now[i + 2]) * k * weight
