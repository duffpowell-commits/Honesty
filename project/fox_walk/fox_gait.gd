extends RefCounted

## Builds the cast foxes' locomotion clips (walk, run, turn left, turn right) on their own
## 25-bone rig. Feet are placed by two-bone IK on planted targets, so a foot in contact holds
## still in the world while the fox node moves at the clip's own speed (`speed`, `turn_rate`).
## Idle and Celebrate from the GLB are never touched; these clips go in a separate library.

const FPS := 60.0

## Gait settings. speed is ground speed in metres a second (forward = +Z); turn_rate in
## radians a second (positive = turns left, counter-clockwise from above).
const GAITS := {
	"walk": {"period": 0.8, "speed": 0.625, "turn_rate": 0.0, "duty": 0.62, "lift": 0.075,
		"bob": 0.018, "drop": 0.035, "sway": 0.024, "hip_yaw": 7.0, "hip_roll": 3.5, "lean": 3.0,
		"arm": 16.0, "elbow": 10.0, "tail": 9.0, "ear": 5.0},
	"run": {"period": 0.52, "speed": 1.55, "turn_rate": 0.0, "duty": 0.42, "lift": 0.11,
		"bob": 0.03, "drop": 0.06, "sway": 0.012, "hip_yaw": 9.0, "hip_roll": 2.5, "lean": 9.0,
		"arm": 28.0, "elbow": 38.0, "tail": 6.0, "ear": 9.0},
	"turn_left": {"period": 0.8, "speed": 0.0, "turn_rate": deg_to_rad(90.0), "duty": 0.62,
		"lift": 0.06, "bob": 0.012, "drop": 0.03, "sway": 0.022, "hip_yaw": 3.0, "hip_roll": 3.0,
		"lean": 1.0, "arm": 7.0, "elbow": 8.0, "tail": 12.0, "ear": 4.0},
	"turn_right": {"period": 0.8, "speed": 0.0, "turn_rate": deg_to_rad(-90.0), "duty": 0.62,
		"lift": 0.06, "bob": 0.012, "drop": 0.03, "sway": 0.022, "hip_yaw": 3.0, "hip_roll": 3.0,
		"lean": 1.0, "arm": 7.0, "elbow": 8.0, "tail": 12.0, "ear": 4.0},
}

const LEGS := [["thighL", "shinL", "footL", 0.0], ["thighR", "shinR", "footR", 0.5]]

var rest := {}      # bone name -> rest origin (parent space)
var parent := {}    # bone name -> parent bone name ("" for the root)
var order: Array[String] = []

func _init(skeleton: Skeleton3D) -> void:
	for i in skeleton.get_bone_count():
		var n := skeleton.get_bone_name(i)
		rest[n] = skeleton.get_bone_rest(i).origin
		var p := skeleton.get_bone_parent(i)
		parent[n] = skeleton.get_bone_name(p) if p >= 0 else ""
		order.append(n)
		assert(skeleton.get_bone_rest(i).basis.is_equal_approx(Basis()), "fox rig rests must be unrotated")

## Rest position of a bone in skeleton space.
func rest_global(bone: String) -> Vector3:
	var p := Vector3.ZERO
	var b := bone
	while b != "":
		p += rest[b]
		b = parent[b]
	return p

static func ease3(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)

static func hermite(p0: Vector3, p1: Vector3, m0: Vector3, m1: Vector3, s: float) -> Vector3:
	var s2 := s * s
	var s3 := s2 * s
	return (2*s3 - 3*s2 + 1) * p0 + (s3 - 2*s2 + s) * m0 + (-2*s3 + 3*s2) * p1 + (s3 - s2) * m1

static func hermitef(p0: float, p1: float, m0: float, m1: float, s: float) -> float:
	var s2 := s * s
	var s3 := s2 * s
	return (2*s3 - 3*s2 + 1) * p0 + (s3 - 2*s2 + s) * m0 + (-2*s3 + 3*s2) * p1 + (s3 - s2) * m1

