extends SceneTree
## Fox crew + in-play fox floor checks. Run headless from project/:
##   godot --headless --path . --script res://tests/fox_crew_tests.gd
## Prints one line per check and "FOX CREW PASS" (exit 0) or "FOX CREW FAIL" (exit 1).
## Any saved shift in user:// is put back as it was when the run ends.

const FoxCrew = preload("res://fox_walk/fox_crew.gd")
const FoxFloor = preload("res://fox_walk/fox_floor.gd")
const FoxGait = preload("res://fox_walk/fox_gait.gd")
const NAMES := ["vig", "blitzo", "torque", "claude"]
const GROUND := 0.048
const SINK := 0.002
const DRIFT_P95 := 0.03      # m/s, grounded paws, the same bar as the walk course
const DRIFT_MAX := 0.3
const BODY := 0.7            # m, closest two foxes' centres may come
const LIMBS := 0.15          # m, closest any two joints of different foxes may come (neighbours
                             # standing in the row are 0.26 apart, hand to hand)
const SAVE := "user://chapter_shift.cfg"
const DT := 1.0 / 30.0

var failed := 0
var kept_save := ""
var had_save := false

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)

func _run() -> void:
	had_save = FileAccess.file_exists(SAVE)
	if had_save:
		kept_save = FileAccess.get_file_as_string(SAVE)
	crew_commands()
	crew_reservation()
	crew_reduced()
	await floor_in_play()
	await flow_unchanged()
	await save_reload()
	await slow_frames()
	await verify_needs_a_cue()
	await verify_without_brief_is_free()
	crew_watchdog()
	cost()
	_restore_save()
	print("FOX CREW PASS" if failed == 0 else "FOX CREW FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)

func _restore_save() -> void:
	if had_save:
		var f := FileAccess.open(SAVE, FileAccess.WRITE)
		f.store_string(kept_save)
		f.close()
	elif FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))

func _clear_save() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))

func new_crew() -> Node3D:
	var crew: Node3D = FoxCrew.new()
	crew.auto_drive = false
	get_root().add_child(crew)
	for i in NAMES.size():
		var n: String = NAMES[i]
		crew.set_mark(crew.home_mark(n), Vector3((i - 1.5) * 1.2, 0, 0), 0.0)
		crew.add_fox(n, load("res://cast/%s.glb" % n), load("res://cast/gait/%s.res" % n), crew.home_mark(n))
	return crew

## Runs the crew until it settles; returns seconds taken (or -1 past `limit`).
func settle(crew: Node3D, limit := 40.0, watch: Watch = null) -> float:
	var t := 0.0
	while crew.busy():
		crew.step(DT)
		t += DT
		if watch:
			watch.sample(crew.movers.values())
		if t > limit:
			return -1.0
	return t

func near(m: Node3D, at: Vector3, yaw: float) -> bool:
	return Vector2(m.position.x - at.x, m.position.z - at.z).length() <= 0.035 \
		and absf(wrapf(m.rotation.y - yaw, -PI, PI)) <= deg_to_rad(1.5)

