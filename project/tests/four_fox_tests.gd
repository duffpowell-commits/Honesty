extends SceneTree
## The four-fox opening (T-057): the hand-built Blitzo, Torque and Claude beside Vig. Builds
## the real Stage and steps it at game rate. Run from project/:
##   godot --headless --path . --script res://tests/four_fox_tests.gd
## Prints one line per check, then "FOUR FOX PASS" (exit 0) or "FOUR FOX FAIL" (exit 1).
## Builder checks, not acceptance.

const Stage = preload("res://episode/stage.gd")
const RigMover = preload("res://fox_walk/rig_mover.gd")
const VigMover = preload("res://fox_walk/vig_mover.gd")
const DT := 1.0 / 30.0
## The approved rigs, whose bones the hand-built foxes stand on: still here, unchanged, out of the export.
## Honesty assets/fox-rigs-approved @ edde8714, handoff/APPROVED-FOX-RIG-INTAKE.md.
const RIGS := {1: ["res://cast/rigs/Blitzo-35k-KinemIQ-talking.glb", "0c776d022da5f4f5a97c38f5ebd027995565d6f115b4c46a9bfb9cfddfddb802"],
	2: ["res://cast/rigs/Torque-35k-KinemIQ-talking.glb", "c18d92b13ca65fff8d7729afeba64892538c5912ebccc3d663dbab0b7bbe7564"],
	3: ["res://cast/rigs/Claude-35k-KinemIQ-talking.glb", "d6c9e506bf0c1978c3e7c92d8cd5fa0e7ccf969ca1dbe1950d344d34d113a08e"]}
const HAND := {1: "res://cast/hand/blitzo.glb", 2: "res://cast/hand/torque.glb", 3: "res://cast/hand/claude.glb"}

var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _gpose(skel: Skeleton3D, b: int) -> Transform3D:
	var t := skel.get_bone_pose(b)
	var p := skel.get_bone_parent(b)
	return t if p < 0 else _gpose(skel, p) * t

