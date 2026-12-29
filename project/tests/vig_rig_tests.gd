extends SceneTree
## The hand-built Vig, on the approved rig's bones, in the real office (T-057). Builds the real Stage, steps it at game rate and
## checks what Duff asked for. Run from project/:
##   godot --headless --path . --script res://tests/vig_rig_tests.gd
## Prints one line per check, then "VIG RIG PASS" (exit 0) or "VIG RIG FAIL" (exit 1).
## These are builder checks, not acceptance: Torque reviews the build and Vig judges the motion.

const Stage = preload("res://episode/stage.gd")
const VigMover = preload("res://fox_walk/vig_mover.gd")
const DT := 1.0 / 30.0
const RIG_SHA := "ef4bfc05c13ab63114c4e81b60ab79d4dced66bfcd9cafa6f2770f656137201b"
## The desks in the room (stage._room): centre, yaw; each is 2.2 m by 1.0 m.
const DESKS := [[Vector3(-2.55, 0, -2.1), 0.0], [Vector3(0.25, 0, -2.1), 0.0], [Vector3(2.5, 0, -2.1), 0.0], [Vector3(-3.25, 0, 0.75), PI / 2]]
const PAD := 0.2
const DERIVED_SHA := "8f393f819fee21729941dc5e1f85015893197bfde819f3bd2d49cc9f91f9e0dd"
const LIB_SHA := "edf56f42acc62c5738ece5b85be73589e0f1e78d97268767f3f5d95d56f5ffb1"

