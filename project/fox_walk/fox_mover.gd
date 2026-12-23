extends Node3D
## Walks one cast fox to a spot on the floor: turns in place toward it, walks there, stops, and
## turns to face the way it was asked. An AnimationTree plays the baked walk / run / turn clips
## at full weight, slowed to match the fox's speed and turn rate, and crossfades to Idle (the
## GLB's own, untouched) only near a standstill, so planted paws stay put. Time comes in one delta
## for both the motion and the tree (manual tree updates), so behaviour doesn't change with frame rate.

signal arrived
signal emote_finished

const FoxGait = preload("res://fox_walk/fox_gait.gd")
const WALK: Dictionary = FoxGait.GAITS["walk"]
const RUN: Dictionary = FoxGait.GAITS["run"]
const TURN_RATE: float = FoxGait.GAITS["turn_left"]["turn_rate"]

@export var hurry := false               # run instead of walk on long legs
@export var accel := 1.6                 # m/s per second, speeding up and slowing down
@export var turn_accel := deg_to_rad(400.0)
@export var steer_rate := deg_to_rad(24.0)  # most heading change while walking (deg/s)
@export var stop_to_turn := deg_to_rad(28.0) # a bigger heading error stops the fox to turn
@export var arrive_radius := 0.03
@export var corner_radius := 0.25        # on a path, turn for the next point this far from a corner
@export var plant_feet := true            # pin each stance toe to the floor while walking or turning

const FADE_SPEED := 0.12   # m/s: below this Idle crossfades in; above it the walk plays alone
const SET_OFF := 0.81      # walk phase to start from: right paw mid-stance, left mid-swing
const FADE_TURN := 0.2
const STEP_TIME := 0.24    # s, one settle step back under the body
const STEP_LIFT := 0.045   # m, paw height at the middle of a settle step
const STEP_MIN := 0.045   # m, a paw nearer than this to its Idle spot stays put (the walk stance is 3 cm narrower than Idle)
const RELEASE_TIME := 0.1 # s, a held paw catching up with the clip once it's off the floor
const STEP_TURN := deg_to_rad(5.0)  # ...unless it's turned or tipped more than this from it     # share of the turn rate below which Idle crossfades back in

var fox: Node3D
var tree := AnimationTree.new()
var speed := 0.0
var yaw_rate := 0.0
var target := Vector3.INF
var face := NAN
var done := true
var skel: Skeleton3D
var sole_y := 0.0
var was_still := true
var was_square := true
var idle_weight := 1.0
var settled := true
var locks: Array = [null, null]          # world transform a grounded paw is held at while settling
var stepping: Array[float] = [-1.0, -1.0] # 0..1 through a settle step, -1 when not stepping
var last: Array[Transform3D] = [Transform3D(), Transform3D()]  # each paw as last placed (world)
var last_down: Array[bool] = [false, false]
var hold: Array[float] = [0.0, 0.0]      # how much a held paw overrides the clip
var step_from: Array[Transform3D] = [Transform3D(), Transform3D()]
var path: Array[Vector3] = []             # points still to pass after `target`, last one stops
var plant: Array = [null, null]           # world toe point a stance paw is pinned to while moving
var plant_w: Array[float] = [0.0, 0.0]
var emoting := false
var phase := 0.0           # where the walk clip is in its cycle (0..1), tracked alongside the tree
var stretch := 1.0         # stride length scale on the last steps, so the fox stops in phase
@export var land_in_phase := true   # time the last strides so a stop needs no settle step

## Takes a fox instance (one of the cast GLBs) and its baked gait library.
func setup(fox_scene: Node3D, gait: AnimationLibrary) -> void:
	fox = fox_scene
	add_child(fox)
	var player: AnimationPlayer = fox.find_children("*", "AnimationPlayer", true, false)[0]
	player.add_animation_library("gait", gait)
	player.stop()
	skel = fox.find_children("*", "Skeleton3D", true, false)[0]
	var foot := skel.find_bone("footL")
	sole_y = skel.get_bone_global_rest(foot).origin.y + FoxGait.TOE.y
	tree.tree_root = _graph()
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	fox.add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.active = true
	_apply()
	tree.advance(0.0)