func _run() -> void:
	for i in RIGS:
		check(FileAccess.get_sha256(RIGS[i][0]) == RIGS[i][1], "%s is the approved file, byte for byte" % RIGS[i][0].get_file())
	var stage := Stage.new()
	root.add_child(stage)
	stage.set_process(false)
	await process_frame
	check(stage.mover(0).get_script() == VigMover, "Vig keeps the pilot's mover")
	for i in RIGS:
		var m: Node3D = stage.mover(i)
		var name: String = Stage.NAMES[i]
		check(m.get_script() == RigMover and m.fox.scene_file_path == HAND[i], "%s is the hand-built model, on the rig mover" % name)
		var approved: Node3D = load(RIGS[i][0]).instantiate()
		var bones: Skeleton3D = approved.find_children("*", "Skeleton3D", true, false)[0]
		var apart := 0.0 if bones.get_bone_count() == m.skel.get_bone_count() else INF
		for k in bones.get_bone_count():
			var there: int = m.skel.find_bone(bones.get_bone_name(k))
			apart = maxf(apart, INF if there < 0 else bones.get_bone_global_rest(k).origin.distance_to(m.skel.get_bone_global_rest(there).origin))
		check(apart < 0.001, "%s has the approved rig's own bones, in the same places" % name)
		check(m.idle_clip == "talk_kinemiq", "%s stands on the clip the gestures were posed over" % name)
		approved.free()
		var overrides := 0
		for part in m.fox.find_children("*", "MeshInstance3D", true, false):
			for k in part.get_surface_override_material_count():
				if part.get_surface_override_material(k) != null:
					overrides += 1
			if part.material_override != null:
				overrides += 1
		check(overrides == 0, "%s keeps the rig's own textures (no cast paint)" % name)
		var attach := 0
		for c in m.skel.get_children():
			if c is BoneAttachment3D:
				attach += 1
		check(attach == 0, "%s wears no cast shoulder patch" % name)
	# Paws on the floor through the idle: the lowest sole sits on the floor, give or take 1.5 cm.
	var lows := {}
	for i in RIGS:
		lows[i] = INF
	for k in 120:
		stage.step(DT)
		for i in RIGS:
			var m: Node3D = stage.mover(i)
			var sole := INF
			for b in ["foot_l", "foot_r"]:
				sole = minf(sole, (m.rig.transform * _gpose(m.skel, m.skel.find_bone(b))).origin.y)
			lows[i] = minf(lows[i], sole)
	for i in RIGS:
		var m: Node3D = stage.mover(i)
		var mesh_bottom := INF
		var foot_rest := INF
		for part in m.fox.find_children("*", "MeshInstance3D", true, false):
			mesh_bottom = minf(mesh_bottom, part.get_aabb().position.y)
		for b in ["foot_l", "foot_r"]:
			foot_rest = minf(foot_rest, m.skel.get_bone_global_rest(m.skel.find_bone(b)).origin.y)
		var paw: float = lows[i] - (foot_rest - mesh_bottom)
		check(absf(paw) < 0.015, "%s's lowest paw meets the floor in his idle (%.1f cm)" % [Stage.NAMES[i], paw * 100.0])
	# Their idle plays (it is the rig's own clip, looped back and forth).
	for i in RIGS:
		var m: Node3D = stage.mover(i)
		check(m.player.is_playing() and m.player.current_animation == m.idle_clip, "%s plays his own talking idle" % Stage.NAMES[i])
	# No walk clip yet: a move is a cut, never a slide.
	var t: Node3D = stage.mover(2)
	var from: Vector3 = t.position
	var line: Array = stage.crew.marks["line_torque"]
	stage.go(2, "line_torque")
	var between := false
	var steps := 0
	while t.busy() and steps < 300:
		stage.step(DT)
		steps += 1
		var on_from := t.position.distance_to(from) < 0.001
		var on_to := Vector2(t.position.x - line[0].x, t.position.z - line[0].z).length() < 0.001
		between = between or not (on_from or on_to)
	check(not between and t.position.distance_to(Vector3(line[0].x, 0, line[0].z)) < 0.001, "Torque cuts to the line, never sliding between spots")
	check(absf(wrapf(t.rotation.y - float(line[1]), -PI, PI)) < 0.001, "and faces the line's way")
	check(t.rig.position.y == t.floor_y and t.floor_y > 0.5, "his rig holds the measured floor offset (%.3f m)" % t.floor_y)
	# Acting is on for the rig foxes: Blitzo's stamp moves his arm off his idle.
	var b: Node3D = stage.mover(1)
	stage.gesture(1, "stamp_up")
	for k in 12:
		stage.step(DT)
	var a: Animation = b.player.get_animation(b.idle_clip)
	var off := 0.0
	for side in ["upperarm_l", "upperarm_r"]:
		var arm: int = b.skel.find_bone(side)
		var tr := a.find_track(NodePath(str(b.skel.get_parent().name) + "/Skeleton3D:" + side), Animation.TYPE_ROTATION_3D)
		var base: Quaternion = a.rotation_track_interpolate(tr, b.player.current_animation_position) if tr >= 0 \
			else b.skel.get_bone_rest(arm).basis.get_rotation_quaternion()
		off = maxf(off, b.skel.get_bone_pose_rotation(arm).angle_to(base))
	check(off > 0.3, "Blitzo's acting moves his arm (%.0f deg off his idle)" % rad_to_deg(off))
	# Claude switched off: gray, his own textures kept underneath; back on restores them.
	stage.set_offline(true)
	var c: Node3D = stage.mover(3)
	var part: MeshInstance3D = c.fox.find_children("*", "MeshInstance3D", true, false)[0]
	var gray: Material = part.get_surface_override_material(0)
	check(gray is BaseMaterial3D and (gray as BaseMaterial3D).albedo_texture != null, "offline Claude is tinted gray over his own texture")
	stage.set_offline(false)
	check(part.get_surface_override_material(0) == null, "back online he wears his own material again")
	# Fable: shows on the hidden cast Claude standing where Claude stands, and wears Claude's acting.
	stage.set_fable(true)
	stage.gesture(3, "check_hands")
	for k in 15:
		stage.step(DT)
	var shown := 0
	for p in c.fox.find_children("*", "MeshInstance3D", true, false):
		if p.visible:
			shown += 1
	check(shown == 0 and stage.fable_body.visible, "with Fable on, Claude's rig hides and Fable shows")
	check(stage.fable_driver.global_position.distance_to(c.body_position()) < 0.001, "Fable stands where Claude stands")
	check(stage.fable_act.pose_name == "check_hands", "Fable wears Claude's gesture")
	stage.set_fable(false)
	print("FOUR FOX PASS" if failed == 0 else "FOUR FOX FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
