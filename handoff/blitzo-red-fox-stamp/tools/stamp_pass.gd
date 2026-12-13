extends SceneTree
## Blitzo (red fox) desk/stamp pass 1. Standalone study on the derived rig proof (a1ebc561 blitzo-controls v1).
## Right arm only: two-bone IK with a tucked elbow pole, wrist kept neutral to the forearm, PawCurlRight for the grip.
## usage: godot --path . --resolution 720x1280 --fixed-fps 30 --script res://stamp_pass.gd -- OUT (game|side|top|bake|check)
const TOP := 0.80                       # desk top height
const STAMP_AT := Vector3(-0.24, TOP + 0.02, 0.47)   # stamp resting on the ink pad
const PAPER_AT := Vector3(-0.04, TOP + 0.002, 0.48)  # where the face lands on the paper
const GRIP_UP := 0.225                   # grip point on the handle above the stamp's base
const N := 176
const BEND := 0.0
const AIM_HAND := false   # pass 1 note: aiming the paw down folded the wrist 41-58 deg; neutral (rest relation) kept instead
const HAND_DIR := Vector3(0.05, -0.55, 1)
## Palm centre in the hand bone's frame: along the hand, and toward the palm side (found by calibrate()).
var PALM_LOCAL := Vector3(0, 0.065, 0)
var PALM_AXIS := Vector3(0, 0, 1)
const TWIST_SHARE := 1.0
var last_twist := 0.0
var camera := Camera3D.new()
var actor: Node3D
var sk: Skeleton3D
var body: MeshInstance3D
var stamp := Node3D.new()
var world := Node3D.new()
var out := ""
var mode := ""
var socket := Vector3.ZERO
var held := false
var rec := []
var log_lines := PackedStringArray()
var curl_idx := -1

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	mode = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	run.call_deferred()

