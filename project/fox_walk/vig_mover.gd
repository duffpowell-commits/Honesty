extends Node3D
## Vig's mover (T-057). Vig is the approved rig (`cast/vig_rig/vig_rig.glb`, 25 UE-style bones, origin
## at the pelvis), not the old cast skeleton that fox_mover.gd solves feet for, so he gets his own
## mover with the same calls the crew uses (go_to, follow, face_to, stop, snap_to, emote, state, busy,
## step). Motion comes only from Blitzo's baked library (`cast/vig_rig/vig_pilot_anims.res`), played
## as it is: nothing is re-baked or re-rigged here.
##
## One movement owner at a time:
## - Play: this node travels and turns; the rig plays the in-place loops (walk_inplace, idle_inplace),
##   which carry no root track, and the rig node is held at the floor offset (+FLOOR on Y).
## - Cinematic (`perform`): this node stands still and step_turn_settle moves the rig node itself (its
##   root track carries the walk, the 90 degree turn and the floor offset). When the clip ends, or is
##   skipped, the end of the clip becomes this node's place and heading, the rig node goes back to
##   the floor offset, and the in-place idle takes over. Both ways land in the same state.
##
## The third eye: step_turn_settle carries Vig's blink (twice, after he settles), written for the approved rig's
## lid; it is read off the clip onto the hand-built model's `third_blink` shape (tools/rig/vig_third_blink.py).
## In play he blinks it every few seconds, in the approved rig's own time. Nothing touches his materials.

signal arrived
signal emote_finished

const LIB := preload("res://cast/vig_rig/vig_pilot_anims.res")
const CINE := "pilot/step_turn_settle"
const WALK_CLIP := "pilot/walk_inplace"
const IDLE_CLIP := "pilot/idle_inplace"
const FLOOR := 0.903926        # m, the rig's pelvis origin above the floor (step_turn_settle's root Y)
const WALK_SPEED := 0.94       # m/s the walk_inplace stride covers at speed scale 1 (stance ankle speed, measured)
const TURN_RATE := deg_to_rad(90.0)
const BLEND := 0.25            # s, crossfade between the in-place loops
const JOIN := 0.3              # s, crossfade from the end of step_turn_settle into idle_inplace
const BLINK := "third_blink"
const BLINK_KEYS := [[0.333, 0.0], [0.417, 0.5], [0.5, 1.0], [0.583, 0.5], [0.667, 0.0]]   # s, how shut: the approved ThirdEyeBlink
const HALF_LID := 0.5          # how shut the approved rig's half-closed lid shape is
const SHUT := 1.25            # the lid is down a little before the clip's peak, so a blink reads at 30 frames a second
const BLINK_EVERY := [4.2, 6.1, 5.3, 3.8, 6.8]   # s between play blinks, a fixed pattern so runs repeat

@export var hurry := false     # kept for the crew; Vig's library has no run, so he walks
@export var accel := 1.6
@export var turn_accel := deg_to_rad(400.0)
@export var steer_rate := deg_to_rad(40.0)
@export var stop_to_turn := deg_to_rad(28.0)
@export var arrive_radius := 0.03
@export var corner_radius := 0.25

var fox: Node3D
var skel: Skeleton3D
var player: AnimationPlayer
var rig: Node3D                # Vig_Professional_Rig: the node the authored clip moves
var lid: MeshInstance3D
var ground := Node3D.new()     # follows Vig's body on the floor (shadow, name tag)
var speed := 0.0
var yaw_rate := 0.0
var target := Vector3.INF
var face := NAN
var done := true
var settled := true
var emoting := false
var cine := false              # step_turn_settle owns the motion
var path: Array[Vector3] = []
var clip := ""                 # in-place loop playing now
var settle_left := 0.0
var idle_join := 0.0           # idle_inplace time that best matches the last frame of step_turn_settle
var lid_shape := -1            # the third eye's blend shape on `lid`
var cine_lid: Array = []       # step_turn_settle's lid tracks: [track, how shut it is at 1]
var blink_t := -1.0            # seconds into a play blink, -1 when not blinking
var blink_wait := 2.5
var blink_n := 0
var blinks := 0                # play blinks shown (tests)
var cine_ends := 0             # how many times a cinematic handed over (tests)

