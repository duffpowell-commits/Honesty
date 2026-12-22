extends Node3D
## Mover for a fox on an approved 25-bone rig (T-057, four-fox opening): Torque, Claude and Blitzo, and all
## the crew in the campaign. Same calls as the cast mover and the Vig mover, so the crew drives it
## unchanged. Nothing about the rig is re-baked or re-rigged: it plays the rig's own clips.
##
## A hand-built fox carries its own `idle` and `walk`: it stands on the first and walks with the second
## while this node travels (one movement owner, as for Vig). A rig with only its talking idle stands on
## that, looped back and forth, and a move is a cut: the fox is put on the next spot facing the right way.
## `setup(..., library)` with `walk_inplace` / `idle_inplace` in it replaces either clip.
## The floor offset is measured from the rig itself: the lowest ankle in its own idle, plus the
## ankle's height above the sole in the rest pose, so the paws stand on the floor.

signal arrived
signal emote_finished

const BLEND := 0.25
const TURN_RATE := deg_to_rad(90.0)
const PACE := 0.94             # m/s a fox walks, the same as Vig
const HURRY := 1.3             # how much brisker he walks when hurried
const HURRY_TURN := 1.7        # and turns
const QUICK := 2.4             # the most a stride is hurried along when something else carries the fox

@export var hurry := false
@export var accel := 1.6
@export var turn_accel := deg_to_rad(400.0)
@export var steer_rate := deg_to_rad(40.0)
@export var stop_to_turn := deg_to_rad(28.0)
@export var arrive_radius := 0.03
@export var corner_radius := 0.25

var fox: Node3D
var skel: Skeleton3D
var player: AnimationPlayer
var rig: Node3D
var ground := Node3D.new()
var floor_y := 0.0
var idle_clip := ""
var walk_clip := ""            # "" on a rig that has none
var walk_speed := PACE
var stride := PACE             # m/s the walk clip's own feet cover, so they keep to the ground
var carried := 0.0             # m/s this fox is being moved by its parent: it steps along (the campaign's ring)
var speed := 0.0
var yaw_rate := 0.0
var target := Vector3.INF
var face := NAN
var done := true
var settled := true
var emoting := false
var cine := false
var path: Array[Vector3] = []
var clip := ""
var settle_left := 0.0
var cut_pending := false
var cuts := 0                  # moves made as a cut (tests)

## `library` (optional): an AnimationLibrary with walk_inplace / idle_inplace on this rig, when delivered.
func setup(fox_scene: Node3D, library = null) -> void:
	fox = fox_scene
	add_child(fox)
	add_child(ground)
	player = fox.find_children("*", "AnimationPlayer", true, false)[0]
	player.deterministic = false
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	skel = fox.find_children("*", "Skeleton3D", true, false)[0]
	rig = skel.get_parent()
	idle_clip = "talk_kinemiq" if player.has_animation("talk_kinemiq") else player.get_animation_list()[0]
	if player.has_animation("idle"):
		# A hand-built fox stands on his own idle. The talking clip holds the arms out, palms up, the whole time.
		idle_clip = "idle"
		player.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	if player.has_animation("walk"):
		walk_clip = "walk"
		player.get_animation("walk").loop_mode = Animation.LOOP_LINEAR
		stride = _measure_stride()
	if library is AnimationLibrary:
		player.add_animation_library("delivered", library)
		if library.has_animation("idle_inplace"):
			idle_clip = "delivered/idle_inplace"
		if library.has_animation("walk_inplace"):
			walk_clip = "delivered/walk_inplace"
			stride = PACE
	var idle := player.get_animation(idle_clip)
	if idle.loop_mode == Animation.LOOP_NONE:
		# The rig's talking idle ships unlooped and doesn't end where it starts: play it back and forth.
		idle.loop_mode = Animation.LOOP_PINGPONG
	floor_y = _measure_floor(idle)
	_floor_rig()
	_loop(idle_clip, 0.0)
	player.advance(0.0)
	_follow_ground()

## Height of the rig's origin above the floor that puts its lowest paw on the floor during its idle.
func _measure_floor(idle: Animation) -> float:
	var lowest := INF
	var mesh_bottom := INF
	for mi in fox.find_children("*", "MeshInstance3D", true, false):
		mesh_bottom = minf(mesh_bottom, (mi as MeshInstance3D).get_aabb().position.y)
	var foot_rest := INF
	for b in ["foot_l", "foot_r"]:
		foot_rest = minf(foot_rest, skel.get_bone_global_rest(skel.find_bone(b)).origin.y)
	var sole := foot_rest - mesh_bottom          # ankle above the sole, from the rest pose
	player.play(idle_clip)
	var steps := maxi(2, int(idle.length * 30.0))
	for k in steps:
		player.seek(minf(k / 30.0, idle.length), true)
		player.advance(0.0)
		for b in ["foot_l", "foot_r"]:
			lowest = minf(lowest, _global_pose(skel.find_bone(b)).origin.y)
	return sole - lowest

## How fast the planted foot of the walk clip goes back under the fox, in metres a second.
func _measure_stride() -> float:
	var length: float = player.get_animation(walk_clip).length
	var feet := [skel.find_bone("foot_l"), skel.find_bone("foot_r")]
	var was := []
	var back: Array[float] = []
	player.play(walk_clip)
	for k in 33:
		player.seek(length * k / 32.0, true)
		player.advance(0.0)
		var at := feet.map(func(b): return _global_pose(b).origin)
		if not was.is_empty():
			var down: int = 0 if at[0].y < at[1].y else 1
			back.append((was[down].z - at[down].z) * 32.0 / length)
		was = at
	back.sort()
	return maxf(back[back.size() / 2], 0.2)