func crew_commands() -> void:
	var crew := new_crew()
	crew.set_mark("a", Vector3(0.3, 0, 1.6), PI / 2)
	crew.set_mark("b", Vector3(-1.4, 0, 2.2), NAN)
	crew.set_mark("c", Vector3(-0.2, 0, 2.6), -PI / 2)
	var m: Node3D = crew.movers["torque"]
	var states := {}
	var emoted := [false]
	m.emote_finished.connect(func(): emoted[0] = true)
	crew.cue("torque", [["go", "a"], ["emote", "Celebrate"], ["wait", 0.5], ["path", ["b", "c"]], ["face", PI]])
	var t := 0.0
	var waited := 0.0
	while crew.busy() and t < 60.0:
		crew.step(DT)
		t += DT
		states[m.state()] = true
		if crew.waits["torque"] > 0.0:
			waited += DT
	check(not crew.busy() and emoted[0] and near(m, Vector3(-0.2, 0, 2.6), PI),
		"crew cue go/emote/wait/path/face: Torque ends on its last mark facing the given way (%.2f s, %.3f m off)" % [t, Vector2(m.position.x + 0.2, m.position.z - 2.6).length()])
	check(states.has("walk") and states.has("turn") and states.has("emote") and states.has("idle") and waited >= 0.45,
		"crew states seen: %s (waited %.2f s)" % [", ".join(states.keys()), waited])
	# stop() mid-walk: the fox stands, and a new cue picks up from where it stood.
	crew.cue("vig", [["go", "a"]])
	while crew.movers["vig"].state() != "walk" or crew.movers["vig"].position.z < 0.4:
		crew.step(DT)
	crew.movers["vig"].stop()
	settle(crew)
	var stood: Vector3 = crew.movers["vig"].position
	check(not crew.busy() and stood.z > 0.2 and stood.z < 1.5, "stop mid-walk: Vig stands where it was (z %.2f m), not on the mark" % stood.z)
	crew.home("vig")
	settle(crew)
	check(near(crew.movers["vig"], Vector3(-1.8, 0, 0), 0.0), "home after a stop: Vig back on its spot facing front")
	# hurry: a long leg runs.
	crew.set_mark("far", Vector3(-1.8, 0, 4.0), 0.0)
	var ran := false
	crew.cue("vig", [["hurry", true], ["go", "far"], ["hurry", false]])
	while crew.busy():
		crew.step(DT)
		ran = ran or crew.movers["vig"].state() == "run"
	check(ran and not crew.movers["vig"].hurry and near(crew.movers["vig"], Vector3(-1.8, 0, 4.0), 0.0),
		"hurry cue: Vig runs the 4 m leg, stops on the mark, walks again after")
	crew.free()

func crew_reservation() -> void:
	var crew := new_crew()
	crew.set_mark("spot", Vector3(0, 0, 1.4), 0.0)
	crew.send("vig", "spot")
	settle(crew)
	var w := Watch.new()
	crew.send("claude", "spot")
	var t := settle(crew, 60.0, w)
	check(t > 0.0 and crew.holder("spot") == "claude" and crew.where("vig") == crew.home_mark("vig")
		and near(crew.movers["claude"], Vector3(0, 0, 1.4), 0.0) and near(crew.movers["vig"], Vector3(-1.8, 0, 0), 0.0),
		"held mark: Claude sent to Vig's spot sends Vig home, waits, then takes it (%.1f s)" % t)
	check(w.closest >= BODY, "held mark: the two never come closer than %.2f m (centres)" % w.closest)
	crew.free()

func crew_reduced() -> void:
	var crew := new_crew()
	crew.set_mark("spot", Vector3(0, 0, 1.4), 0.0)
	crew.reduced = true
	crew.cue("blitzo", [["go", "spot"], ["emote", "Celebrate"]])
	check(not crew.busy() and near(crew.movers["blitzo"], Vector3(0, 0, 1.4), 0.0) and not crew.movers["blitzo"].emoting,
		"reduced motion: the cue lands at once, standing, no emote")
	crew.free()

func new_desk(show := true) -> Control:
	var desk: Control = load("res://desk.tscn").instantiate()
	desk.show_foxes = show
	get_root().add_child(desk)
	await process_frame
	# The test steps the floor itself with a fixed frame, so every run is the same.
	if desk.fox_floor != null:
		desk.fox_floor.manual = true
	return desk

