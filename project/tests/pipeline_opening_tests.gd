extends "res://tests/campaign_sim.gd"

const Campaign = preload("res://campaign/campaign.gd")

class Door extends Campaign:
	var choice := "check"
	var opening := {}

	func card(_title: String, _body: String, _buttons: Array, _auto_pick := "", _tone := Color.WHITE, _choice_font_size := 0) -> String:
		return choice

	func story(_steps: Array) -> void:
		pass

	func fight(foes: Array, seed: int, ambush: bool, _kind: String, teach := false, initiative := "") -> bool:
		var battle := state.new_battle(foes, seed, ambush, teach, initiative)
		var start := battle.phase
		var enemy_turns := 0
		while battle.phase == "enemy" and enemy_turns < 30:
			battle.enemy_turn()
			enemy_turns += 1
		opening = {"start": start, "phase": battle.phase, "actor": battle.cur, "enemy_turns": enemy_turns,
			"events": battle.events.duplicate(true), "units": battle.units.duplicate(true)}
		return true

func _init() -> void:
	call_deferred("_check_openings")

func _check_openings() -> void:
	for lead in D.FOXES:
		var reached := _normal_floor_two(lead)
		if reached == null:
			fails.append("%s could not reach floor two from the tutorial" % lead)
			continue
		var rooms: Array = reached.next_nodes().filter(func(id): return reached.pipeline_false_green(reached.node(id)))
		if rooms.size() != 1:
			fails.append("%s did not find the reachable false light" % lead)
			continue
		reached.move_to(rooms[0])
		var door := Door.new()
		door.add_child(door.layer)
		door.layer.add_child(door.screen)
		door.add_child(door.music)
		door.state = State.new(reached.data.duplicate(true))
		await door.resolve(door.state.here())
		var checked := door.opening
		door.choice = "enter"
		door.state = State.new(reached.data.duplicate(true))
		await door.resolve(door.state.here())
		var rushed := door.opening
		print("%s: battles=%d CHECK %s/%d/%d RUSH %s/%d/%d events_equal=%s units_equal=%s" %
			[lead, reached.data.stats.battles, checked.start, checked.enemy_turns, checked.actor, rushed.start,
				rushed.enemy_turns, rushed.actor, checked.events == rushed.events, checked.units == rushed.units])
		if checked.start != "input" or checked.enemy_turns != 0 or rushed.start != "enemy" or rushed.enemy_turns < 1 or checked.events == rushed.events:
			fails.append("%s: CHECK did not give the crew a useful opening against RUSH" % lead)
		door.free()
	for failure in fails:
		print("FAIL  ", failure)
	print("PIPELINE OPENING PASS" if fails.is_empty() else "PIPELINE OPENING FAIL")
	quit(0 if fails.is_empty() else 1)

func _normal_floor_two(lead: String) -> State:
	var state := State.new(State.fresh(lead, "normal"))
	var record := {"battles": 0, "losses": 0, "max_retries": 0}
	state.data.step = "tutorial"
	state.data.field = {"hooks": {"lint": true, "guard": true, "budget": true}}
	if not fight(state, [["tick", 1], ["flaky", 1]], 11, "smart", record, false, true):
		return null
	state.start_arc(0)
	state.data.step = "field"
	while state.data.field.floor == 0:
		var node := state.here()
		match node.kind:
			"battle", "hook":
				if not fight(state, state.node_foes(node), node.seed, "smart", record, node.kind == "battle" and node.seed % 3 == 0):
					return null
				if node.kind == "hook":
					state.restore_hook(state.hook_at_floor())
			"rest":
				state.rest()
			"cache":
				state.cache_reward(node)
			"event":
				var pairs: Array = state.data.bonds.keys()
				var pair: PackedStringArray = pairs[node.seed % pairs.size()].split("|")
				state.add_bond(pair[0], pair[1], 1)
			"stairs":
				state.next_floor()
				return state
		state.move_to(pick_next(state))
	return state
