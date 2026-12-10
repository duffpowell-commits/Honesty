extends SceneTree
## Fox walk checks. Run headless from project/:
##   godot --headless --path . --script res://tests/fox_walk_tests.gd
## Prints one line per check and "FOX WALK PASS" (exit 0) or "FOX WALK FAIL" (exit 1).

const FoxGait = preload("res://fox_walk/fox_gait.gd")
const Bake = preload("res://tools/bake_fox_gait.gd")
const NAMES := ["vig", "blitzo", "torque", "claude"]
const GROUND := 0.048        # sole height in the GLBs' rest and Idle pose
const SLIDE_WALK := 0.04     # m/s, most a planted paw may drift (walk, turns)
const SLIDE_RUN := 0.12      # m/s, run (1.55 m/s body speed)
const BAKE_TOL := 0.0025     # m or rad: the .res clips are saved compressed (about 1.4 mm / 0.08 deg)
const COURSE_P95 := 0.03     # m/s, grounded paws over the whole course, starts and stops included
const COURSE_MAX := 0.3      # m/s, worst single frame (a held paw letting go as it lifts)
const SINK := 0.002          # m, most a sole corner may dip under the ground
const TRIS := {"vig": 8982, "blitzo": 8810, "torque": 9078, "claude": 8878}  # unchanged from the GLBs

var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)

func _run() -> void:
	baked_matches_generator()
	glb_untouched()
	planted_paws()
	for fps in [20.0, 30.0, 60.0, 144.0]:
		course(fps)
	frame_rate_independent()
	print("FOX WALK PASS" if failed == 0 else "FOX WALK FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)

func fox_scene(n: String) -> Node3D:
	return load("res://cast/%s.glb" % n).instantiate()

## The shipped .res clips are exactly what the generator makes today.
func baked_matches_generator() -> void:
	for n in NAMES:
		var fox := fox_scene(n)
		var fresh: AnimationLibrary = Bake.library_for(fox)
		var baked: AnimationLibrary = load("res://cast/gait/%s.res" % n)
		var worst := 0.0
		var same := fresh.get_animation_list() == baked.get_animation_list()
		for clip in fresh.get_animation_list():
			var a := fresh.get_animation(clip)
			var b := baked.get_animation(clip)
			same = same and a.get_track_count() == b.get_track_count() and is_equal_approx(a.length, b.length)
			for t in a.get_track_count():
				same = same and a.track_get_path(t) == b.track_get_path(t) and a.track_get_key_count(t) == b.track_get_key_count(t)
				if not same:
					break
				for k in a.track_get_key_count(t):
					var va = a.track_get_key_value(t, k)
					var vb = b.track_get_key_value(t, k)
					var d: float = (va - vb).length() if va is Vector3 else (va as Quaternion).angle_to(vb)
					worst = maxf(worst, d)
		check(same and worst < BAKE_TOL, "%s baked gait library matches the generator (worst %.7f)" % [n, worst])
		fox.free()

## Idle and Celebrate still come from the untouched GLBs; the mesh budget is unchanged.
func glb_untouched() -> void:
	for n in NAMES:
		var fox := fox_scene(n)
		var ap: AnimationPlayer = fox.find_children("*", "AnimationPlayer", true, false)[0]
		var gait: AnimationLibrary = load("res://cast/gait/%s.res" % n)
		var tris := 0
		for mi in fox.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var idx: PackedInt32Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
				tris += idx.size() / 3
		var ok := ap.has_animation("Idle") and ap.has_animation("Celebrate") \
			and not gait.has_animation("Idle") and not gait.has_animation("Celebrate")
		check(ok and tris == TRIS[n], "%s keeps GLB Idle/Celebrate, gait library adds only %s, %d triangles" % [n, gait.get_animation_list(), tris])
		fox.free()

## Each clip on its own, the fox node moved at the clip's speed and turn rate (120 Hz):
## every authored contact frame keeps the planted paw still; no sole sinks into the floor.
func planted_paws() -> void:
	for n in NAMES:
		var root := Node3D.new()
		get_root().add_child(root)
		var fox := fox_scene(n)
		root.add_child(fox)
		var sk: Skeleton3D = fox.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = fox.find_children("*", "AnimationPlayer", true, false)[0]
		var gait := FoxGait.new(sk)
		ap.add_animation_library("gait", load("res://cast/gait/%s.res" % n))
		for clip in FoxGait.GAITS:
			var g: Dictionary = FoxGait.GAITS[clip]
			ap.play("gait/" + clip)
			var dt := 1.0 / 120.0
			var prev := {}
			var slide := 0.0
			var low := 9.0
			var t := 0.0
			while t < g.period * 2.0 + 1e-6:
				ap.seek(t, true)
				root.transform = Transform3D(Basis(Vector3.UP, g.turn_rate * t), Vector3(0, 0, g.speed * t))
				var ph := fposmod(t / g.period, 1.0)
				for leg in FoxGait.LEGS:
					var gp: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(leg[2]))
					var ft: Array = gait.foot_target(leg, g, ph)
					var pts := {"ankle": gp.origin, "toe": gp * FoxGait.TOE, "heel": gp * FoxGait.HEEL}
					low = minf(low, minf(pts.toe.y, pts.heel.y))
					for k in pts:
						var key: String = leg[2] + k
						var planted: bool = ft[3] and (float(ft[2]) < 1e-4 or k == "toe")
						if planted and prev.has(key):
							var p: Vector3 = prev[key]
							slide = maxf(slide, Vector2(pts[k].x - p.x, pts[k].z - p.z).length() / dt)
						if planted:
							prev[key] = pts[k]
						else:
							prev.erase(key)
				t += dt
			var cap := SLIDE_RUN if clip == "run" else SLIDE_WALK
			check(slide <= cap and low >= GROUND - SINK,
				"%s %s: planted paw drift %.3f m/s (cap %.2f), lowest sole %+.4f m vs floor" % [n, clip, slide, cap, low - GROUND])
		root.free()