## Plays the desk the way a player would and drives its fox floor in step with every press.
func floor_in_play() -> void:
	_clear_save()
	var desk: Control = await new_desk()
	var fl: Control = desk.fox_floor
	check(fl != null and fl.get_parent() == desk.column and desk.foxes_entered,
		"desk: the fox floor sits in the desk column and the crew entered on first look")
	var w := Watch.new()
	var entry := settle(fl.crew, 40.0, w)
	var home_ok := true
	for n in NAMES:
		home_ok = home_ok and near(fl.crew.movers[n], fl.crew.marks[fl.crew.home_mark(n)][0], 0.0)
	check(entry > 0.0 and home_ok, "walk-on: all four reach their spots facing front (%.1f s)" % entry)
	var reached := []
	var cheered := [false]
	fl.crew.movers["torque"].emote_finished.connect(func(): cheered[0] = true)
	# The shift: brief, raw sheen, verify (partial), coffee, sear marks, verify (both: the pass beat).
	for press in [0, 1, 2, 4, 3, 2]:
		desk.act(press)
		if press < 4:
			var t := 0.0
			var m: Node3D = fl.crew.movers[NAMES[press]]
			while fl.crew.busy() and t < 40.0:
				fl.crew.step(DT)
				t += DT
				w.sample(fl.crew.movers.values())
			reached.append(near(m, fl.WORK, 0.0) and fl.crew.holder("work") == NAMES[press])
		else:
			settle(fl.crew, 40.0, w)
			var all_home := true
			for n in NAMES:
				all_home = all_home and fl.crew.where(n) == fl.crew.home_mark(n)
			reached.append(all_home)
	check(not reached.has(false), "shift: each job sends its fox to the work mark, coffee sends all back (%s)" % str(reached))
	check(desk.quality() == 2 and cheered[0], "shift: Torque celebrates on the mark when both cues pass")
	# The final ticket: restore credits, clear inbox, verify & ship.
	desk.start_finale()
	settle(fl.crew, 40.0, w)
	for press in [3, 1, 2]:
		desk.act(press)
		settle(fl.crew, 40.0, w)
	check(desk.delivered and not fl.visible, "finale: shipped, and the floor steps aside for the SHIPPED report")
	check(w.closest >= BODY and w.limbs >= LIMBS,
		"no clipping: foxes' centres never closer than %.2f m, joints never closer than %.2f m" % [w.closest, w.limbs])
	var d := w.drift()
	check(w.low >= GROUND - SINK and d[0] <= DRIFT_P95 and d[1] <= DRIFT_MAX,
		"paws in play: lowest sole %+.4f m, grounded drift p95 %.3f m/s, max %.3f m/s" % [w.low - GROUND, d[0], d[1]])
	desk.free()
	_clear_save()

## The desk's state and words are the same with or without the fox floor.
func flow_unchanged() -> void:
	var logs := []
	for show in [false, true]:
		_clear_save()
		var desk: Control = await new_desk(show)
		var trace := []
		for press in [1, 0, 2, 4, 4, 3, 1, 2, 9]:   # a wasted press and a coffee too many on purpose
			if press == 9:
				desk.start_finale()
			else:
				desk.act(press)
			if desk.fox_floor:
				settle(desk.fox_floor.crew)
			trace.append([desk.turns, desk.focus, desk.brief, desk.made.duplicate(), desk.verified.duplicate(),
				desk.message, desk.report.text, desk.meter.text])
		for press in [0, 4, 3, 1, 2]:
			desk.act(press)
			trace.append([desk.turns, desk.focus, desk.requests, desk.restored, desk.delivered, desk.message,
				desk.rest.text])
		trace.append(FileAccess.get_file_as_string(SAVE))
		logs.append(trace)
		desk.free()
	check(logs[0] == logs[1], "chapter flow: %d presses give identical turns, focus, words and save with or without the fox floor" % (logs[0].size() - 1))
	_clear_save()

## Saving and loading mid-walk or after: the shift comes back, the crew stands on its spots.
func save_reload() -> void:
	_clear_save()
	var desk: Control = await new_desk()
	settle(desk.fox_floor.crew)
	desk.act(0)
	for k in 20:   # Vig is mid-stride toward the mark
		desk.fox_floor.crew.step(DT)
	var mid: bool = desk.fox_floor.crew.movers["vig"].state() in ["walk", "turn", "settle"]
	var state := [desk.turns, desk.focus, desk.brief, desk.message]
	desk.free()
	var again: Control = await new_desk()
	var crew: Node3D = again.fox_floor.crew
	var standing: bool = not crew.busy()
	for n in NAMES:
		standing = standing and near(crew.movers[n], crew.marks[crew.home_mark(n)][0], 0.0)
	check(mid and [again.turns, again.focus, again.brief, again.message] == state and standing,
		"reload mid-walk: shift restored (turn %d, brief written), crew standing on its spots" % again.turns)
	again.act(1)
	var t := settle(crew)
	check(t > 0.0 and near(crew.movers["blitzo"], again.fox_floor.WORK, 0.0),
		"after reload: the next job still walks Blitzo to the mark (%.1f s)" % t)
	again.free()
	var third: Control = await new_desk()
	check(third.turns == 2 and third.made[0] and not third.fox_floor.crew.busy(),
		"reload after a finished walk: shift at turn 2 with the sheen made, crew still")
	third.free()
	_clear_save()