func mat(c: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = 0.8
	return m

func part(parent: Node3D, geo: Mesh, pos: Vector3, c: String, nm := "") -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = geo
	o.position = pos
	o.material_override = mat(c)
	if nm != "": o.name = nm
	parent.add_child(o)
	return o

func boxm(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b

func disc(r: float, h: float, n: int) -> CylinderMesh:
	var g := CylinderMesh.new()
	g.top_radius = r
	g.bottom_radius = r
	g.height = h
	g.radial_segments = n
	g.rings = 1
	return g

func setup() -> void:
	root.mesh_lod_threshold = 0.0
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#17151d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e7d8d2")
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	for p in [[Vector3(-42, -32, 0), "#ffe0b5", 1.55], [Vector3(-24, 150, 0), "#9fcfef", 1.1]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = p[0]
		s.light_color = Color(p[1])
		s.light_energy = p[2]
		root.add_child(s)
	actor = load("res://blitzo_controls.glb").instantiate()
	root.add_child(actor)
	actor.position.y = 0.9515            # feet on the floor
	for ap in actor.find_children("*", "AnimationPlayer", true, false): ap.active = false
	sk = actor.find_children("*", "Skeleton3D", true, false)[0]
	for m in actor.find_children("*", "MeshInstance3D", true, false):
		if m.name == "Blitzo_ActualMesh": body = m
	curl_idx = body.find_blend_shape_by_name("PawCurlRight")
	# Blitzo's QA desk dressing, sizes and colors from 7a6aa21 stage.gd 179-183, plus the paper.
	part(world, boxm(Vector3(1.3, 0.05, 0.62)), Vector3(-0.05, TOP - 0.025, 0.66), "#b68255")
	part(world, boxm(Vector3(0.24, 0.02, 0.17)), Vector3(STAMP_AT.x, TOP + 0.01, STAMP_AT.z), "#7a1f2b")
	var paper := part(world, boxm(Vector3(0.21, 0.003, 0.297)), PAPER_AT + Vector3(0.0, -0.0005, 0.02), "#f3ecdc")
	paper.rotation.y = 0.12
	stamp.name = "StampProp"
	root.add_child(stamp)
	part(stamp, disc(0.07, 0.16, 10), Vector3(0, 0.08, 0), "#b23a48", "StampBody")
	part(stamp, disc(0.035, 0.14, 8), Vector3(0, 0.23, 0), "#5a3a2a", "StampHandle")
	stamp.position = STAMP_AT
	stamp.scale = Vector3.ONE * 0.75   # game stamp scaled for this rig's short reach (logged in NOTES)
	root.add_child(camera)
	camera.current = true

func sm(t: float) -> float:
	t = clampf(t, 0, 1)
	return t * t * (3 - 2 * t)

## Grip-point key path (world), with the curl. [frame, point, curl]
func keys() -> Array:
	var g := STAMP_AT + Vector3(0, GRIP_UP, 0)
	var p := PAPER_AT + Vector3(0, GRIP_UP, 0)
	var rest := Vector3(-0.29, 1.02, 0.24)
	var pre := g + Vector3(-0.03, 0.07, -0.03)
	return [[0, rest, 0.0], [14, rest, 0.0], [36, pre, 0.0], [46, g, 0.0], [54, g, 1.0],
		[70, g + Vector3(0, 0.07, 0.02), 1.0], [84, p + Vector3(0, 0.05, 0), 1.0], [90, p, 1.0], [98, p, 1.0],
		[110, p + Vector3(-0.03, 0.07, 0.01), 1.0], [124, g + Vector3(0, 0.05, 0), 1.0], [132, g, 1.0], [140, g, 0.0],
		[156, pre + Vector3(-0.01, 0.01, 0), 0.0], [170, rest, 0.0], [N, rest, 0.0]]

func sample(n: int) -> Array:
	var k := keys()
	for i in k.size() - 1:
		if n <= k[i + 1][0]:
			var t := sm(float(n - k[i][0]) / maxf(1.0, k[i + 1][0] - k[i][0]))
			return [k[i][1].lerp(k[i + 1][1], t), lerpf(k[i][2], k[i + 1][2], t)]
	return [k[-1][1], k[-1][2]]

func frame_of(d: Vector3, ref: Vector3) -> Basis:
	var x := d.normalized()
	var y := (ref - x * ref.dot(x)).normalized()
	return Basis(x, y, x.cross(y))

## Rotation that carries direction d0 (with reference r0) onto d1 (with reference r1).
func carry(d0: Vector3, r0: Vector3, d1: Vector3, r1: Vector3) -> Basis:
	return frame_of(d1, r1) * frame_of(d0, r0).inverse()

func id(n: String) -> int: return sk.find_bone(n)

func set_global(b: int, g: Basis) -> void:
	var pg: Basis = sk.get_bone_global_pose(sk.get_bone_parent(b)).basis
	sk.set_bone_pose_rotation(b, Quaternion((pg.inverse() * g).orthonormalized()))

## side: "r" or "l". target: wrist point in skeleton space. pole and palm refs in skeleton space.
func arm(side: String, wrist: Vector3, pole: Vector3, palm: Vector3, bend: Basis) -> Dictionary:
	var u := id("upperarm_" + side); var l := id("lowerarm_" + side); var h := id("hand_" + side)
	for b in [u, l, h]: sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion())
	sk.force_update_all_bone_transforms()
	var gu0 := sk.get_bone_global_pose(u)
	var gl0 := gu0 * sk.get_bone_rest(l)
	var gh0 := gl0 * sk.get_bone_rest(h)
	var s := gu0.origin; var e0 := gl0.origin; var w0 := gh0.origin
	var a := (e0 - s).length(); var bl := (w0 - e0).length()
	var dvec := wrist - s
	var d := clampf(dvec.length(), absf(a - bl) + 0.001, a + bl - 0.001)
	var ax := dvec.normalized()
	var x := (a * a - bl * bl + d * d) / (2 * d)
	var hh := sqrt(maxf(0.0, a * a - x * x))
	var v := (pole - ax * pole.dot(ax)).normalized()
	var e := s + ax * x + v * hh
	var w := s + ax * d
	var ru := carry(e0 - s, palm, e - s, palm)
	set_global(u, ru * gu0.basis)
	sk.force_update_all_bone_transforms()
	var rl := carry(w0 - e0, palm, w - e, palm)
	# Forearm twist chosen so the palm faces the desk (palm local +Z as close to world down as it gets).
	var fa := (w - e).normalized()
	var best_tw := 0.0; var best_y := 9.0
	var down := (sk.global_transform.basis.inverse() * Vector3.DOWN).normalized()
	for k in range(-12, 13):
		var tw := deg_to_rad(k * 7.5)
		var hb: Basis = Basis(fa, tw) * rl * bend * gh0.basis
		var py := (hb.orthonormalized() * PALM_AXIS).dot(down)
		if -py < best_y: best_y = -py; best_tw = tw
	if side == "r": rl = Basis(fa, best_tw * TWIST_SHARE) * rl
	last_twist = rad_to_deg(best_tw * TWIST_SHARE)
	set_global(l, rl * gl0.basis)
	sk.force_update_all_bone_transforms()
	var hb0: Basis = ((rl * bend) * gh0.basis).orthonormalized()
	if side == "r" and AIM_HAND:
		# Aim the paw's length forward and a little down; the palm-down twist is already on the forearm.
		var want := (sk.global_transform.basis.inverse() * HAND_DIR).normalized()
		var y0 := hb0.y.normalized()
		var axis := y0.cross(want)
		if axis.length() > 0.0001:
			hb0 = Basis(axis.normalized(), y0.angle_to(want)) * hb0
	set_global(h, hb0)
	sk.force_update_all_bone_transforms()
	var elbow_angle := rad_to_deg((s - e).angle_to(w - e))
	return {"e": e, "w": w, "elbow": elbow_angle, "reach": dvec.length() / (a + bl)}

func pose(n: int) -> Dictionary:
	# Torso: a small settle forward over the desk, head down to the paper. Clavicles left at rest (relaxed shoulder).
	for b in sk.get_bone_count(): sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion())
	var lean := Quaternion(Vector3.RIGHT, deg_to_rad(5.0))
	sk.set_bone_pose_rotation(id("spine_02"), sk.get_bone_rest(id("spine_02")).basis.get_rotation_quaternion() * lean)
	var look := Quaternion(Vector3.RIGHT, deg_to_rad(9.0 + 4.0 * sin(n / 40.0)))
	sk.set_bone_pose_rotation(id("Head"), sk.get_bone_rest(id("Head")).basis.get_rotation_quaternion() * look)
	sk.force_update_all_bone_transforms()
	var to_sk := (sk.global_transform).affine_inverse()
	var smp := sample(n)
	var grip_world: Vector3 = smp[0]
	var curl: float = smp[1]
	# The palm sits on top of the handle knob: solve, measure where the palm landed, correct the wrist, repeat.
	var palm_goal := grip_world + Vector3(0, 0.028, 0)
	var wrist_world := palm_goal - Vector3(0, -0.45, 1).normalized() * 0.065
	var bend := Basis(Vector3.RIGHT, deg_to_rad(BEND * curl))
	var info := {}
	for it in 4:
		info = arm("r", to_sk * wrist_world, Vector3(0.1, -1, -0.35), Vector3(1, 0, 0.2), bend)
		var hg: Transform3D = sk.global_transform * sk.get_bone_global_pose(id("hand_r"))
		var palm_now: Vector3 = hg * PALM_LOCAL
		wrist_world += palm_goal - palm_now
	info["palm_err"] = ((sk.global_transform * sk.get_bone_global_pose(id("hand_r"))) * PALM_LOCAL).distance_to(palm_goal)
	# Left paw resting on the desk edge, elbow down.
	arm("l", to_sk * Vector3(0.25, 0.97, 0.24), Vector3(0.15, -1, -0.45), Vector3(-1, 0, 0.2), Basis())
	body.set_blend_shape_value(curl_idx, 0.85 * curl)
	var hand_g: Transform3D = sk.global_transform * sk.get_bone_global_pose(id("hand_r"))
	if n >= 54 and n <= 132:
		stamp.position = grip_world - Vector3(0, GRIP_UP, 0)
	else:
		stamp.position = STAMP_AT
	info["stamp"] = stamp.position
	info["curl"] = curl
	info["hand_g"] = hand_g
	return info

func view(v: String) -> void:
	if v == "game":
		# The game's close_up(i) set-up around the fox's mark, with the portrait widening from stage.gd _aim().
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		var fov := rad_to_deg(2.0 * atan(tan(deg_to_rad(33.0) / 2.0) * 1.7 / (720.0 / 1280.0)))
		camera.fov = fov
		camera.look_at_from_position(Vector3(-0.7, 1.25, 2.7), Vector3(0.1, 1.38, 0))
	elif v == "desk":
		# Framing reference: the close_up(i) lens direction, pulled in on the desk and paw (not a game camera change).
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 34.0
		var look := Vector3(-0.1, 1.25, 0.35)
		var dir := (Vector3(-0.7, 1.25, 2.7) - Vector3(0.1, 1.38, 0)).normalized()
		camera.look_at_from_position(look + dir * 2.3 + Vector3(0, 0.35, 0), look)
	elif v == "side":
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 0.95
		camera.look_at_from_position(Vector3(-2.0, 1.08, 0.40), Vector3(-0.2, 1.08, 0.40))
		camera.size = 0.7
	elif v == "top":
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 0.95
		camera.look_at_from_position(Vector3(-0.15, 3.0, 0.42), Vector3(-0.15, 0.9, 0.42), Vector3(0, 0, -1))
	camera.far = 20.0

func calibrate() -> void:
	pose(46)
	var hb: Basis = (sk.global_transform * sk.get_bone_global_pose(id("hand_r"))).basis.orthonormalized()
	var best := Vector3.ZERO; var by := 2.0
	for ax in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var wy: float = (hb * ax).y
		if wy < by: by = wy; best = ax
	PALM_LOCAL = Vector3(0, 0.085, 0) + best * 0.035
	PALM_AXIS = best
	print("palm axis ", best, " world ", hb * best, " handY ", hb.y)

func run() -> void:
	setup()
	calibrate()
	var views := [mode] if mode in ["game", "side", "top", "desk"] else ["desk"]
	var frames := range(N) if mode != "check" else [0, 46, 54, 70, 90, 132, 140, 175]
	for n in frames:
		var info := pose(n)
		var hb: Basis = info.hand_g.basis
		var fa: Vector3 = info.w - info.e
		var wrist_bend := rad_to_deg(fa.angle_to(hb.y))
		log_lines.append("f%03d elbow=%.1f reach=%.2f wristbend=%.1f palm_err_mm=%.1f curl=%.2f stamp=%s elbowX=%.3f twist=%.0f" % [n, info.elbow, info.reach, wrist_bend, info.palm_err * 1000.0, info.curl, info.stamp, info.e.x, last_twist])
		if mode == "bake":
			var snap := {}
			for b in ["spine_02", "Head", "upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l"]:
				snap[b] = sk.get_bone_pose_rotation(id(b))
			snap["curl"] = body.get_blend_shape_value(curl_idx)
			snap["stamp"] = stamp.position
			rec.append(snap)
			continue
		if mode == "check":
			for v in ["desk", "side", "top"]:
				view(v)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%03d.png" % [out, v, n])
			continue
		view(views[0])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%05d.png" % [out, n])
	var f := FileAccess.open(out + "/log.txt", FileAccess.WRITE)
	f.store_string("\n".join(log_lines))
	f.close()
	if mode == "bake": bake()
	print("DONE")
	quit()

func bake() -> void:
	var anim := Animation.new()
	anim.length = (N - 1) / 30.0
	anim.loop_mode = Animation.LOOP_NONE
	var sp := String(actor.get_path_to(sk))
	for b in ["spine_02", "Head", "upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l"]:
		var t := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(t, NodePath(sp + ":" + b))
		for i in rec.size(): anim.rotation_track_insert_key(t, i / 30.0, rec[i][b])
	var c := anim.add_track(Animation.TYPE_BLEND_SHAPE)
	anim.track_set_path(c, NodePath(String(actor.get_path_to(body)) + ":PawCurlRight"))
	for i in rec.size(): anim.blend_shape_track_insert_key(c, i / 30.0, rec[i]["curl"])
	var p := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(p, NodePath("StampProp"))
	for i in rec.size(): anim.position_track_insert_key(p, i / 30.0, rec[i]["stamp"] - Vector3(0, 0.9515, 0))
	ResourceSaver.save(anim, out + "/blitzo_red_fox_stamp_pass1.res")
	# GLB export of the derived actor plus the stamp prop with the baked clip, for Blender.
	stamp.reparent(actor)
	stamp.position = STAMP_AT - Vector3(0, 0.9515, 0)
	var ap: AnimationPlayer = actor.find_children("*", "AnimationPlayer", true, false)[0]
	ap.active = true
	var lib: AnimationLibrary = ap.get_animation_library("")
	lib.add_animation("blitzo_red_fox_stamp_pass1", anim)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_scene(actor, st)
	print("gltf append ", err)
	print("gltf write ", doc.write_to_filesystem(st, out + "/Blitzo-red-fox-stamp-pass1.glb"))
