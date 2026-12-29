extends SceneTree
## How everyone moves, in numbers, so the crew can be compared side by side: for each fox and each state
## the tail's swing (degrees across), beats a second, fastest turn (deg/s) and hardest jerk, then the
## chest, head and paws. For each enemy: how far the idle's end is from its start, and each clip's
## fastest bone. Prints tab-separated rows.
##   godot --headless --path project --fixed-fps 60 --script res://tools/measure_motion.gd [-- foxes|foes]

const Arena = preload("res://campaign/arena.gd")
const Table = preload("res://foes/table.gd")
const CREW := ["vig", "blitzo", "torque", "claude", "draper"]
const STATES := ["stand", "talk", "walk", "attack", "cast", "hit", "win", "slump"]
const FPS := 60.0
var arena: Node3D

func _initialize() -> void:
	arena = Arena.new()
	root.add_child(arena)
	run.call_deferred()

func run() -> void:
	await process_frame
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or only[0] == "foxes":
		await foxes()
	if only.is_empty() or only[0] == "foes":
		await foes()
	print("MEASURE DONE")
	quit()

func foxes() -> void:
	print("fox\tstate\ttail_deg\ttail_hz\ttail_deg_s\ttail_deg_s2\tbrush_deg_s\tchest_deg_s\thead_deg_s\tpaw_m_s\tworst_step_deg")
	arena.add_enemy("foe", "tick", Vector3(0, 0, 0))
	for id in CREW:
		arena.add_fox(id, Vector3(2, 0, 2), PI)
		for s in STATES:
			arena.place(id, Vector3(2, 0, 2), PI)
			arena.pose(id, "", "")
			arena.actors[id].act.mood("")
			for k in 60: await process_frame
			var frames := 90
			match s:
				"stand": frames = 480
				"talk":
					frames = 300
					arena.actors[id].act.line("A line long enough to get a turn of the wrist from him.", 5.0)
				"walk":
					frames = 150
					arena.stroll(id, Vector3(2, 0, 0), PI, 2.5)
				"attack": arena.lunge(id, "foe")
				"cast": arena.cast(id, Color.WHITE)
				"hit": arena.flinch(id, Color.WHITE, true, "foe")
				"win":
					frames = 240
					arena.pose(id, "hero", "happy")
				"slump": arena.pose(id, "slump", "worried")
			await measure(id, s, frames)
			if s == "walk": arena.place(id, Vector3(2, 0, 2), PI)
		arena.actors[id].root.visible = false

func measure(id: String, state: String, frames: int) -> void:
	var skel: Skeleton3D = arena.actors[id].mover.skel
	var hip: int = skel.find_bone("pelvis")
	var track := {"tail_01": [], "tail_02": [], "spine_03": [], "Head": [], "hand_l": []}
	for k in frames:
		await process_frame
		for b in track:
			track[b].append(skel.get_bone_global_pose(skel.find_bone(b)))
	var out := [id, state]
	var yaws := []
	for p in track.tail_01:
		var d: Vector3 = (p as Transform3D).basis * skel.get_bone_global_rest(skel.find_bone("tail_01")).basis.inverse() * Vector3.BACK
		yaws.append(rad_to_deg(atan2(d.x, d.z)))
	var lo: float = yaws.min()
	var hi: float = yaws.max()
	var mid := (lo + hi) / 2.0
	var turns := 0
	for k in range(1, yaws.size()):
		if (yaws[k] - mid) * (yaws[k - 1] - mid) < 0.0: turns += 1
	var sp := speeds(track.tail_01)
	out += [hi - lo, turns / 2.0 / (frames / FPS), sp.max(), jerk(track.tail_01), speeds(track.tail_02).max(), speeds(track.spine_03).max(), speeds(track.Head).max()]
	var paw := 0.0
	for k in range(1, frames):
		paw = maxf(paw, (track.hand_l[k].origin - track.hand_l[k - 1].origin).length() * FPS)
	out += [paw, sp.max() / FPS]
	print("\t".join(out.map(func(x): return x if x is String else "%.1f" % x)))

func speeds(t: Array) -> Array:
	var out := []
	for k in range(1, t.size()):
		out.append(rad_to_deg((t[k] as Transform3D).basis.get_rotation_quaternion().angle_to((t[k - 1] as Transform3D).basis.get_rotation_quaternion())) * FPS)
	return out

func jerk(t: Array) -> float:
	var worst := 0.0
	var was := Vector3.ZERO
	for k in range(1, t.size()):
		var turn: Quaternion = t[k].basis.get_rotation_quaternion() * t[k - 1].basis.get_rotation_quaternion().inverse()
		if turn.w < 0.0: turn = -turn
		var v := 2.0 * Vector3(turn.x, turn.y, turn.z)      # small angles
		if k > 1: worst = maxf(worst, rad_to_deg((v - was).length()) * FPS * FPS)
		was = v
	return worst

func foes() -> void:
	print("foe\tclip\tlength\tseam_deg\tseam_m\tfastest_deg_s\tfastest_m_s\tbone\tidle_beats\tstart_jump_deg")
	for id in Table.FOES:
		arena.clear_enemies()
		var a: Dictionary = arena.add_enemy("e", id, Vector3.ZERO)
		await process_frame
		a.root.set_process(false)
		a.rig.set_process(false)
		var sk: Skeleton3D = a.rig.find_children("*", "Skeleton3D", true, false)[0]
		var pl: AnimationPlayer = a.rig.player
		pl.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var rest0 := []
		for clip in ["idle", "attack", "cast", "hit", "down", "ko"]:
			var n := int(pl.get_animation(clip).length * FPS)
			var was := []
			var first := []
			var top := 0.0
			var topm := 0.0
			var who := ""
			for k in n + 1:
				pl.play(clip, 0.0)
				pl.seek(minf(k / FPS, pl.get_animation(clip).length - (0.0005 if clip == "idle" else 0.0)), true)
				var now := []
				for b in sk.get_bone_count(): now.append(sk.get_bone_global_pose(b))
				if k == 0: first = now
				if k == 0 and clip == "idle": rest0 = now
				for b in was.size():
					var w: float = rad_to_deg(now[b].basis.get_rotation_quaternion().angle_to(was[b].basis.get_rotation_quaternion())) * FPS
					topm = maxf(topm, (now[b].origin - was[b].origin).length() * FPS * a.rig.k)
					if w > top:
						top = w
						who = sk.get_bone_name(b)
				was = now
			var sd := 0.0
			var sm := 0.0
			var jump := 0.0
			for b in was.size():
				sd = maxf(sd, rad_to_deg(was[b].basis.get_rotation_quaternion().angle_to((first if clip == "idle" else rest0)[b].basis.get_rotation_quaternion())))
				sm = maxf(sm, (was[b].origin - (first if clip == "idle" else rest0)[b].origin).length() * a.rig.k)
				jump = maxf(jump, rad_to_deg(first[b].basis.get_rotation_quaternion().angle_to(rest0[b].basis.get_rotation_quaternion())))
			print("\t".join([id, clip, "%.2f" % pl.get_animation(clip).length, "%.1f" % sd, "%.3f" % sm, "%.0f" % top, "%.2f" % topm, who, "", "%.1f" % jump]))