var results := {}

## The walk-test course through the real AnimationTree at a fixed frame rate: every fox gets to
## every mark and faces where it was told; foxes, paws and floor never pass through each other.
func course(fps: float) -> void:
	var stage: Node3D = load("res://fox_walk/walk_test.tscn").instantiate()
	stage.auto_drive = false
	stage.dressed = false
	get_root().add_child(stage)
	var dt := 1.0 / fps
	var t := 0.0
	var reached := {}
	var low := 9.0
	var gap := 9.0
	var paws := 9.0
	var drift: Array[float] = []
	var prev := {}
	for i in stage.movers.size():
		reached[i] = []
		var mover: Node3D = stage.movers[i]
		# Connected after the stage's own handler, which has already queued the next mark, so the
		# mark just reached comes from the course list, not the mover.
		mover.arrived.connect(func():
			var mark: Array = stage.course(i)[reached[i].size()]
			reached[i].append([mover.position, mover.rotation.y, mark[0], mark[1]]))
	var window := maxi(1, roundi(fps / 20.0))
	var frame := 0
	while not stage.finished() and t < 90.0:
		stage.step(dt)
		t += dt
		frame += 1
		for i in stage.movers.size():
			var m: Node3D = stage.movers[i]
			var sk: Skeleton3D = m.fox.find_children("*", "Skeleton3D", true, false)[0]
			var ankles := []
			for side in ["footL", "footR"]:
				var gp: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side))
				ankles.append(gp.origin)
				for c in [FoxGait.TOE, FoxGait.HEEL]:
					var w: Vector3 = gp * c
					low = minf(low, w.y)
					var key := "%d%s%s" % [i, side, c]
					# Drift is measured over 1/20 s windows at every frame rate, so the compressed
					# clips' sub-millimetre key noise doesn't read as speed at 144 fps.
					if frame % window == 0:
						if w.y < GROUND + 0.002 and prev.has(key) and prev[key].y < GROUND + 0.002:
							drift.append(Vector2(w.x - prev[key].x, w.z - prev[key].z).length() / (dt * window))
						prev[key] = w
			paws = minf(paws, Vector2(ankles[0].x - ankles[1].x, ankles[0].z - ankles[1].z).length())
			for j in range(i + 1, stage.movers.size()):
				gap = minf(gap, (m.position - stage.movers[j].position).length())
	var ok_all: bool = stage.finished()
	var worst_pos := 0.0
	var worst_face := 0.0
	for i in reached:
		for r in reached[i]:
			worst_pos = maxf(worst_pos, (r[0] - r[2]).length())
			if not is_nan(r[3]):
				worst_face = maxf(worst_face, absf(wrapf(r[1] - r[3], -PI, PI)))
		ok_all = ok_all and reached[i].size() == 3
	drift.sort()
	var p95: float = drift[int(drift.size() * 0.95)] if drift.size() > 0 else 0.0
	var top: float = drift[-1] if drift.size() > 0 else 0.0
	check(ok_all and worst_pos <= 0.035 and rad_to_deg(worst_face) <= 1.5,
		"%3d fps course: all 4 foxes reached 3 marks in %.2f s (worst miss %.3f m, facing off %.2f deg)" % [fps, t, worst_pos, rad_to_deg(worst_face)])
	check(low >= GROUND - SINK and gap >= 0.9 and paws >= 0.17,
		"%3d fps course: lowest sole %+.4f m vs floor, closest foxes %.2f m apart, paws never closer than %.2f m" % [fps, low - GROUND, gap, paws])
	check(p95 <= COURSE_P95 and top <= COURSE_MAX, "%3d fps course: grounded-paw drift p95 %.3f m/s, max %.3f m/s (starts, stops and steering included)" % [fps, p95, top])
	var ends := []
	for m in stage.movers:
		ends.append([m.position, m.rotation.y])
	results[fps] = [t, ends]
	stage.free()

func frame_rate_independent() -> void:
	var base: Array = results[60.0]
	var worst_t := 0.0
	var worst_p := 0.0
	for fps in results:
		worst_t = maxf(worst_t, absf(results[fps][0] - base[0]))
		for i in base[1].size():
			worst_p = maxf(worst_p, (results[fps][1][i][0] - base[1][i][0]).length())
	# Each start, stop, turn and settle step begins on a frame boundary, so a slow frame rate can
	# add up to a frame per change (about a dozen changes per fox): 0.4 s at 20 fps.
	check(worst_t <= 0.4 and worst_p <= 0.02,
		"same course at 20/30/60/144 fps: finish time within %.2f s, end spots within %.3f m" % [worst_t, worst_p])