## Takes the rig scene; `_gait` is ignored (Vig's motion is the pilot library).
func setup(fox_scene: Node3D, _gait = null) -> void:
	fox = fox_scene
	add_child(fox)
	add_child(ground)
	player = fox.find_children("*", "AnimationPlayer", true, false)[0]
	player.add_animation_library("pilot", _without_lid())
	# Only the playing clip's tracks are written: the in-place loops never reset the rig node or the
	# blink, and the acting layer's bone rotations go on top after each advance.
	player.deterministic = false
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	rig = fox.get_node("Vig_Professional_Rig")
	skel = fox.find_children("*", "Skeleton3D", true, false)[0]
	for part in fox.find_children("*", "MeshInstance3D", true, false):
		if part.find_blend_shape_by_name(BLINK) >= 0:
			lid = part
			lid_shape = part.find_blend_shape_by_name(BLINK)
	var authored := LIB.get_animation("step_turn_settle")
	for t in authored.get_track_count():
		if authored.track_get_type(t) == Animation.TYPE_BLEND_SHAPE:
			cine_lid.append([t, HALF_LID if str(authored.track_get_path(t)).ends_with("HalfClosed") else 1.0])
	idle_join = _best_join()
	_floor_rig()
	_loop(IDLE_CLIP, 0.0)
	player.advance(0.0)
	_follow_ground()

## The clips without the approved rig's lid. This model has none by that name, and the player warned about it each time he
## came on (Vig's log, Dec 30). `cine_lid` still reads it off the whole clip.
static func _without_lid() -> AnimationLibrary:
	var lib: AnimationLibrary = LIB.duplicate()
	var clip: Animation = LIB.get_animation("step_turn_settle").duplicate()
	for t in range(clip.get_track_count() - 1, -1, -1):
		if "ThirdEyeUpperLid" in str(clip.track_get_path(t)):
			clip.remove_track(t)
	lib.remove_animation("step_turn_settle")
	lib.add_animation("step_turn_settle", clip)
	return lib

## The clip's own end, relative to its start: [offset on the floor, heading change].
static func cine_delta() -> Array:
	var a: Animation = LIB.get_animation("step_turn_settle")
	var at := Vector3.ZERO
	var turn := Quaternion.IDENTITY
	for t in a.get_track_count():
		if str(a.track_get_path(t)) != "Vig_Professional_Rig":
			continue
		var last := a.track_get_key_count(t) - 1
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			at = a.track_get_key_value(t, last) - a.track_get_key_value(t, 0)
		elif a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			turn = a.track_get_key_value(t, last)
	return [Vector3(at.x, 0, at.z), Basis(turn).get_euler().y]

## Where step_turn_settle must start so it ends on `end_point` facing `end_yaw`: [point, yaw].
static func cine_start(end_point: Vector3, end_yaw: float) -> Array:
	var d := cine_delta()
	var yaw: float = end_yaw - float(d[1])
	return [end_point - Basis(Vector3.UP, yaw) * (d[0] as Vector3), wrapf(yaw, -PI, PI)]

## Plays step_turn_settle from `start` facing `yaw`; this node stays put until it ends.
func perform(start: Vector3, yaw: float) -> void:
	snap_to(start, yaw)
	cine = true
	done = false
	settled = false
	player.speed_scale = 1.0
	clip = ""
	player.play(CINE, 0.0)
	player.seek(0.0, true)
	player.advance(0.0)
	_follow_ground()

## Skips to the end of step_turn_settle and hands over, exactly as if it had played out.
func finish_cinematic() -> void:
	if not cine:
		return
	player.seek(player.current_animation_length, true)
	player.advance(0.0)
	_end_cine()

