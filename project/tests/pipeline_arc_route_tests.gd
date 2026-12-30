extends "res://tests/campaign_sim.gd"

const Campaign = preload("res://campaign/campaign.gd")
const Story = preload("res://campaign/story.gd")
const TEST_SAVE := "user://pipeline_arc_route_test.cfg"

class FieldProbe extends Campaign:
	var run_fight: Callable
	var stop_at_fifth := true
	var last_story_lead := false
	var menu_count := 0
	var event_choice := "first"
	var outcomes := []

	func _dress_arc() -> void:
		pass

	func card(title: String, body: String, buttons: Array, _auto_pick := "", _tone := Color.WHITE, _choice_font_size := 0) -> String:
		outcomes.append([title, body])
		if buttons[0][0] == "first":
			return event_choice
		return buttons[0][0]

	func story(steps: Array) -> void:
		if steps == Story.PIPELINE_LEAD[state.data.lead]:
			last_story_lead = true

	func bond_scene(_a: String, _b: String, _rank: int) -> void:
		pass

	func _threat_note(_foes: Array) -> String:
		return ""

	func map_screen() -> int:
		if stop_at_fifth and state.data.field.floor == 4:
			return -1
		menu_count += 1
		return _auto_next()

	func fight(foes: Array, seed: int, ambush: bool, _kind: String, teach := false, opening := "") -> bool:
		if not state.won_here().is_empty():
			return true
		var result: Dictionary = run_fight.call(state, foes, seed, ambush, teach, opening)
		if not result.won:
			print("route stopped at floor ", state.data.field.floor + 1, " room ", state.here(), " foes ", foes)
		if result.won:
			state.mark_won(result.reward)
			state.save()
		return result.won

var record := {"battles": 0, "losses": 0, "max_retries": 0}

func _init() -> void:
	call_deferred("_route")

func verify(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _real_fight(state: State, foes: Array, seed: int, ambush: bool, teach: bool, opening: String) -> Dictionary:
	var won := fight(state, foes, seed, "smart", record, ambush, teach, opening)
	return {"won": won, "reward": record.get("last_reward", {}) if won else {}}

func _probe(run: State) -> FieldProbe:
	var probe := FieldProbe.new()
	probe.add_child(probe.layer)
	probe.layer.add_child(probe.screen)
	probe.add_child(probe.music)
	probe.state = run
	probe.run_fight = _real_fight
	return probe

func _route() -> void:
	var original := State.save_path
	State.save_path = TEST_SAVE
	State.erase()
	var run := State.new(State.fresh("vig", "normal"))
	run.data.step = "tutorial"
	run.data.field = {"hooks": {"lint": true, "guard": true, "budget": true}}
	verify(_real_fight(run, [["tick", 1], ["flaky", 1]], 11, false, true, "").won, "normal tutorial pays out")
	run.start_arc(0)
	run.data.step = "field"
	run.data.stats.play = 291.0
	var probe := _probe(run)
	var finished: bool = await probe.field()
	var loaded := State.load_run()
	print("floor reached=", loaded.get("field", {}).get("floor", -1), " battles=", run.data.stats.battles,
		" losses=", record.losses, " choices=", probe.menu_count)
	verify(not finished and loaded.get("field", {}).get("floor", -1) == 4, "normal route reaches a saved floor-five entry")
	verify(not loaded.is_empty() and loaded.stats.play == 291.0 and loaded.stats.battles > 4, "Continue retains play time and completed battles")
	probe.free()
	if not loaded.is_empty() and loaded.field.floor == 4:
		var continued := _probe(State.new(loaded))
		continued.stop_at_fifth = false
		verify(await continued.field(), "Continue reaches and beats the actual Approvers battle")
		verify(continued.last_story_lead, "the current lead's chapter plays at the last gate")
		var won := State.load_run()
		var payoff := continued.state.won_here()
		verify(payoff.get("xp", 0) > 0 and payoff.get("cash", 0) > 0, "the actual boss XP and budget survive in the saved CLEAR result")
		verify(won.field.map.nodes.back().kind == "boss" and not continued.state.won_here().is_empty(), "the boss checkpoint retains its won marker")
		verify(await continued.field(), "a won boss can continue through its aftermath")
		verify(continued.state.data.cash == won.cash and continued.state.data.foxes == won.foxes and continued.state.data.stats.battles == won.stats.battles,
			"Continue does not pay a second boss reward")
		continued.free()
	var event_state := State.new(State.fresh("draper", "normal"))
	event_state.start_arc(0)
	var seen := []
	for floor_index in 5:
		for room in event_state.data.field.map.nodes:
			var index := event_state.pipeline_event_index(room)
			if index < 0:
				continue
			seen.append(index)
			var event_probe := _probe(event_state)
			event_probe.event_choice = "second"
			event_state.move_to(room.id)
			var pair: Array = Story.PIPELINE_EVENTS[index].options[1][1]
			var key := Core.pair_key(pair[0], pair[1])
			var before: int = event_state.data.bonds[key]
			await event_probe.resolve(room)
			var saved := State.load_run()
			verify(saved.bonds[key] == before + 1 and room.id in saved.field.done, "event %d saves the chosen pair and room together" % (index + 1))
			event_probe.state = State.new(saved)
			await event_probe.resolve(room)
			verify(event_probe.state.data.bonds[key] == before + 1, "event %d cannot pay twice after Continue" % (index + 1))
			event_probe.free()
		if floor_index < 4:
			event_state.next_floor()
			event_state.data.field.done = [0]
	seen.sort()
	verify(seen == range(8), "all eight event slots are distinct and reachable")
	var first_run := State.new(State.fresh("draper", "normal"))
	first_run.start_arc(0)
	var first_room: Dictionary = first_run.data.field.map.nodes.filter(func(n): return first_run.pipeline_event_index(n) == 0)[0]
	first_run.move_to(first_room.id)
	var first := _probe(first_run)
	await first.resolve(first_room)
	verify(first_run.data.bonds["blitzo|torque"] == 1 and first_run.data.bonds["blitzo|claude"] == 0,
		"choosing the first option awards its pair instead of the second pair")
	first.free()
	event_state.data.field.floor = 3
	event_state.data.field.map = State.make_floor(0, 3)
	event_state.data.field.map.nodes.back().kind = "boss"
	verify(event_state.field_floor_count() == 4, "an already-generated fourth-floor boss stays on the legacy route")
	State.erase()
	State.save_path = original
	print("PIPELINE ROUTE PASS" if fails.is_empty() else "PIPELINE ROUTE FAIL")
	quit(0 if fails.is_empty() else 1)
