extends SceneTree
## The arms and paws of the hand-built foxes (episode/acting.gd, "arms on the approved rigs"):
## at rest they hang or lean on the body with the fingers curled, a gesture is a moment and then the arms
## come down, nothing jumps, and walking arms swing against the legs.
##
##   godot --headless --path project --script res://tests/fox_arms_tests.gd
##
## Prints one line per check, then "FOX ARMS PASS" (exit 0) or "FOX ARMS FAIL" (exit 1).

const Acting = preload("res://episode/acting.gd")
const RigMover = preload("res://fox_walk/rig_mover.gd")
const FOXES := ["vig", "blitzo", "torque", "claude"]      # in Acting's order
const DT := 1.0 / 30.0

var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _at(skel: Skeleton3D, bone: String) -> Vector3:
	var b := skel.find_bone(bone)
	var t := Transform3D()
	while b >= 0:
		t = skel.get_bone_pose(b) * t
		b = skel.get_bone_parent(b)
	return t.origin

func _key(m: Node3D, key: String) -> float:
	for part in m.fox.find_children("*", "MeshInstance3D", true, false):
		var k: int = part.find_blend_shape_by_name(key)
		if k >= 0:
			return part.get_blend_shape_value(k)
	return NAN

func _run() -> void:
	for i in FOXES.size():
		var name: String = FOXES[i]
		var m := RigMover.new()
		root.add_child(m)
		await process_frame
		m.setup(load("res://cast/hand/%s.glb" % name).instantiate())
		m.set_process(false)
		var act := Acting.new(m, i)
		var frame := func(n: int):
			for k in n:
				m.step(DT)
				act.apply(DT)
		frame.call(30)
		var out := 0.0
		var ahead := 0.0
		var open := 0.0
		for side in ["l", "r"]:
			var hand := _at(m.skel, "hand_" + side)
			var hip := _at(m.skel, "thigh_" + side)
			out = maxf(out, absf(hand.x) - absf(hip.x))
			ahead = maxf(ahead, hand.z - _at(m.skel, "spine_01").z)
			for key in ["open_", "point_"]:
				open = maxf(open, absf(_key(m, key + side)))
		check(out < 0.24 and ahead < 0.26, "%s: at rest his paws stay by his body (%.0f cm out from the hip, %.0f cm ahead)" % [name, out * 100, ahead * 100])
		check(open < 0.02, "%s: and his fingers are curled" % name)
		# Every pose, one after the other: the wrists never jump, nothing breaks, and moments end by themselves.
		var fastest := 0.0
		var stuck := []
		var bad := false
		for pose in Acting.ARMS.keys() + ["ask"]:
			act.gesture(pose)
			var was := [_at(m.skel, "hand_l"), _at(m.skel, "hand_r")]
			for k in 24:
				frame.call(1)
				var now := [_at(m.skel, "hand_l"), _at(m.skel, "hand_r")]
				for s in 2:
					bad = bad or not now[s].is_finite()
					fastest = maxf(fastest, now[s].distance_to(was[s]) / DT)
				was = now
			if Acting.MOMENTS.has(pose):
				frame.call(int(Acting.MOMENTS[pose] / DT) + 30)
				var off := 0.0
				for side in ["R", "L"]:
					for n in 8:
						off = maxf(off, absf(act.arm_is[side][n] - Acting.STAND[i][side][n]))
				if off > 4.0 or act.pose_name != "":
					stuck.append("%s (%.0f deg off)" % [pose, off])
		check(not bad and fastest < 9.0, "%s: no pose makes a wrist jump (fastest %.1f m/s)" % [name, fastest])
		check(stuck.is_empty(), "%s: a gesture is a moment, then his arms come down %s" % [name, ", ".join(stuck)])
		# Talking: questions open a paw, some lines get a small turn of it, the rest are said with the arms down.
		var made := []
		for words in ["Did you actually test the fix?", "Quiet morning. Nobody touch anything.", "Quiet morning. Nobody touch anything.", "No."]:
			act.line(words, 1.0)
			made.append(act.pose_name)
			frame.call(75)
		check(made == ["ask", "", "say", ""], "%s: small gestures only on some lines: %s" % [name, made])
		# Walking: each arm goes with the other side's leg.
		act.gesture("")
		m.go_to(m.position + Vector3(0, 0, 4.0))
		var together := 0.0
		var swing := 0.0
		for k in 110:
			frame.call(1)
			if k > 35:
				var arms: float = _at(m.skel, "hand_l").z - _at(m.skel, "hand_r").z
				var legs: float = _at(m.skel, "foot_l").z - _at(m.skel, "foot_r").z
				together += arms * legs
				swing = maxf(swing, absf(arms))
		check(together < 0.0 and swing > 0.10, "%s: walking, his arms swing against his legs (%.0f cm apart at most)" % [name, swing * 100])
		m.free()
	print("FOX ARMS PASS" if failed == 0 else "FOX ARMS FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