## CPU cost of the crew per frame (headless: animation, IK and steering, no drawing).
## A slow phone or a software-rendered browser hands the crew big frames. Every job still ends,
## and in about the same time on screen, so the floor goes back to its cheap idle rate.
func slow_frames() -> void:
	for dt in [0.1, 0.25, 0.5, 1.0]:
		_clear_save()
		var desk: Control = await new_desk()
		var fl: Control = desk.fox_floor
		var worst := _settle_at(fl.crew, dt)
		for i in [0, 1, 3, 4, 2]:
			desk.act(i)
			var took := _settle_at(fl.crew, dt)
			worst = -1.0 if took < 0.0 or worst < 0.0 else maxf(worst, took)
		var spots_ok := true
		for n in NAMES:
			var at: Array = fl.crew.marks[fl.crew.where(n)]
			spots_ok = spots_ok and near(fl.crew.movers[n], at[0], at[1])
		check(worst >= 0.0 and worst < fl.crew.STUCK_AFTER and spots_ok and desk.quality() == 2,
			"slow frames %.2f s: every job settles (longest %.1f s on the clock) and all four stand on their spots"
			% [dt, worst])
		desk.queue_free()
		await process_frame
	_clear_save()

func _settle_at(crew: Node3D, dt: float) -> float:
	var t := 0.0
	while crew.busy():
		crew.step(dt)
		t += dt
		if t > 60.0:
			return -1.0
	return t

## Verify spends Focus and a turn, so it only takes a tap when there is a new cue to sign for.
func verify_needs_a_cue() -> void:
	_clear_save()
	var desk: Control = await new_desk()
	desk.act(0)   # the brief, nothing made yet
	var focus: int = desk.focus
	var empty_locked: bool = desk.buttons[2].disabled and "Waiting" in desk.buttons[2].text
	var fits := true   # upright, the column has 540 - 2 x 16 px; a longer label widens it off screen
	for b in desk.buttons + [desk.rest]:
		fits = fits and b.get_combined_minimum_size().x <= 508.0
	desk.act(2)
	var no_spend: bool = desk.focus == focus and desk.turns == 1
	desk.act(1)
	var open_after_cue: bool = not desk.buttons[2].disabled
	desk.act(2)
	var signed: bool = desk.quality() == 1
	var locked_again: bool = desk.buttons[2].disabled
	desk.queue_free()
	await process_frame
	_clear_save()
	var d2: Control = await new_desk()
	var teach_open: bool = not d2.buttons[2].disabled   # no brief yet: "Verified against what?"
	d2.act(2)
	var lesson_kept: bool = teach_open and "against what" in d2.message
	d2.queue_free()
	await process_frame
	_clear_save()
	check(empty_locked and fits and no_spend and open_after_cue and signed and locked_again and lesson_kept,
		"verify: locked with nothing new to sign for (no Focus spent, label fits), opens after a cue; the no-brief lesson stays")

## Verify before the brief is the lesson, not a cost (Duff, Dec 10: "Make it free"): it says
## "Verified against what?" and spends no Focus and no turn, even on the sync turn.
func verify_without_brief_is_free() -> void:
	_clear_save()
	var desk: Control = await new_desk()
	var free_label: bool = "Free" in desk.buttons[2].text and not desk.buttons[2].disabled
	desk.act(2)
	var first: bool = desk.focus == 4 and desk.turns == 0 and "against what" in desk.message
	desk.act(1)   # Blitzo: focus 3, turn 1
	desk.act(3)   # Claude: focus 2, turn 2, the sync takes 1 more
	var focus: int = desk.focus
	var turns: int = desk.turns
	desk.act(2)
	var later: bool = desk.focus == focus and desk.turns == turns and "against what" in desk.message
	desk.queue_free()
	await process_frame
	_clear_save()
	check(free_label and first and later,
		"verify without a brief: says 'Verified against what?', reads Free, spends no Focus or turn (fresh: %s, after the sync turn: %s)" % [first, later])