func _global_pose(b: int) -> Transform3D:
	var t := skel.get_bone_pose(b)
	var p := skel.get_bone_parent(b)
	return t if p < 0 else _global_pose(p) * t

func go_to(point: Vector3, face_yaw := NAN) -> void:
	path.clear()
	target = Vector3(point.x, position.y, point.z)
	face = face_yaw
	done = false
	cut_pending = walk_clip == ""

func follow(points: Array, face_yaw := NAN) -> void:
	if points.is_empty():
		return
	go_to(points[-1] if walk_clip == "" else points[0], face_yaw)
	if walk_clip != "":
		for k in range(1, points.size()):
			path.append(Vector3(points[k].x, position.y, points[k].z))

func face_to(yaw: float) -> void:
	go_to(position, yaw)

func stop() -> void:
	path.clear()
	cut_pending = false
	done = true

func snap_to(point: Vector3, yaw: float) -> void:
	path.clear()
	position = Vector3(point.x, position.y, point.z)
	rotation.y = yaw
	target = position
	face = yaw
	done = true
	cut_pending = false
	speed = 0.0
	yaw_rate = 0.0
	settled = true
	if fox != null:
		_floor_rig()
		_follow_ground()

func emote(_clip := "Celebrate") -> bool:
	return false

func end_emote() -> void:
	emoting = false

func finish_cinematic() -> void:
	pass

func state() -> String:
	if speed > 0.0 or carried > 0.0:
		return "walk"
	if yaw_rate != 0.0:
		return "turn"
	if not settled:
		return "settle"
	return "idle"

func busy() -> bool:
	return not done or speed > 0.0 or yaw_rate != 0.0 or not settled

func body_position() -> Vector3:
	return ground.global_position

func _process(delta: float) -> void:
	step(delta)

func step(delta: float) -> void:
	if fox == null:
		return
	if cut_pending:
		# No walk clip on this rig: the move is a cut, never a slide.
		cut_pending = false
		position = target
		if not is_nan(face):
			rotation.y = face
		cuts += 1
		done = true
		arrived.emit()
	elif not done and walk_clip != "":
		_walk(delta)
	elif not done:
		done = true
		arrived.emit()
	elif done and (speed > 0.0 or yaw_rate != 0.0):
		_brake(delta)
	var moving := speed > 0.0 or yaw_rate != 0.0 or (carried > 0.0 and walk_clip != "")
	if moving:
		_loop(walk_clip, BLEND)
		# The stride keeps pace with the ground; turning in place steps at up to two thirds pace.
		player.speed_scale = clampf(maxf(maxf(speed, carried) / stride, absf(yaw_rate) / TURN_RATE * 0.66), 0.25, QUICK)
		settled = false
		settle_left = BLEND
	else:
		if clip != idle_clip:
			_loop(idle_clip, BLEND)
		player.speed_scale = 1.0
		settle_left = maxf(0.0, settle_left - delta)
		settled = settle_left <= 0.0
	player.advance(delta)
	_floor_rig()
	_follow_ground()

## The same travel as the Vig mover.
func _walk(delta: float) -> void:
	var brisk := HURRY if hurry else 1.0
	var want_speed := 0.0
	var want_turn := 0.0
	var to := target - position
	to.y = 0.0
	var dist := to.length()
	if not path.is_empty() and dist < corner_radius:
		target = path.pop_front()
		to = target - position
		to.y = 0.0
		dist = to.length()
	var remaining := dist
	var prev := target
	for p in path:
		remaining += Vector2(p.x - prev.x, p.z - prev.z).length()
		prev = p
	var err := 0.0
	var walk := 0.0
	if dist > arrive_radius:
		err = wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI)
		walk = minf(walk_speed * brisk, sqrt(2.0 * accel * maxf(remaining - arrive_radius * 0.5, 0.0)))
	elif not is_nan(face):
		err = wrapf(face - rotation.y, -PI, PI)
	if dist <= arrive_radius and (is_nan(face) or absf(err) < deg_to_rad(1.0)) and speed <= 0.0 and yaw_rate == 0.0:
		done = true
		arrived.emit()
	elif speed > 0.0:
		if absf(err) < stop_to_turn:
			want_speed = walk
		want_turn = clampf(err * 3.0, -steer_rate, steer_rate)
	elif yaw_rate != 0.0 or absf(err) >= deg_to_rad(1.0 if dist <= arrive_radius else 3.0):      # on the spot, down to what counts as facing it
		if absf(err) >= deg_to_rad(0.5):
			want_turn = signf(err) * minf(TURN_RATE * (HURRY_TURN if hurry else 1.0), sqrt(2.0 * turn_accel * 0.8 * absf(err)))
	else:
		want_speed = walk
	speed = move_toward(speed, want_speed, accel * delta)
	yaw_rate = move_toward(yaw_rate, want_turn, turn_accel * delta)
	rotation.y = wrapf(rotation.y + yaw_rate * delta, -PI, PI)
	position += Basis(Vector3.UP, rotation.y) * Vector3.BACK * speed * delta

## Called off mid-walk or mid-turn: slows to a stand where he is.
func _brake(delta: float) -> void:
	speed = move_toward(speed, 0.0, accel * delta)
	yaw_rate = move_toward(yaw_rate, 0.0, turn_accel * delta)
	rotation.y = wrapf(rotation.y + yaw_rate * delta, -PI, PI)
	position += Basis(Vector3.UP, rotation.y) * Vector3.BACK * speed * delta

func _loop(name: String, blend: float) -> void:
	if clip == name or name == "":
		return
	clip = name
	player.play(name, blend)

func _floor_rig() -> void:
	rig.transform = Transform3D(Basis(), Vector3(0, floor_y, 0))

func _follow_ground() -> void:
	ground.transform = Transform3D(Basis(), Vector3.ZERO)