func _end_cine() -> void:
	cine = false
	_open_eye()
	cine_ends += 1
	var local := Vector3(rig.position.x, 0.0, rig.position.z)
	var turned := rig.basis.get_euler().y
	position = transform * local
	rotation.y = wrapf(rotation.y + turned, -PI, PI)
	_floor_rig()
	target = position
	face = rotation.y
	done = true
	speed = 0.0
	yaw_rate = 0.0
	clip = IDLE_CLIP
	player.play(IDLE_CLIP, JOIN)
	player.seek(idle_join, true)
	_floor_rig()     # the seek blends the outgoing clip's root track in once more; play holds the floor from here
	settle_left = JOIN
	settled = false
	blink_wait = BLINK_EVERY[blink_n % BLINK_EVERY.size()]
	_follow_ground()
	arrived.emit()

func go_to(point: Vector3, face_yaw := NAN) -> void:
	finish_cinematic()
	path.clear()
	target = Vector3(point.x, position.y, point.z)
	face = face_yaw
	done = false

func follow(points: Array, face_yaw := NAN) -> void:
	if points.is_empty():
		return
	go_to(points[0], face_yaw)
	for k in range(1, points.size()):
		path.append(Vector3(points[k].x, position.y, points[k].z))

func face_to(yaw: float) -> void:
	finish_cinematic()
	go_to(position, yaw)

func stop() -> void:
	path.clear()
	done = true

func snap_to(point: Vector3, yaw: float) -> void:
	if cine:
		cine = false
		_open_eye()
	path.clear()
	position = Vector3(point.x, position.y, point.z)
	rotation.y = yaw
	target = position
	face = yaw
	done = true
	speed = 0.0
	yaw_rate = 0.0
	settled = true
	settle_left = 0.0
	if fox != null:
		_floor_rig()
		player.speed_scale = 1.0
		clip = IDLE_CLIP
		player.play(IDLE_CLIP, 0.0)
		player.advance(0.0)
		_follow_ground()

## Vig's library has no emote; the crew moves on to the next command.
func emote(_clip := "Celebrate") -> bool:
	return false

func end_emote() -> void:
	emoting = false

func state() -> String:
	if cine:
		return "cinematic"
	if speed > 0.0:
		return "walk"
	if yaw_rate != 0.0:
		return "turn"
	if not settled:
		return "settle"
	return "idle"

func busy() -> bool:
	return cine or not done or speed > 0.0 or yaw_rate != 0.0 or not settled

## Where Vig's body is on the floor (differs from this node's place during the cinematic).
func body_position() -> Vector3:
	return ground.global_position

func _process(delta: float) -> void:
	step(delta)

func step(delta: float) -> void:
	if fox == null:
		return
	if cine:
		player.advance(delta)
		_blink(delta)
		_follow_ground()
		if player.current_animation != CINE or player.current_animation_position >= player.current_animation_length - 1e-4:
			_end_cine()
		return
	var want_speed := 0.0
	var want_turn := 0.0
	if not done:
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
			walk = minf(WALK_SPEED, sqrt(2.0 * accel * maxf(remaining - arrive_radius * 0.5, 0.0)))
		elif not is_nan(face):
			err = wrapf(face - rotation.y, -PI, PI)
		if dist <= arrive_radius and (is_nan(face) or absf(err) < deg_to_rad(1.0)) and speed <= 0.0 \
				and yaw_rate == 0.0:
			done = true
			arrived.emit()
		elif speed > 0.0:
			if absf(err) < stop_to_turn:
				want_speed = walk
			want_turn = clampf(err * 3.0, -steer_rate, steer_rate)
		elif yaw_rate != 0.0 or absf(err) >= deg_to_rad(1.0 if dist <= arrive_radius else 3.0):      # on the spot, down to what counts as facing it
			if absf(err) >= deg_to_rad(0.5):
				want_turn = signf(err) * minf(TURN_RATE, sqrt(2.0 * turn_accel * 0.8 * absf(err)))
		else:
			want_speed = walk
	speed = move_toward(speed, want_speed, accel * delta)
	yaw_rate = move_toward(yaw_rate, want_turn, turn_accel * delta)
	rotation.y = wrapf(rotation.y + yaw_rate * delta, -PI, PI)
	position += Basis(Vector3.UP, rotation.y) * Vector3.BACK * speed * delta
	var moving := speed > 0.0 or yaw_rate != 0.0
	if moving:
		_loop(WALK_CLIP, BLEND)
		# The stride keeps pace with the ground; turning in place steps at up to two thirds pace.
		player.speed_scale = clampf(maxf(speed / WALK_SPEED, absf(yaw_rate) / TURN_RATE * 0.66), 0.25, 1.0)
		settled = false
		settle_left = BLEND
	else:
		if clip != IDLE_CLIP:
			_loop(IDLE_CLIP, BLEND)
		player.speed_scale = 1.0
		settle_left = maxf(0.0, settle_left - delta)
		settled = settle_left <= 0.0
	player.advance(delta)
	_floor_rig()
	_blink(delta)
	_follow_ground()