static func _clip(name: String, loop := true) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = name
	if loop:
		# Idle ships unlooped in the GLB; loop it here without touching the clip itself.
		node.use_custom_timeline = true
		node.loop_mode = Animation.LOOP_LINEAR
		node.stretch_time_scale = true
		node.timeline_length = 0.0
	return node

func _graph() -> AnimationNodeBlendTree:
	var g := AnimationNodeBlendTree.new()
	# Walk and run share one stride cycle; past walking speed the blend leans toward run.
	var stride := AnimationNodeBlendSpace1D.new()
	stride.sync_mode = AnimationNodeBlendSpace1D.SYNC_MODE_CYCLIC_MUTABLE
	stride.min_space = 1.0
	stride.max_space = RUN.speed / WALK.speed
	stride.add_blend_point(_clip("gait/walk", false), 1.0, -1, "walk")
	stride.add_blend_point(_clip("gait/run", false), RUN.speed / WALK.speed, -1, "run")
	var idle := _clip("Idle")
	var player: AnimationPlayer = fox.find_children("*", "AnimationPlayer", true, false)[0]
	idle.timeline_length = player.get_animation("Idle").length
	g.add_node("idle", idle)
	g.add_node("stride", stride)
	# Below walking speed the walk plays slower instead of fading toward Idle: a weight blend of
	# two poses isn't a pose whose paws are on the floor, but a slowed walk still is.
	g.add_node("pace", AnimationNodeTimeScale.new())
	# Each start begins the walk where one paw is flat under the fox and the other is in the air,
	# so fading in from Idle lifts a paw rather than sliding one along the floor.
	g.add_node("set_off", AnimationNodeTimeSeek.new())
	g.add_node("start", AnimationNodeBlend2.new())
	g.add_node("turn_left", _clip("gait/turn_left", false))
	g.add_node("turn_right", _clip("gait/turn_right", false))
	g.add_node("left_pace", AnimationNodeTimeScale.new())
	g.add_node("right_pace", AnimationNodeTimeScale.new())
	g.add_node("left_set", AnimationNodeTimeSeek.new())
	g.add_node("right_set", AnimationNodeTimeSeek.new())
	g.add_node("turn", AnimationNodeBlend3.new())
	g.connect_node("pace", 0, "stride")
	g.connect_node("start", 0, "idle")
	g.connect_node("set_off", 0, "pace")
	g.connect_node("start", 1, "set_off")
	g.connect_node("left_pace", 0, "turn_left")
	g.connect_node("right_pace", 0, "turn_right")
	g.connect_node("left_set", 0, "left_pace")
	g.connect_node("right_set", 0, "right_pace")
	g.connect_node("turn", 0, "right_set")
	g.connect_node("turn", 1, "start")
	g.connect_node("turn", 2, "left_set")
	# Emotes (the GLB's own clips, e.g. Celebrate) play once over everything, standing still.
	var emote := AnimationNodeOneShot.new()
	emote.fadein_time = 0.2
	emote.fadeout_time = 0.3
	g.add_node("emote", emote)
	g.add_node("emote_clip", _clip("Celebrate", false))
	g.connect_node("emote", 0, "turn")
	g.connect_node("emote", 1, "emote_clip")
	g.connect_node("output", 0, "emote")
	return g

## Walk to a floor point; then, if face_yaw is given, turn to it (radians, 0 = toward +Z).
func go_to(point: Vector3, face_yaw := NAN) -> void:
	path.clear()
	target = Vector3(point.x, position.y, point.z)
	face = face_yaw
	done = false

## Walk through each point in turn without stopping at the corners (a corner sharper than
## `stop_to_turn` still stops to turn), stop on the last, then face face_yaw if given.
func follow(points: Array, face_yaw := NAN) -> void:
	if points.is_empty():
		return
	go_to(points[0], face_yaw)
	for k in range(1, points.size()):
		path.append(Vector3(points[k].x, position.y, points[k].z))

