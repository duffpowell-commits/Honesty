extends SceneTree

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Story = preload("res://campaign/story.gd")

var failures := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var state := State.new(State.fresh("vig", "normal"))
	state.start_arc(0)
	var fourth: Dictionary = State.make_floor(0, 3)
	check(fourth.nodes.back().kind == "stairs", "Pipeline floor four leads to another floor")
	var fifth_is_reachable: bool = fourth.nodes.back().kind == "stairs"
	var event_count := 0
	var lights := []
	for floor_index in (5 if fifth_is_reachable else 4):
		var floor_data := State.make_floor(0, floor_index)
		state.data.field.floor = floor_index
		event_count += floor_data.nodes.filter(func(node): return node.kind == "event").size()
		lights.append(floor_data.nodes.filter(state.pipeline_false_green).size())
	check(event_count == 8, "Pipeline has eight distinct field event locations")
	check(lights == [0, 1, 1, 1, 1], "false green rooms cover the expedition after the introductory floor")
	if fifth_is_reachable:
		var fifth := State.make_floor(0, 4)
		check(fifth.nodes.back().kind == "boss", "The Approvers close Pipeline floor five")
	var archive_fourth := State.make_floor(1, 3)
	var archive_fifth_is_reachable: bool = archive_fourth.nodes.back().kind == "stairs"
	check(archive_fifth_is_reachable, "new Archive floor four leads to floor five")
	if archive_fifth_is_reachable:
		var archive_fifth := State.make_floor(1, 4)
		state.start_arc(1)
		state.data.field.floor = 4
		state.data.field.map = archive_fifth
		var narrators: Dictionary = archive_fifth.nodes.back()
		check(narrators.kind == "boss" and state.node_foes(narrators).map(func(foe): return foe[0]) == D.ARCS[1].pair,
			"the Narrators close Archive floor five")
	for arc in range(2, D.ARCS.size()):
		check(State.make_floor(arc, 3).nodes.back().kind == "boss", "later arc %d keeps its fourth-floor boss" % (arc + 1))
	var supporting := 0
	for seed in 8:
		var fight := state.new_battle([["greenlight", 8], ["rubberstamp", 8]], seed)
		var approvers := fight.alive(1)
		fight.units[approvers[0]].charging = "big_ship"
		fight.cur = approvers[1]
		fight.phase = "enemy"
		var cast := fight.enemy_turn()
		if cast.any(func(event): return event.t == "act" and event.get("skill") == "e_guard"):
			supporting += 1
	check(supporting == 8, "Rubberstamp consistently locks the branch during Greenlight's charge")
	check(Story.new().get_script().get_script_constant_map().has("PIPELINE_LEAD"), "Arc 1 has a chapter for the current lead")
	print("PIPELINE ARC ONE PASS" if failures == 0 else "PIPELINE ARC ONE FAIL")
	quit(0 if failures == 0 else 1)
