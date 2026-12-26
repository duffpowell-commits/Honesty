extends SceneTree

const State = preload("res://campaign/state.gd")
const Core = preload("res://campaign/battle_core.gd")
const D = preload("res://campaign/data.gd")
const Archive = preload("res://campaign/archive_events.gd")
const Campaign = preload("res://campaign/campaign.gd")

const PAIRS := {
	"ARCH_EVT_01": ["claude|torque", "claude|vig"],
	"ARCH_EVT_02": ["blitzo|vig", "torque|vig"],
	"ARCH_EVT_03": ["claude|draper", "blitzo|draper"],
	"ARCH_EVT_04": ["claude|torque", "blitzo|torque"],
	"ARCH_EVT_05": ["claude|torque", "claude|vig"],
	"ARCH_EVT_06": ["draper|vig", "draper|torque"],
	"ARCH_EVT_07": ["blitzo|claude", "blitzo|torque"],
	"ARCH_EVT_08": ["torque|vig", "draper|vig"],
}
const LABELS := ["first", "second"]

var failures := 0
var cases := {}
var game: Campaign

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	failures += int(not ok)

func reachable(map: Dictionary) -> Array:
	var seen := [0]
	for id in seen:
		for next in map.nodes[id].links:
			if next not in seen:
				seen.append(next)
	return seen

func measure_schedule() -> void:
	for lead in D.FOXES:
		var s := State.new(State.fresh(lead, "normal"))
		s.start_arc(1)
		s.data.step = "field"
		for floor in 5:
			var picks := 0
			for id in reachable(s.data.field.map):
				var n := s.node(id)
				var event_id := s.archive_event_id(n)
				if event_id == "":
					continue
				picks += 1
				check(n.kind == "event" and event_id in Archive.BY_FLOOR[floor], "approved floor for " + event_id)
				s.move_to(n.id)
				cases[event_id] = s.snapshot()
			check(picks == (1 if floor < 4 else 0), "%s floor %d uses only existing event rooms" % [lead, floor + 1])
			if floor < 4:
				s.next_floor()
	check(cases.size() == 8 and cases.has_all(PAIRS.keys()), "eight approved events are reachable across deterministic lead variants")
	check(Archive.BY_FLOOR[3] == ["ARCH_EVT_07", "ARCH_EVT_08"], "floor-four node keeps 07 and gains seeded alternate 08")
	if cases.has("ARCH_EVT_07") and cases.has("ARCH_EVT_08"):
		check(cases["ARCH_EVT_07"].field.map == cases["ARCH_EVT_08"].field.map
			and cases["ARCH_EVT_07"].field.at == cases["ARCH_EVT_08"].field.at,
			"07 and 08 share the exact existing floor-four node")

func check_choices() -> void:
	for id in cases:
		for index in LABELS.size():
			var s := State.new(cases[id].duplicate(true))
			var room := s.here()
			var original := s.snapshot()
			var choice: String = LABELS[index]
			var expected: String = PAIRS[id][index]
			var branch: Dictionary = Archive.EVENTS[id].options[choice]
			check(Core.pair_key(branch.pair[0], branch.pair[1]) == expected, id + " " + choice + " exact named pair")
			check(not s.keep_archive_event(room, "cancel") and s.data == original, id + " no payment on cancel")
			check(not s.keep_archive_event(s.node(0), choice) and s.data == original, id + " no payment on ineligible room")
			check(s.keep_archive_event(room, choice), id + " accepted legal branch")
			var resumed := State.new(State.load_run())
			var expected_bonds: Dictionary = original.bonds.duplicate()
			expected_bonds[expected] += 1
			check(resumed.data.bonds == expected_bonds and resumed.data.cash == original.cash
				and resumed.data.known == original.known and resumed.data.stats == original.stats,
				id + " saves exactly the selected bond with no other payout")
			check(resumed.pending_archive_event().get("choice") == choice
				and resumed.pending_archive_event().get("stage") == "reward",
				id + " restores the selected branch")
			check(not resumed.keep_archive_event(resumed.here(), choice) and resumed.data.bonds == expected_bonds,
				id + " cannot pay twice after reopening")
			resumed.archive_event_stage("reply")
			var middle := State.new(State.load_run())
			check(middle.pending_archive_event().get("stage") == "reply", id + " reload preserves the unfinished reply")
			middle.complete_archive_event()
			check(State.new(State.load_run()).pending_archive_event().is_empty(), id + " completion clears presentation")

func first_button(labels: Array, deadline: int) -> Button:
	while Time.get_ticks_msec() < deadline and is_instance_valid(game):
		for b in game.screen.find_children("*", "Button", true, false):
			if b.text in labels and b.is_visible_in_tree() and not b.is_queued_for_deletion():
				return b
		await process_frame
	return null

func tap(labels: Array) -> bool:
	var button := await first_button(labels, Time.get_ticks_msec() + 10000)
	check(button != null, "normal control visible: " + str(labels))
	if button == null:
		return false
	button.pressed.emit()
	await process_frame
	return true