## Where a planted foot sits in the fox's own space, tau seconds after its mid-stance,
## and which way it points (yaw). The root has moved on by then, so the foot slides back.
static func planted(home: Vector3, g: Dictionary, tau: float) -> Array:
	var w: float = g.turn_rate
	if absf(w) < 1e-6:
		return [home - Vector3(0, 0, g.speed * tau), 0.0]
	var a := -w * tau
	return [Basis(Vector3.UP, a) * home, a]

## Paw corners under the ankle (footL/footR mesh: sole 0.14 below the ankle, toe 0.23 ahead,
## heel 0.12 behind). Used to keep the sole on or above the ground through the roll.
const TOE := Vector3(0, -0.142, 0.23)
const HEEL := Vector3(0, -0.142, -0.12)
const HEEL_OFF := 0.22      # last share of stance spent rolling up onto the toes
const HEEL_PITCH := 16.0    # degrees of that roll at lift-off

## Ankle height that keeps both paw corners on or above the ground for this paw angle.
static func clearance(rest_y: float, yaw: float, pitch: float) -> float:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var low := minf((b * TOE).y, (b * HEEL).y)
	return rest_y + TOE.y - low

## Foot target for one leg at cycle phase ph (0..1, touchdown at 0): [ankle, yaw, pitch, in_contact].
func foot_target(leg: Array, g: Dictionary, ph: float) -> Array:
	var T: float = g.period
	var duty: float = g.duty
	var home := rest_global(leg[2])
	var p := fposmod(ph - leg[3], 1.0)
	if p < duty:
		return stance(home, g, p)
	# Swing: Hermite from lift-off to the next touchdown with the planted paw's own local
	# velocity at both ends, so it leaves and lands without a skid.
	var sw := (1.0 - duty) * T
	var s := (p - duty) / (1.0 - duty)
	var a0 := stance(home, g, duty - 1e-4)
	var a1 := stance(home, g, 0.0)
	var e := 0.01 / T
	var v0: Vector3 = (stance(home, g, duty - 1e-4)[0] - stance(home, g, duty - 1e-4 - e)[0]) / (e * T)
	var v1: Vector3 = (stance(home, g, e)[0] - stance(home, g, 0.0)[0]) / (e * T)
	var pos := hermite(a0[0], a1[0], v0 * sw, v1 * sw, s)
	var yv: float = (stance(home, g, e)[1] - stance(home, g, 0.0)[1]) / (e * T)
	var yaw := hermitef(a0[1], a1[1], yv * sw, yv * sw, s)
	# The paw leaves toe-down, swings through and flattens a beat before it lands.
	var pitch := deg_to_rad(HEEL_PITCH) * pow(1.0 - s, 2.0) - deg_to_rad(7.0) * pow(sin(PI * s), 2.0) * s * s
	var lift: float = g.lift * pow(sin(PI * pow(s, 0.8)), 2.0)
	# Clear the ground by 2 cm soon after lift-off and until just before touchdown (no scuffing).
	var margin := 0.02 * ease3(clampf(s / 0.14, 0.0, 1.0)) * ease3(clampf((1.0 - s) / 0.16, 0.0, 1.0))
	pos.y = maxf(pos.y + lift, clearance(home.y, yaw, pitch) + margin)
	return [pos, yaw, pitch, false]

## Planted paw at stance share p (0..duty): flat, then rolling up onto its toes.
func stance(home: Vector3, g: Dictionary, p: float) -> Array:
	var T: float = g.period
	var tau: float = p * T - g.duty * T * 0.5
	var r := planted(home, g, tau)
	var roll_from: float = g.duty * (1.0 - HEEL_OFF)
	if p <= roll_from:
		return [r[0], r[1], 0.0, true]
	# Heel-off: pivot about the toe, which stays where it was planted.
	var k := ease3((p - roll_from) / (g.duty - roll_from))
	var pitch := deg_to_rad(HEEL_PITCH) * k
	var flat := Basis(Vector3.UP, r[1])
	var toe: Vector3 = r[0] + flat * TOE
	var ankle := toe - flat * Basis(Vector3.RIGHT, pitch) * TOE
	return [ankle, r[1], pitch, true]