func _loop(name: String, blend: float) -> void:
	if clip == name:
		return
	clip = name
	player.play(name, blend)

func _floor_rig() -> void:
	rig.transform = Transform3D(Basis(), Vector3(0, FLOOR, 0))

func _follow_ground() -> void:
	ground.transform = Transform3D(Basis(Vector3.UP, rig.basis.get_euler().y), Vector3(rig.position.x, 0.0, rig.position.z))

## His third eye: off the clip during step_turn_settle, every few seconds while he is in play.
func _blink(delta: float) -> void:
	if lid == null:
		return
	if cine:
		var shut := 0.0
		for pair in cine_lid:
			shut += LIB.get_animation("step_turn_settle").blend_shape_track_interpolate(pair[0], player.current_animation_position) * float(pair[1])
		lid.set_blend_shape_value(lid_shape, clampf(shut * SHUT, 0.0, 1.0))
		return
	if blink_t < 0.0:
		blink_wait -= delta
		if blink_wait > 0.0:
			return
		blink_t = 0.0
		blinks += 1
	blink_t += delta
	lid.set_blend_shape_value(lid_shape, clampf(_shut_at(blink_t) * SHUT, 0.0, 1.0))
	if blink_t >= float(BLINK_KEYS[-1][0]):
		blink_t = -1.0
		blink_n += 1
		blink_wait = BLINK_EVERY[blink_n % BLINK_EVERY.size()]

func _open_eye() -> void:
	blink_t = -1.0
	if lid != null:
		lid.set_blend_shape_value(lid_shape, 0.0)

func _shut_at(t: float) -> float:
	for k in range(1, BLINK_KEYS.size()):
		if t < float(BLINK_KEYS[k][0]):
			return clampf(remap(t, BLINK_KEYS[k - 1][0], BLINK_KEYS[k][0], BLINK_KEYS[k - 1][1], BLINK_KEYS[k][1]), 0.0, 1.0)
	return 0.0

## The idle_inplace time whose pose is nearest the last frame of step_turn_settle, so the join
## into play needs no visible jump.
func _best_join() -> float:
	var end := LIB.get_animation("step_turn_settle")
	var idle := LIB.get_animation("idle_inplace")
	var pairs: Array = []
	for t in end.get_track_count():
		if end.track_get_type(t) != Animation.TYPE_ROTATION_3D or not str(end.track_get_path(t)).contains(":"):
			continue
		var it := idle.find_track(end.track_get_path(t), Animation.TYPE_ROTATION_3D)
		if it >= 0:
			pairs.append([t, it])
	var best := 0.0
	var best_d := INF
	var steps := int(round(idle.length * 30.0))
	for k in steps:
		var time := k / 30.0
		var d := 0.0
		for p in pairs:
			var a: Quaternion = end.rotation_track_interpolate(p[0], end.length)
			var b: Quaternion = idle.rotation_track_interpolate(p[1], time)
			d += a.angle_to(b)
		if d < best_d:
			best_d = d
			best = time
	return best