## Turn in place to a heading (radians, 0 = toward +Z).
func face_to(yaw: float) -> void:
	go_to(position, yaw)

## Stop where the fox is: it slows down over its normal braking distance and stands.
func stop() -> void:
	path.clear()
	done = true

## Put the fox straight on a spot, standing (loading a scene, reduced motion). No walk.
func snap_to(point: Vector3, yaw: float) -> void:
	path.clear()
	position = Vector3(point.x, position.y, point.z)
	rotation.y = yaw
	target = position
	face = yaw
	done = true
	speed = 0.0
	yaw_rate = 0.0
	was_still = true
	was_square = true
	for i in 2:
		locks[i] = null
		stepping[i] = -1.0
		hold[i] = 0.0
		last_down[i] = false
		plant[i] = null
		plant_w[i] = 0.0
	settled = true
	if fox != null:
		_apply()
		tree.advance(0.0)
		_place_feet(0.0)

## Play one of the GLB's own clips once (Celebrate), only while standing; false if it can't now.
func emote(clip := "Celebrate") -> bool:
	if fox == null or not done or speed > 0.0 or yaw_rate != 0.0 or not settled or emoting:
		return false
	var node: AnimationNodeAnimation = (tree.tree_root as AnimationNodeBlendTree).get_node("emote_clip")
	node.animation = clip
	tree.set("parameters/emote/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	emoting = true
	return true

## Cuts an emote short (the crew's watchdog). No emote_finished: the caller decides what's next.
func end_emote() -> void:
	if not emoting:
		return
	emoting = false
	if fox != null:
		tree.set("parameters/emote/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)

## What the fox is doing now: idle, turn, walk, run, settle or emote.
func state() -> String:
	if emoting:
		return "emote"
	if speed > WALK.speed * 1.05:
		return "run"
	if speed > 0.0:
		return "walk"
	if yaw_rate != 0.0:
		return "turn"
	if not settled:
		return "settle"
	return "idle"

## True while the fox still has somewhere to go, a turn to finish, paws to settle or an emote on.
func busy() -> bool:
	return not done or speed > 0.0 or yaw_rate != 0.0 or not settled or emoting

func _process(delta: float) -> void:
	step(delta)

## One update. Public so tests can drive it at any rate.
func step(delta: float) -> void:
	if fox == null:
		return
	var want_speed := 0.0
	var want_turn := 0.0
	if not done:
		var to := target - position
		to.y = 0.0
		var dist := to.length()
		var err := 0.0
		var walk := 0.0
		# A gentle corner is cut at corner_radius; a sharp one (it stops there to turn) is walked to.
		if not path.is_empty() and dist < (corner_radius if _bend(target, path[0], to) < stop_to_turn \
				else arrive_radius * 2.0):
			target = path.pop_front()
			to = target - position
			to.y = 0.0
			dist = to.length()
		# How far until the fox next has to stand still: the end, or the first sharp corner.
		var remaining := dist
		var prev := target
		var heading := to
		var stops_at_corner := false
		for p in path:
			if _bend(prev, p, heading) >= stop_to_turn:
				stops_at_corner = true
				break
			heading = p - prev
			remaining += Vector2(heading.x, heading.z).length()
			prev = p
		stretch = _stretch(remaining) if land_in_phase and (path.is_empty() or stops_at_corner) else 1.0
		if dist > arrive_radius:
			err = wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI)
			var top: float = RUN.speed if hurry and remaining > 1.5 else WALK.speed
			walk = minf(top, sqrt(2.0 * accel * maxf(remaining - arrive_radius * 0.5, 0.0)))
		elif not is_nan(face):
			err = wrapf(face - rotation.y, -PI, PI)
		if dist <= arrive_radius and (is_nan(face) or absf(err) < deg_to_rad(1.0)) and speed <= 0.0 \
				and yaw_rate == 0.0:
			done = true
			arrived.emit()
		elif speed > 0.0:
			# On the move: a gentle steer, and stop first if the heading is badly off.
			if absf(err) < stop_to_turn:
				want_speed = walk
			want_turn = clampf(err * 3.0, -steer_rate, steer_rate)
		elif yaw_rate != 0.0 or (settled and absf(err) >= deg_to_rad(3.0)):
			# Turning in place, the turn clip at up to its own rate; square once within half a degree.
			if absf(err) >= deg_to_rad(0.5):
				# Full rate, easing off just in time to stop square (not a slow exponential tail).
				want_turn = signf(err) * minf(absf(TURN_RATE), sqrt(2.0 * turn_accel * 0.8 * absf(err)))
		elif settled:
			want_speed = walk
	if done:
		stretch = 1.0
	speed = move_toward(speed, want_speed, accel * delta)
	yaw_rate = move_toward(yaw_rate, want_turn, turn_accel * delta)
	rotation.y = wrapf(rotation.y + yaw_rate * delta, -PI, PI)
	position += Basis(Vector3.UP, rotation.y) * Vector3.BACK * speed * delta
	_apply()
	if speed > 0.0:
		phase = fposmod(phase + delta * clampf(speed / WALK.speed, 0.0, 1.0) * stretch / WALK.period, 1.0)
	tree.advance(delta)
	if emoting and not tree.get("parameters/emote/active"):
		emoting = false
		emote_finished.emit()
	_place_feet(delta)

func _apply() -> void:
	if speed > 0.0 and was_still:
		tree.set("parameters/set_off/seek_request", SET_OFF * WALK.period)
		phase = SET_OFF
	was_still = speed <= 0.0
	if yaw_rate != 0.0 and was_square:
		tree.set("parameters/left_set/seek_request", SET_OFF * WALK.period)
		tree.set("parameters/right_set/seek_request", SET_OFF * WALK.period)
	was_square = yaw_rate == 0.0
	var go := clampf(speed / FADE_SPEED, 0.0, 1.0)
	tree.set("parameters/start/blend_amount", go)
	tree.set("parameters/pace/scale", clampf(speed / WALK.speed, 0.0, 1.0) * stretch)
	tree.set("parameters/stride/blend_position", clampf(speed / WALK.speed, 1.0, RUN.speed / WALK.speed))
	# The turn clip only shows turning in place; a steer on the move is the walk's own.
	var spin := absf(yaw_rate) / TURN_RATE
	var amount := clampf(spin / FADE_TURN, 0.0, 1.0) * (1.0 - go)
	tree.set("parameters/turn/blend_amount", amount * signf(yaw_rate))
	idle_weight = (1.0 - go) * (1.0 - amount)
	tree.set("parameters/left_pace/scale", clampf(spin, 0.0, 1.0))
	tree.set("parameters/right_pace/scale", clampf(spin, 0.0, 1.0))

## Paws on the floor, after each tree update.
## While the fox eases into Idle (stopping, or ending a turn), a paw that's on the floor is held
## where it is instead of being dragged along by the blend; setting off again, it stays held until
## the clip lifts it. Once the fox stands still, each held
## paw that isn't under the body steps back to its Idle spot, one at a time, and only then is the
## fox `settled` and free to set off again. Last, any toe or heel below the floor lifts its ankle
## (blends aren't solved poses), and each leg is re-bent with the smallest swing that keeps its twist.
func _place_feet(delta: float) -> void:
	var to_skel := skel.global_transform.affine_inverse()
	var still := idle_weight >= 1.0
	var homes: Array[Transform3D] = [Transform3D(), Transform3D()]
	for i in 2:
		var foot_g := skel.get_bone_global_pose(skel.find_bone(FoxGait.LEGS[i][2]))
		var home: Transform3D = skel.global_transform * foot_g
		homes[i] = home
		var want := foot_g
		var grounded := _sole(foot_g) < sole_y + 0.006
		if stepping[i] >= 0.0:
			stepping[i] = minf(stepping[i] + delta / STEP_TIME, 1.0)
			var s := FoxGait.ease3(stepping[i])
			var at := step_from[i].interpolate_with(home, s)
			at.origin.y += STEP_LIFT * sin(PI * s)
			locks[i] = at
			if stepping[i] >= 1.0:
				stepping[i] = -1.0
				locks[i] = home
		elif locks[i] == null:
			if idle_weight > 0.0 and grounded:
				# Hold it where it was last frame: this frame's pose already has some Idle in it.
				locks[i] = last[i] if last_down[i] else home
				hold[i] = 1.0
		elif idle_weight > 0.0:
			hold[i] = 1.0
		elif _sole(foot_g) > sole_y + 0.015 or hold[i] < 1.0:
			# Back on the move: the paw stays put until the clip lifts it, then catches up in the air.
			hold[i] = move_toward(hold[i], 0.0, delta / RELEASE_TIME)
			if hold[i] <= 0.0:
				locks[i] = null
		if locks[i] != null:
			want = foot_g.interpolate_with(to_skel * (locks[i] as Transform3D), FoxGait.ease3(hold[i]))
			if hold[i] < 1.0 and stepping[i] < 0.0:
				# Letting go: the paw rises with the clip first and catches up across in the air,
				# rather than skidding the last few centimetres along the floor.
				var w := FoxGait.ease3(hold[i])
				want.origin.y = lerpf(foot_g.origin.y, want.origin.y, w * w * w)
			plant[i] = null
			plant_w[i] = 0.0
		elif plant_feet:
			want = _planted(i, foot_g, home, grounded, delta)
		_solve_leg(i, want.origin, want.basis)
		var placed := skel.get_bone_global_pose(skel.find_bone(FoxGait.LEGS[i][2]))
		last[i] = skel.global_transform * placed
		last_down[i] = _sole(placed) < sole_y + 0.006
	# Standing: step the paw that's farthest from its Idle spot, then the other.
	settled = still
	if still and stepping[0] < 0.0 and stepping[1] < 0.0:
		var far := -1
		var far_d := 0.0
		for i in 2:
			if locks[i] == null:
				continue
			var lock: Transform3D = locks[i]
			var d := _flat(lock.origin - homes[i].origin)
			var turn := lock.basis.get_rotation_quaternion().angle_to(homes[i].basis.get_rotation_quaternion())
			if (d > STEP_MIN or turn > STEP_TURN) and d + turn * 0.1 > far_d:
				far = i
				far_d = d + turn * 0.1
		if far >= 0:
			stepping[far] = 0.0
			step_from[far] = locks[far]
			settled = false
	elif stepping[0] >= 0.0 or stepping[1] >= 0.0:
		settled = false

## Walking or turning: a paw that touches down keeps its toe where it landed (the clip's own heel
## roll still plays about it) until the clip lifts it, then catches up in the air. Steering and the
## clips' small speed mismatches would otherwise drag a planted paw along the floor.
func _planted(i: int, foot_g: Transform3D, home: Transform3D, grounded: bool, delta: float) -> Transform3D:
	var toe := home * FoxGait.TOE
	if grounded and plant[i] == null:
		plant[i] = toe
		plant_w[i] = 1.0
	elif grounded and plant_w[i] < 1.0:
		# Back down while letting go (a run's toe-off dips): pin it again where it is now.
		var held: Vector3 = plant[i]
		plant[i] = toe.lerp(Vector3(held.x, toe.y, held.z), FoxGait.ease3(plant_w[i]))
		plant_w[i] = 1.0
	elif plant[i] != null and not grounded and _sole(foot_g) > sole_y + 0.015:
		plant_w[i] = move_toward(plant_w[i], 0.0, delta / RELEASE_TIME)
		if plant_w[i] <= 0.0:
			plant[i] = null
	if plant[i] == null:
		return foot_g
	var pinned: Vector3 = plant[i]
	var shift := Vector3(pinned.x - toe.x, 0.0, pinned.z - toe.z) * FoxGait.ease3(plant_w[i])
	var to_skel := skel.global_transform.affine_inverse()
	return to_skel * Transform3D(home.basis, home.origin + shift)

## On the last stride or so, lengthen or shorten the steps a little so the walk reaches the
## stop at its set-off phase (one paw flat under the fox, the other passing it in the air) and
## the fox stands without a settle step. Only at walking pace; a run comes down to a walk first.
## Heading change at `corner` from travelling along `coming` to heading for `next`, radians.
static func _bend(corner: Vector3, next: Vector3, coming: Vector3) -> float:
	var out := next - corner
	if Vector2(out.x, out.z).length() < 0.001 or Vector2(coming.x, coming.z).length() < 0.001:
		return 0.0
	return absf(Vector2(coming.x, coming.z).angle_to(Vector2(out.x, out.z)))

func _stretch(remaining: float) -> float:
	var stride: float = WALK.speed * WALK.period
	if speed <= 0.0 or speed > WALK.speed * 1.01 or remaining > stride * 1.5 or remaining < 0.02:
		return stretch if speed > 0.0 and remaining < 0.02 else 1.0
	var end := phase + remaining / stride
	# Good stopping phases come every half cycle (either paw can be the one under the fox).
	var good: float = SET_OFF + 0.5 * round((end - SET_OFF) / 0.5)
	return clampf(1.0 + (good - end) / (remaining / stride), 0.8, 1.25)

static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

func _sole(foot_g: Transform3D) -> float:
	return minf((foot_g * FoxGait.TOE).y, (foot_g * FoxGait.HEEL).y)

## Two-bone IK: the leg's ankle to `ankle` (skeleton space), the paw keeping `foot_basis`, lifted
## if a toe or heel would be under the floor.
func _solve_leg(i: int, ankle: Vector3, foot_basis: Basis) -> void:
	var leg: Array = FoxGait.LEGS[i]
	var hip_i := skel.find_bone(leg[0])
	var knee_i := skel.find_bone(leg[1])
	var foot_i := skel.find_bone(leg[2])
	var thigh_g := skel.get_bone_global_pose(hip_i)
	var shin_g := skel.get_bone_global_pose(knee_i)
	var foot_g := skel.get_bone_global_pose(foot_i)
	var low := _sole(Transform3D(foot_basis, ankle))
	if low < sole_y:
		ankle.y += sole_y - low
	if ankle.distance_to(foot_g.origin) < 1e-5:
		return
	var h := thigh_g.origin
	var knee := shin_g.origin
	var l1 := h.distance_to(knee)
	var l2 := knee.distance_to(foot_g.origin)
	var d := clampf(h.distance_to(ankle), absf(l1 - l2) + 1e-4, (l1 + l2) * 0.9995)
	var dir := (ankle - h).normalized()
	var bend := knee - h
	var perp := (bend - bend.dot(dir) * dir).normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var new_knee := h + dir * along + perp * sqrt(maxf(l1 * l1 - along * along, 0.0))
	var new_ankle := new_knee + (h + dir * d - new_knee).normalized() * l2
	var thigh_b := Basis(Quaternion((knee - h).normalized(), (new_knee - h).normalized())) * thigh_g.basis
	var shin_b := Basis(Quaternion((foot_g.origin - knee).normalized(), (new_ankle - new_knee).normalized())) * shin_g.basis
	var parent_b := skel.get_bone_global_pose(skel.get_bone_parent(hip_i)).basis
	skel.set_bone_pose_rotation(hip_i, (parent_b.inverse() * thigh_b).get_rotation_quaternion())
	skel.set_bone_pose_rotation(knee_i, (thigh_b.inverse() * shin_b).get_rotation_quaternion())
	skel.set_bone_pose_rotation(foot_i, (shin_b.inverse() * foot_basis).get_rotation_quaternion())