static func frame(dir: Vector3, fwd: Vector3) -> Basis:
	var e1 := dir.normalized()
	var e2 := (fwd - fwd.dot(e1) * e1).normalized()
	return Basis(e1, e2, e1.cross(e2))

## Full pose at phase ph: bone name -> {"rot": Quaternion, optional "pos": Vector3}.
func pose(name: String, ph: float) -> Dictionary:
	var g: Dictionary = GAITS[name]
	var TAU2 := TAU
	var out := {}
	var turn_sign := signf(g.turn_rate)
	# Hips: lowest just after each touchdown, highest at mid-stance; weight over the stance foot.
	var hip_pos: Vector3 = rest["hips"]
	hip_pos.y += -g.drop + g.bob * -cos(2.0 * TAU2 * (ph - 0.06))
	hip_pos.x += -g.sway * cos(TAU2 * (ph - g.duty * 0.5))
	var hip_yaw := deg_to_rad(g.hip_yaw) * sin(TAU2 * ph) + deg_to_rad(10.0) * turn_sign
	var hip_roll := deg_to_rad(g.hip_roll) * cos(TAU2 * (ph - g.duty * 0.5))
	var hip_rot := Quaternion(Vector3.UP, hip_yaw) * Quaternion(Vector3.BACK, hip_roll) \
		* Quaternion(Vector3.RIGHT, deg_to_rad(g.lean) * 0.4)
	out["hips"] = {"pos": hip_pos, "rot": hip_rot}
	var hips_g := Transform3D(Basis(hip_rot), hip_pos)
	# Chest counter-twists the hips, leans into the gait and leads a turn.
	var chest_rot := Quaternion(Vector3.UP, -hip_yaw * 1.5 + deg_to_rad(8.0) * turn_sign) \
		* Quaternion(Vector3.RIGHT, deg_to_rad(g.lean) * (0.6 + 0.25 * cos(2.0 * TAU2 * (ph - 0.12))))
	out["chest"] = {"rot": chest_rot}
	var chest_g := hips_g * Transform3D(Basis(chest_rot), rest["chest"])
	# Head stays near level (eyes steady), leads a turn, and nods a beat behind the bob.
	var head_global := Quaternion(Vector3.UP, deg_to_rad(16.0) * turn_sign) \
		* Quaternion(Vector3.RIGHT, deg_to_rad(1.8) * sin(2.0 * TAU2 * (ph - 0.18)))
	out["head"] = {"rot": (chest_g.basis.get_rotation_quaternion().inverse() * head_global).normalized()}
	# Ears flop late against the bob.
	var ear := deg_to_rad(g.ear) * sin(2.0 * TAU2 * (ph - 0.24))
	out["earL"] = {"rot": Quaternion(Vector3.BACK, ear)}
	out["earR"] = {"rot": Quaternion(Vector3.BACK, -ear)}
	# Arms swing against the legs, a touch behind them; elbows bend on the forward swing.
	for side in [["armL", "elbowL", 0.0], ["armR", "elbowR", 0.5]]:
		var swing := deg_to_rad(g.arm) * cos(TAU2 * (ph - side[2] - 0.06))
		out[side[0]] = {"rot": Quaternion(Vector3.RIGHT, swing)}
		var bend := deg_to_rad(6.0 + g.elbow * (0.5 - 0.5 * cos(TAU2 * (ph - side[2] - 0.56))))
		out[side[1]] = {"rot": Quaternion(Vector3.RIGHT, -bend)}
	# Tail follows the hips' sway a quarter-beat late; the brush whips later still.
	var tail_yaw := deg_to_rad(g.tail) * cos(TAU2 * (ph - g.duty * 0.5 - 0.2)) - deg_to_rad(10.0) * turn_sign
	var tail_lift := deg_to_rad(4.0) * cos(2.0 * TAU2 * (ph - 0.2))
	out["tail"] = {"rot": Quaternion(Vector3.UP, tail_yaw) * Quaternion(Vector3.RIGHT, -tail_lift)}
	out["brush"] = {"rot": Quaternion(Vector3.UP, tail_yaw * 0.9 * cos(TAU2 * 0.12)) \
		* Quaternion(Vector3.RIGHT, -deg_to_rad(5.0) * cos(2.0 * TAU2 * (ph - 0.32)))}
	# Legs: two-bone IK onto the foot targets, knees bending over the toes.
	for leg in LEGS:
		var t: Array = foot_target(leg, g, ph)
		var target: Vector3 = t[0]
		var h: Vector3 = hips_g * (rest[leg[0]] as Vector3)
		var l1: float = rest[leg[1]].length()
		var l2: float = rest[leg[2]].length()
		var d: float = h.distance_to(target)
		d = clampf(d, absf(l1 - l2) + 1e-4, (l1 + l2) * 0.9995)
		var dir: Vector3 = (target - h).normalized()
		var pole: Vector3 = Basis(Vector3.UP, (float(t[1]) + hip_yaw) * 0.5) * Vector3.BACK
		var perp: Vector3 = (pole - pole.dot(dir) * dir).normalized()
		var along: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var knee: Vector3 = h + dir * along + perp * sqrt(maxf(l1 * l1 - along * along, 0.0))
		var foot_at: Vector3 = knee + (h + dir * d - knee).normalized() * l2
		var thigh_g: Basis = frame(knee - h, pole) * frame(rest[leg[1]], Vector3.BACK).transposed()
		var shin_g: Basis = frame(foot_at - knee, pole) * frame(rest[leg[2]], Vector3.BACK).transposed()
		var foot_g: Basis = Basis(Vector3.UP, t[1]) * Basis(Vector3.RIGHT, t[2])
		out[leg[0]] = {"rot": (hips_g.basis.inverse() * thigh_g).get_rotation_quaternion()}
		out[leg[1]] = {"rot": (thigh_g.inverse() * shin_g).get_rotation_quaternion()}
		out[leg[2]] = {"rot": (shin_g.inverse() * foot_g).get_rotation_quaternion()}
	return out