func reopen() -> bool:
	var previous := current_scene
	change_scene_to_file("res://campaign/campaign.tscn")
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		if current_scene is Campaign and current_scene != previous:
			game = current_scene
			game.prefs.sound = false
			return await tap(["CONTINUE"])
		await process_frame
	check(false, "campaign opened")
	return false

func presentation(id: String, choice: String, key: String) -> void:
	if not cases.has(id):
		return
	var s := State.new(cases[id].duplicate(true))
	s.data.bonds[key] = 1
	check(s.save(), "saved a fixture immediately before the Archive event")
	var option: String = Archive.EVENTS[id].options[choice].label
	for _restart in 2:
		if not await reopen() or not await tap(["SKIP"]):
			return
		var choice_button := await first_button([option], Time.get_ticks_msec() + 10000)
		check(choice_button != null and State.load_run().bonds[key] == 1, "cold close before choice reopens without paying")
	if not await tap([option]):
		return
	var card := await first_button(["Keep going"], Time.get_ticks_msec() + 10000)
	check(card != null and State.load_run().bonds[key] == 2, "reward card is paid once")
	if card == null or not await reopen() or not await tap(["Keep going"]):
		return
	var first := await first_button(["SKIP"], Time.get_ticks_msec() + 10000)
	check(first != null and State.new(State.load_run()).pending_archive_event().get("stage") == "reply",
		"close mid-reply saves the reply phase")
	if first == null or not await reopen():
		return
	var restored := await first_button(["SKIP"], Time.get_ticks_msec() + 10000)
	check(restored != null and is_instance_valid(game.say_label)
		and game.say_label.text == Archive.EVENTS[id].options[choice].reply[0].split(": ", false, 1)[1], "the selected reply itself resumes after a cold close")
	if restored == null:
		return
	restored.pressed.emit()
	await process_frame
	var reached_map := false
	for _advance in 8:
		var control := await first_button(["SKIP", "Nice", "MENU"], Time.get_ticks_msec() + 10000)
		if control == null:
			break
		if control.text == "MENU":
			reached_map = true
			break
		control.pressed.emit()
		await process_frame
	check(reached_map and State.load_run().bonds[key] == 2, "reply, rank scene and return to map pay no second bond")
	check(State.new(State.load_run()).pending_archive_event().is_empty(), "finished presentation is cleared")
	if not await reopen():
		return
	check(await first_button(["MENU"], Time.get_ticks_msec() + 10000) != null, "another cold Continue opens the map")

func legacy_floor_four() -> void:
	if not cases.has("ARCH_EVT_08"):
		return
	# Model the pre-alternate save with an already selected 07 response on an 08 seed.
	for stage in ["reward", "reply", "bond"]:
		var s := State.new(cases["ARCH_EVT_08"].duplicate(true))
		var key := "blitzo|claude"
		var original: int = s.data.bonds[key]
		var rank := s.add_bond("blitzo", "claude", 1)
		s.mark_room_done(s.here().id)
		s.data.field.archive_event = {"room": s.here().id, "id": "ARCH_EVT_07",
			"choice": "first", "stage": stage, "rank": rank, "gained": true}
		check(s.save(), "legacy floor-four 07 fixture saved")
		var resumed := State.new(State.load_run())
		check(resumed.pending_archive_event().get("id") == "ARCH_EVT_07"
			and resumed.pending_archive_event().get("stage") == stage,
			"legacy 07 " + stage + " stays 07 on new 08 seed")
		check(not resumed.keep_archive_event(resumed.here(), "first")
			and resumed.data.bonds[key] == original + 1, "legacy paid room cannot pay again")
		resumed.complete_archive_event()
		check(State.new(State.load_run()).pending_archive_event().is_empty(), "legacy 07 completes")

func run() -> void:
	State.save_path = "user://archive_field_events_test.cfg"
	State.erase()
	Campaign.autoplay = false
	Engine.time_scale = 8.0
	measure_schedule()
	check_choices()
	if cases.has("ARCH_EVT_01"):
		var capped := State.new(cases["ARCH_EVT_01"].duplicate(true))
		capped.data.bonds["claude|torque"] = D.BOND_POINTS[-1]
		check(capped.keep_archive_event(capped.here(), "first") and not capped.pending_archive_event().get("gained", true)
			and capped.data.bonds["claude|torque"] == D.BOND_POINTS[-1], "existing bond cap is preserved")
	legacy_floor_four()
	await presentation("ARCH_EVT_01", "first", "claude|torque")
	await presentation("ARCH_EVT_08", "first", "torque|vig")
	await presentation("ARCH_EVT_08", "second", "draper|vig")
	State.erase()
	print("ARCHIVE FIELD EVENTS PASS" if failures == 0 else "ARCHIVE FIELD EVENTS FAIL")
	quit(0 if failures == 0 else 1)
