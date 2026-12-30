extends SceneTree
## How the crew moves, on the real arena: every fox's tail keeps the crew's pace (Blitzo's used to beat five
## times faster than anyone's), mouths move with the words and shut after them, and each fox's own fight
## moves start on time, hold him down while he is down and give him back standing.
##   godot --headless --path project --fixed-fps 60 --script res://tests/crew_motion_tests.gd
const Arena = preload("res://campaign/arena.gd")
const CREW := ["vig", "blitzo", "torque", "claude", "draper"]
const FASTEST := 110.0         # degrees a second a standing fox's tail may turn at
var arena: Node3D
var fails := 0
var checks := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what)

func _initialize() -> void:
	arena = Arena.new()
	root.add_child(arena)
	_run.call_deferred()

func wait(seconds: float) -> void:
	for k in int(seconds * 60.0):
		await process_frame

func _run() -> void:
	await process_frame
	for k in 5:
		arena.add_fox(CREW[k], Vector3((k - 2) * 1.2, 0, 2.5), PI)
	arena.add_enemy("foe", "tick", Vector3.ZERO)
	await wait(0.5)
	await _tails()
	if arena.has_method("_beat"):
		await _faces()
		await _moves()
	else:
		check(false, "the foxes have no moves of their own")
	print("CREW MOTION %s (%d checks, %d failed)" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(0 if fails == 0 else 1)

func tail(id: String) -> Quaternion:
	var s: Skeleton3D = arena.actors[id].mover.skel
	return s.get_bone_global_pose(s.find_bone("tail_01")).basis.get_rotation_quaternion()

func _tails() -> void:
	var was := {}
	var top := {}
	for k in 480:
		await process_frame
		for id in CREW:
			var now := tail(id)
			if was.has(id):
				top[id] = maxf(top.get(id, 0.0), rad_to_deg(now.angle_to(was[id])) * 60.0)
			was[id] = now
	var order: Array = top.values()
	order.sort()
	for id in CREW:
		check(top[id] < FASTEST, "%s's tail turns at %.0f degrees a second standing still" % [id, top[id]])
	check(order[4] < order[3] * 2.0, "the liveliest tail is %.1f times the next one" % (order[4] / order[3]))
	check(top.blitzo == order[4], "Blitzo still has the liveliest tail")

func jaw(id: String) -> float:
	var f = arena.actors[id].act.hand_face
	return f.mesh.get_blend_shape_value(f.slots.jaw_open)

func _faces() -> void:
	for id in CREW:
		check(jaw(id) == 0.0, "%s stands with his mouth shut" % id)
		arena.talk(id, 1.5, "Nobody checked the light, so I did.")
	var wide := {}
	for k in 90:
		await process_frame
		for id in CREW:
			wide[id] = maxf(wide.get(id, 0.0), jaw(id))
	await wait(0.3)
	for id in CREW:
		check(wide[id] > 0.15 and wide[id] < 0.7, "%s's mouth opens %.2f on a line" % [id, wide[id]])
		check(jaw(id) == 0.0, "%s's mouth is shut after it" % id)

func _moves() -> void:
	for id in CREW:
		var a: Dictionary = arena.actors[id]
		var smile: int = a.act.hand_face.slots.smile
		var glare: int = a.act.hand_face.slots.brow_down
		var face: MeshInstance3D = a.act.hand_face.mesh
		check(absf(arena.lunge(id, "foe") - 0.34) < 0.001, "%s's strike lands at 0.34 s" % id)
		check(a.beats.clip == "attack", "%s has a strike of his own" % id)
		await wait(0.34)
		check(face.get_blend_shape_value(glare) > 0.2, "%s means it" % id)
		await wait(1.2)
		check(a.beats.clip == "" and a.act.now.is_empty(), "%s stands again after a strike" % id)
		check(face.get_blend_shape_value(glare) < 0.05, "%s's face rests after a strike" % id)
		arena.cast(id, Color.WHITE)
		check(a.beats.clip == "cast", "%s has a cast of his own" % id)
		await wait(1.0)
		arena.flinch(id, Color.WHITE, true, "foe")
		check(a.beats.clip == "hit", "%s takes a hit his own way" % id)
		arena.knock_down(id)
		check(a.beats.clip == "down", "%s going down replaces the flinch" % id)
		await wait(1.5)
		check(a.beats.clip == "down" and not a.act.now.is_empty(), "%s stays down" % id)
		arena.flinch(id, Color.WHITE, false, "foe")
		await wait(0.8)
		check(a.beats.clip == "down", "a hit on %s while he is down leaves him down" % id)
		arena.stand_up(id)
		await wait(1.0)
		check(a.beats.clip == "" and a.act.now.values().all(func(v): return v.length() < 0.5), "%s gets up" % id)
		arena.knock_out(id)
		await wait(1.0)
		check(a.beats.clip == "ko", "%s stays out" % id)
		arena.set_reduced(true)
		await wait(0.1)
		check(a.act.pose_name == "slump", "reduced motion keeps %s lying as he was" % id)
		check(arena.actors[id].beats.clip == "", "reduced motion plays none of %s's moves" % id)
		arena.set_reduced(false)
		arena.revive(id)
		check(a.beats.clip == "revive", "%s comes back his own way" % id)
		await wait(0.3)
		check(face.get_blend_shape_value(smile) > 0.1, "%s is glad to be back" % id)
		await wait(0.8)
		arena.place(id, a.home, PI)
		await wait(0.4)
	# Beats and then something else at once: nobody's arms may jump.
	var worst := 0.0
	for id in CREW:
		var s: Skeleton3D = arena.actors[id].mover.skel
		var paw := s.find_bone("hand_l")
		arena.cast(id, Color.WHITE)
		await wait(0.3)
		var was := s.get_bone_global_pose(paw).origin
		arena.pose(id, "hero", "happy")
		for k in 30:
			await process_frame
			var now := s.get_bone_global_pose(paw).origin
			worst = maxf(worst, now.distance_to(was) * 60.0)
			was = now
	check(worst < 8.0, "called off mid-cast, a paw moves at %.1f m/s" % worst)