## One looping clip with tracks under `prefix` (e.g. "Vig/Skeleton3D").
func build(name: String, prefix: String) -> Animation:
	var g: Dictionary = GAITS[name]
	var anim := Animation.new()
	anim.length = g.period
	anim.loop_mode = Animation.LOOP_LINEAR
	var n := int(round(g.period * FPS))
	# Even keys, plus a key on each paw's exact lift-off so the plant holds to its last frame.
	var phases: Array[float] = []
	for k in n:
		phases.append(float(k) / n)
	for leg in LEGS:
		for edge in [float(g.duty), 0.0]:
			var at := fposmod(edge + float(leg[3]) - 1e-4 * float(edge > 0.0), 1.0)
			if phases.all(func(q): return absf(q - at) > 1e-3):
				phases.append(at)
	phases.sort()
	var tracks := {}
	for ph in phases:
		var p := pose(name, ph)
		for bone in p:
			if not tracks.has(bone):
				tracks[bone] = {}
				if p[bone].has("pos"):
					var tp := anim.add_track(Animation.TYPE_POSITION_3D)
					anim.track_set_path(tp, NodePath("%s:%s" % [prefix, bone]))
					tracks[bone]["pos"] = tp
				var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(tr, NodePath("%s:%s" % [prefix, bone]))
				tracks[bone]["rot"] = tr
			var t: float = ph * float(g.period)
			if tracks[bone].has("pos"):
				anim.position_track_insert_key(tracks[bone]["pos"], t, p[bone]["pos"])
			anim.rotation_track_insert_key(tracks[bone]["rot"], t, p[bone]["rot"])
	return anim