## A cue that never ends (a stuck walk, a lost emote) can't hold the floor busy for good.
func crew_watchdog() -> void:
	var crew: Node3D = new_crew()
	crew.set_mark("stuck", Vector3(0, 0, 1.5), 0.0)
	crew.cue("torque", [["wait", 1000.0], ["go", "stuck"]])
	var lim = crew.get("STUCK_AFTER")
	var t := settle(crew, 120.0)
	check(lim != null and t > 0.0 and t <= float(lim) + 1.0 and crew.where("torque") == "stuck"
		and near(crew.movers["torque"], crew.marks["stuck"][0], crew.marks["stuck"][1]),
		"watchdog: a cue still running after %s s lands where it ends (settled at %.1f s)" % [lim, t])
	crew.queue_free()

func cost() -> void:
	var crew := new_crew()
	var walking := 0.0
	var frames := 0
	for i in NAMES.size():   # all four walking at once, the busiest the desk ever gets
		crew.set_mark("front_" + NAMES[i], Vector3((i - 1.5) * 1.2, 0, 1.6), 0.0)
		crew.send(NAMES[i], "front_" + NAMES[i])
	var start := Time.get_ticks_usec()
	while crew.busy() and frames < 600:
		crew.step(DT)
		frames += 1
	walking = (Time.get_ticks_usec() - start) / 1000.0 / frames
	start = Time.get_ticks_usec()
	for k in 300:
		crew.step(DT)
	var standing: float = (Time.get_ticks_usec() - start) / 1000.0 / 300.0
	check(walking <= 2.0 and standing <= 2.0,
		"cost: four foxes %.3f ms a frame while moving, %.3f ms standing (desk redraws standing foxes at 15 fps)" % [walking, standing])
	crew.free()

## Collects spacing and paw numbers across many foxes and frames.
class Watch:
	var closest := 99.0
	var limbs := 99.0
	var low := 9.0
	var samples: Array[float] = []
	var prev := {}

	func sample(movers: Array) -> void:
		for a in movers.size():
			var ma: Node3D = movers[a]
			var sk: Skeleton3D = ma.skel
			for side in ["footL", "footR"]:
				var gp: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side))
				for c in [FoxGait.TOE, FoxGait.HEEL]:
					var w: Vector3 = gp * c
					low = minf(low, w.y)
					var key := "%d%s%s" % [a, side, c]
					if w.y < 0.048 + 0.002 and prev.has(key) and prev[key].y < 0.048 + 0.002:
						samples.append(Vector2(w.x - prev[key].x, w.z - prev[key].z).length() * 30.0)
					prev[key] = w
			for b in range(a + 1, movers.size()):
				var mb: Node3D = movers[b]
				var d := Vector2(ma.position.x - mb.position.x, ma.position.z - mb.position.z).length()
				closest = minf(closest, d)
				if d < 1.6:
					limbs = minf(limbs, _joints(ma.skel, mb.skel))

	func drift() -> Array:
		if samples.is_empty():
			return [0.0, 0.0]
		var s := samples.duplicate()
		s.sort()
		return [s[int(s.size() * 0.95)], s[-1]]

	static func _joints(a: Skeleton3D, b: Skeleton3D) -> float:
		var best := 99.0
		var pb := []
		for j in b.get_bone_count():
			pb.append(b.global_transform * b.get_bone_global_pose(j).origin)
		for i in a.get_bone_count():
			var p: Vector3 = a.global_transform * a.get_bone_global_pose(i).origin
			for q in pb:
				best = minf(best, p.distance_to(q))
		return best