var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(FileAccess.get_sha256("res://cast/vig_rig/vig_rig.glb") == RIG_SHA, "vig_rig.glb is the approved rig, byte for byte")
	check(FileAccess.get_sha256("res://cast/vig_rig/vig_rig_lidfix.glb") == DERIVED_SHA, "vig_rig_lidfix.glb is the derived copy (lid weights only)")
	check(FileAccess.get_sha256("res://cast/vig_rig/vig_pilot_anims.res") == LIB_SHA, "vig_pilot_anims.res is Blitzo's baked library, byte for byte")
	var stage := Stage.new()
	root.add_child(stage)
	stage.set_process(false)
	await process_frame
	var m: Node3D = stage.mover(0)
	check(m.get_script() == VigMover, "Vig walks on the Vig mover (one mover, the pilot library)")
	var fox: Node3D = m.fox
	check(fox.scene_file_path == "res://cast/hand/vig.glb", "the game builds Vig from the hand-built model: %s" % fox.scene_file_path)
	var approved: Node3D = load("res://cast/vig_rig/vig_rig.glb").instantiate()
	var bones: Skeleton3D = approved.find_children("*", "Skeleton3D", true, false)[0]
	var apart := 0.0 if bones.get_bone_count() == m.skel.get_bone_count() else INF
	for k in bones.get_bone_count():
		var there: int = m.skel.find_bone(bones.get_bone_name(k))
		apart = maxf(apart, INF if there < 0 else bones.get_bone_global_rest(k).origin.distance_to(m.skel.get_bone_global_rest(there).origin))
	check(apart < 0.001, "he has the approved rig's own bones, in the same places")
	approved.free()
	var meshes := {}
	for part in fox.find_children("*", "MeshInstance3D", true, false):
		meshes[part.name] = part
	var overrides := 0
	for part in meshes.values():
		for k in part.get_surface_override_material_count():
			if part.get_surface_override_material(k) != null:
				overrides += 1
		if part.material_override != null:
			overrides += 1
	check(overrides == 0, "Vig keeps the rig's own materials (no paint, no override): %d overrides" % overrides)
	var tex: Texture2D = (meshes.values()[0].mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
	check(tex != null and tex.get_width() == 2048, "his body keeps its 2048 px texture")
	var bone_patches := 0
	for c in m.skel.get_children():
		if c is BoneAttachment3D:
			bone_patches += 1
	check(bone_patches == 0, "no cast shoulder patch glued onto his rig")

	# --- the cinematic: step_turn_settle ends on his desk mark, the mover standing still meanwhile ---
	var mark: Array = stage.crew.marks["arrive_vig"]
	stage.vig_settle_in("arrive_vig")
	var start: Vector3 = m.position
	var start_yaw: float = m.rotation.y
	var with_lid: Array = meshes.values().filter(func(p): return p.find_blend_shape_by_name(VigMover.BLINK) >= 0)      # his face is a mesh of its own
	var lid: MeshInstance3D = with_lid[0] if with_lid.size() == 1 else meshes.values()[0]
	var closed := lid.find_blend_shape_by_name(VigMover.BLINK)
	check(closed >= 0 and m.lid == lid, "his third eye has its own blink shape (tools/rig/vig_third_blink.py)")
	var lid_after_settle := 0.0
	var mover_still := true
	var rig_moved := 0.0
	var t := 0.0
	var acting_floor := true
	var clear := true
	var gap := INF
	while m.cine and t < 10.0:
		stage.step(DT)
		t += DT
		if m.cine: mover_still = mover_still and m.position.is_equal_approx(start) and is_equal_approx(m.rotation.y, start_yaw)
		rig_moved = maxf(rig_moved, Vector2(m.rig.position.x, m.rig.position.z).length())
		if m.cine:
			var b: Vector3 = m.body_position()
			for d in DESKS:
				var local := Vector2(b.x - d[0].x, b.z - d[0].z).rotated(-float(d[1]))
				clear = clear and (absf(local.x) > 1.1 + PAD or absf(local.y) > 0.5 + PAD)
			for k in range(1, 4):
				gap = minf(gap, Vector2(b.x - stage.mover(k).position.x, b.z - stage.mover(k).position.z).length())
		if m.cine and m.player.current_animation_position >= 112.0 / 30.0:
			lid_after_settle = maxf(lid_after_settle, lid.get_blend_shape_value(closed))
		acting_floor = acting_floor and absf(m.rig.position.y - VigMover.FLOOR) < 1e-4 if m.cine else acting_floor
	check(absf(t - 6.7) < 0.1, "the cinematic plays at game speed: %.2f s (clip 6.70 s)" % t)
	check(clear, "his whole walk stays clear of every desk (%.2f m margin)" % PAD)
	check(gap >= 0.7, "and never comes within 0.7 m of another fox (closest %.2f m)" % gap)
	check(mover_still, "while it plays the mover stands still: the clip is the only thing moving him")
	check(rig_moved > 1.9, "the clip's root moves the rig itself (%.2f m)" % rig_moved)
	check(acting_floor, "the clip's floor offset (+0.904 m) holds through the cinematic with acting on")
	check(lid_after_settle >= 0.95, "his third eye closes in the office after he settles (peak %.2f)" % lid_after_settle)
	check(lid.get_blend_shape_value(closed) == 0.0, "and it is open when play takes over")
	var end_pos: Vector3 = m.position
	var end_yaw: float = m.rotation.y
	var pos_err := Vector2(end_pos.x - mark[0].x, end_pos.z - mark[0].z).length()
	var yaw_err := absf(rad_to_deg(wrapf(end_yaw - float(mark[1]), -PI, PI)))
	check(pos_err < 0.005 and yaw_err < 0.5, "he ends on his arrival mark: %.1f mm, %.2f deg off" % [pos_err * 1000.0, yaw_err])
	check(m.rig.position.is_equal_approx(Vector3(0, VigMover.FLOOR, 0)) and m.rig.basis.is_equal_approx(Basis()),
		"at the hand-over the rig node is back at the floor offset, the mover owns him again")
	check(m.body_position().distance_to(m.global_position) < 0.001, "shadow and name tag ride on his body at the end")
	for k in 30:
		stage.step(DT)
	check(m.state() == "idle" and not m.busy(), "then he stands in the in-place idle: %s" % m.state())

	# --- skip: the same end, from anywhere in the clip ---
	var skips_ok := true
	for cut_at in [0.4, 2.0, 3.9, 6.0]:
		stage.vig_settle_in("arrive_vig")
		var s := 0.0
		while s < cut_at:
			stage.step(DT)
			s += DT
		stage.vig_settled()
		var d := m.position.distance_to(end_pos)
		var y := absf(wrapf(m.rotation.y - end_yaw, -PI, PI))
		skips_ok = skips_ok and d < 0.001 and y < deg_to_rad(0.05) and not m.cine \
			and m.rig.position.is_equal_approx(Vector3(0, VigMover.FLOOR, 0))
	check(skips_ok, "skipping at 0.4, 2.0, 3.9 or 6.0 s lands him in the same end state as watching")
	stage.vig_settle_in("arrive_vig")
	for k in 20:
		stage.step(DT)
	stage.go(0, "line_vig")
	check(not m.cine, "a new cue mid-clip ends the clip first (never two movement owners)")

	# --- play: the game mover with the in-place loops; acting on top, floor offset untouched ---
	stage.place(0, "desk_vig")
	stage.go(0, "line_vig")
	var walked := false
	var floor_ok := true
	var root_tracks_ok := true
	var legs_ok := true
	var arm_moved := false
	var lib: AnimationLibrary = m.player.get_animation_library("pilot")
	var thigh: int = m.skel.find_bone("thigh_l")
	var arm: int = m.skel.find_bone("upperarm_l")
	stage.gesture(0, "point")
	stage.acts[0].hop()
	var w := 0.0
	while (m.busy() or w < 0.5) and w < 20.0:
		stage.step(DT)
		w += DT
		walked = walked or m.player.current_animation == VigMover.WALK_CLIP
		floor_ok = floor_ok and m.rig.position.is_equal_approx(Vector3(0, VigMover.FLOOR, 0))
		root_tracks_ok = root_tracks_ok and m.rig.basis.is_equal_approx(Basis())
		var cur: String = m.player.current_animation
		if cur != "" and m.player.has_animation(cur):
			var a: Animation = m.player.get_animation(cur)
			var tr := a.find_track(NodePath("Vig_Professional_Rig/Skeleton3D:thigh_l"), Animation.TYPE_ROTATION_3D)
			# Away from crossfades, the leg is exactly the clip's: acting never resets the new pose tracks.
			if tr >= 0 and m.settled and w > 1.0:
				var want := a.rotation_track_interpolate(tr, m.player.current_animation_position)
				legs_ok = legs_ok and m.skel.get_bone_pose_rotation(thigh).angle_to(want) < 0.002
			var at := a.find_track(NodePath("Vig_Professional_Rig/Skeleton3D:upperarm_l"), Animation.TYPE_ROTATION_3D)
			if at >= 0:
				arm_moved = arm_moved or m.skel.get_bone_pose_rotation(arm).angle_to(a.rotation_track_interpolate(at, m.player.current_animation_position)) > 0.3
	var line: Array = stage.crew.marks["line_vig"]
	check(walked, "he walks to the line on walk_inplace")
	check(Vector2(m.position.x - line[0].x, m.position.z - line[0].z).length() < 0.05, "and arrives on the line mark")
	check(floor_ok and root_tracks_ok, "in play the rig node holds the floor offset (acting's hop moves the fox, not the rig)")
	check(legs_ok, "acting leaves his legs exactly on the clip's pose")
	check(arm_moved, "the acting layer is on: the point gesture moves his arm off the clip")
	check(m.player.current_animation == VigMover.IDLE_CLIP, "and settles back into idle_inplace")
	var blinks_before: int = m.blinks
	var peak := 0.0
	var other := 0.0
	for k in int(8.0 / DT):
		stage.step(DT)
		peak = maxf(peak, lid.get_blend_shape_value(closed))
		for shape in lid.get_blend_shape_count():
			var on_paw: bool = str(lid.mesh.get_blend_shape_name(shape)).get_slice("_", 0) in ["open", "point"]
			# His paws share the mesh and may still be closing after the point; his two everyday eyes blink (hand_face.gd).
			if shape != closed and not on_paw and str(lid.mesh.get_blend_shape_name(shape)) != "blink":
				other = maxf(other, absf(lid.get_blend_shape_value(shape)))
	check(m.blinks > blinks_before and peak >= 0.75, "standing in play he blinks his third eye (peak %.2f)" % peak)
	check(other == 0.0, "and nothing else on his face moves")

	# --- reduced motion: no cinematic, straight to the mark ---
	stage.reduced = true
	stage.vig_settle_in("arrive_vig")
	check(not m.cine and m.position.distance_to(mark[0]) < 0.001, "reduced motion puts him on the mark without the walk")
	stage.reduced = false

	print("VIG RIG PASS" if failed == 0 else "VIG RIG FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
