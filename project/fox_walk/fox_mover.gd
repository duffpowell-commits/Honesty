extends Node3D
## Walks one cast fox to a spot on the floor: turns in place toward it, walks there, stops, and
## turns to face the way it was asked. An AnimationTree plays the baked walk / run / turn clips
## at full weight, slowed to match the fox's speed and turn rate, and crossfades to Idle (the
## GLB's own, untouched) only near a standstill, so planted paws stay put. Time comes in one delta
## for both the motion and the tree (manual tree updates), so behaviour doesn't change with frame rate.

signal arrived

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

const FADE_SPEED := 0.12   # m/s: below this Idle crossfades in; above it the walk plays alone
const SET_OFF := 0.81      # walk phase to start from: right paw mid-stance, left mid-swing
const FADE_TURN := 0.2
const STEP_TIME := 0.24    # s, one settle step back under the body
const STEP_LIFT := 0.045   # m, paw height at the middle of a settle step
const STEP_MIN := 0.012    # m, a paw nearer than this to its Idle spot doesn't bother stepping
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
	g.connect_node("output", 0, "turn")
	return g

## Walk to a floor point; then, if face_yaw is given, turn to it (radians, 0 = toward +Z).
func go_to(point: Vector3, face_yaw := NAN) -> void:
	target = Vector3(point.x, position.y, point.z)
	face = face_yaw
	done = false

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
		if dist > arrive_radius:
			err = wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI)
			var top: float = RUN.speed if hurry and dist > 1.5 else WALK.speed
			walk = minf(top, sqrt(2.0 * accel * maxf(dist - arrive_radius * 0.5, 0.0)))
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
				want_turn = clampf(err * 3.0, -TURN_RATE, TURN_RATE)
		elif settled:
			want_speed = walk
	speed = move_toward(speed, want_speed, accel * delta)
	yaw_rate = move_toward(yaw_rate, want_turn, turn_accel * delta)
	rotation.y += yaw_rate * delta
	position += Basis(Vector3.UP, rotation.y) * Vector3.BACK * speed * delta
	_apply()
	tree.advance(delta)
	_place_feet(delta)

func _apply() -> void:
	if speed > 0.0 and was_still:
		tree.set("parameters/set_off/seek_request", SET_OFF * WALK.period)
	was_still = speed <= 0.0
	if yaw_rate != 0.0 and was_square:
		tree.set("parameters/left_set/seek_request", SET_OFF * WALK.period)
		tree.set("parameters/right_set/seek_request", SET_OFF * WALK.period)
	was_square = yaw_rate == 0.0
	var go := clampf(speed / FADE_SPEED, 0.0, 1.0)
	tree.set("parameters/start/blend_amount", go)
	tree.set("parameters/pace/scale", clampf(speed / WALK.speed, 0.0, 1.0))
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
