extends SceneTree

const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
const D = preload("res://campaign/data.gd")

class FieldProbe extends Campaign:
	var choose_check := false
	var cards: Array[String] = []
	var battle_args := []

	func card(title: String, body: String, buttons: Array, _auto_pick := "", _tone := Color.WHITE, _choice_font_size := 0) -> String:
		cards.append(title + " " + body)
		if choose_check and title == "THE SHELF REPORT":
			return "check"
		return buttons.back()[0]

	func fight(foes: Array, seed: int, ambush: bool, kind: String, _teach := false, _opening := "") -> bool:
		battle_args = [foes, seed, ambush, kind]
		return true

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1

func run() -> void:
	State.save_path = "user://archive_cross_check_test.cfg"
	State.erase()
	var run_state := State.new(State.fresh("vig", "normal"))
	run_state.start_arc(1)
	run_state.data.step = "field"
	run_state.next_floor()
	var room: Dictionary = run_state.data.field.map.nodes.filter(func(n): return n.kind == "battle" and n.row == 1)[0]
	run_state.move_to(room.id)
	var report := run_state.archive_report(room)
	if report.is_empty():
		check(false, "Archive offers a shelf report at the floor-two entrance")
		quit(1)
		return
	var affinities: Dictionary = D.ENEMY[report.id].aff
	check(affinities.get(report.disputed, "") != "weak" and affinities.get(report.weakness, "") == "weak",
		"the shelf names an actual non-weakness and the correction names an actual weakness")
	var probe := FieldProbe.new()
	probe.add_child(probe.layer)
	probe.layer.add_child(probe.screen)
	probe.add_child(probe.music)
	probe.state = run_state
	check(await probe.resolve(room), "Go in reaches the room battle")
	check(probe.cards.size() == 1 and run_state.data.known.is_empty(), "unchecked shelf report does not contaminate fight knowledge")
	var unchecked_args := probe.battle_args.duplicate(true)
	probe.cards.clear()
	probe.choose_check = true
	check(await probe.resolve(room), "Ask to check reaches the room battle")
	check(probe.cards.size() == 2 and "Torque checked a second source" in probe.cards[1], "the second fox corrects the shelf")
	check(probe.battle_args == unchecked_args, "checking preserves the same encounter, turn rules and ambush seed")
	var saved := State.new(State.load_run())
	check(saved.data.known[report.id].has_all([report.disputed, report.weakness]), "both verified facts persist")
	check(saved.archive_report(room).is_empty(), "a cold Continue does not repeat the verified report")
	check(saved.data.cash == run_state.data.cash and saved.data.stats.battles == 0, "checking pays no battle reward")
	probe.state = saved
	probe.cards.clear()
	check(await probe.resolve(room) and probe.cards.is_empty(), "Continue goes straight to the unchanged fight")
	probe.free()
	while saved.data.field.floor < 3:
		saved.next_floor()
	check(saved.data.field.map.nodes.back().kind == "stairs" and saved.field_floor_count() == 5,
		"new Archive floor four leads to a fifth floor")
	saved.data.field.map.nodes.back().kind = "boss"
	check(saved.field_floor_count() == 4, "an existing Archive boss map retains its legacy route")
	saved.data.field.map.nodes.back().kind = "stairs"
	saved.next_floor()
	var boss: Dictionary = saved.data.field.map.nodes.back()
	check(saved.field_floor_count() == 5 and boss.kind == "boss" and saved.node_foes(boss).map(func(foe): return foe[0]) == D.ARCS[1].pair,
		"floor five ends with the existing Narrators duo")
	check(State.make_floor(3, 3).nodes.back().kind == "boss" and State.make_floor(4, 3).nodes.back().kind == "boss",
		"History and Foundry keep their existing maps")
	State.erase()
	print("ARCHIVE CROSS CHECK PASS" if failures == 0 else "ARCHIVE CROSS CHECK FAIL")
	quit(0 if failures == 0 else 1)
