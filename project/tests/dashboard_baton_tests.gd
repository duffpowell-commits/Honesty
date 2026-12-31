extends SceneTree

const Campaign = preload("res://campaign/campaign.gd")
const Core = preload("res://campaign/battle_core.gd")
const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const View = preload("res://campaign/battle_view.gd")
const Arena = preload("res://campaign/arena.gd")
const TEST_SAVE := "user://dashboard_baton_test.cfg"

class ArenaProbe extends Arena:
	func _ready() -> void:
		add_child(cam)
		add_child(deco)
		add_child(fx)
		set_process(false)

	func go_studio(_won := -1, _arc_color := Color(0, 0, 0, 0)) -> void:
		pass

	func add_fox(_id: String, _at: Vector3, _yaw := PI) -> Dictionary:
		return {}

	func select(_key: String, _on: bool, _color := Color.WHITE) -> void:
		pass

	func shot_turn(_key: String, _time := 0.55) -> void:
		pass

	func hem_in(_point = null, _but := "") -> void:
		pass

class ClearProbe extends Campaign:
	var seen := {}

	func _ready() -> void:
		arena = ArenaProbe.new()
		add_child(arena)
		add_child(layer)
		layer.add_child(screen)
		add_child(music)

	func _won(result: Dictionary, _from: String) -> void:
		seen = result

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + message)
	failures += int(not ok)

func _run() -> void:
	var original := State.save_path
	State.save_path = TEST_SAVE
	State.erase()
	var state := State.new(State.fresh("vig", "normal"))
	state.start_arc(2)
	state.data.step = "field"
	for id in D.FOXES:
		state.data.foxes[id].lv = 17
	for floor_index in 4:
		var early := state.new_battle([["lint", 3]], 3, false, false, "", "battle")
		check(not early.dashboard_baton, "Dashboard floor %d keeps ordinary combat rules" % (floor_index + 1))
		if floor_index < 3:
			state.next_floor()
	var fifth_link: bool = state.data.field.map.nodes.back().kind == "stairs"
	check(fifth_link and state.field_floor_count() == 5, "new Dashboard floor four leads to floor five")
	var legacy := State.new(state.snapshot())
	legacy.data.field.map.nodes.back().kind = "boss"
	legacy.move_to(legacy.data.field.map.nodes.back().id)
	legacy.save()
	legacy = State.new(State.load_run())
	var old_foes := legacy.node_foes(legacy.here())
	check(legacy.field_floor_count() == 4 and old_foes == [["metric", D.ARCS[2].boss_lv], ["maximus", D.ARCS[2].boss_lv]],
		"a cold legacy fourth-floor save retains the existing boss pair and levels")
	state.next_floor()
	check(state.next_nodes() == [1] and state.node(1).kind == "battle" and state.node(1).links == [2],
		"the added floor has one reachable ordinary room and then the existing boss")
	state.move_to(1)
	var room := state.here()
	var foes := state.node_foes(room)
	var seeded := state.new_battle(foes, room.seed + 2000, room.seed % 3 == 0, false, "", "battle")
	check(seeded.dashboard_baton and not foes.is_empty() and not seeded.alive(1).any(func(i): return seeded.units[i].boss),
		"the actual new ordinary room enables the mechanic with the existing enemy pool")
	check(not state.new_battle(foes, room.seed, false, false, "", "hook").dashboard_baton, "a non-ordinary call cannot enable the rule")
	var boss := State.new(state.snapshot())
	boss.move_to(2)
	check(boss.node_foes(boss.here()) == old_foes and not boss.new_battle(old_foes, 3, false, false, "", "boss").dashboard_baton
		and not boss.new_battle(old_foes, 3, false, false, "", "battle").dashboard_baton,
		"the existing fifth-floor boss keeps its foes, levels and combat rules")
	var archive := State.new(state.snapshot())
	archive.data.arc = 1
	check(not archive.new_battle(foes, 3, false, false, "", "battle").dashboard_baton, "another arc's fifth floor never uses the Dashboard rule")
	state.save()

	var one := _battle(state)
	_pass(one, 3)
	one.queue = [one.alive(1)[0]]
	one.act({"kind": "guard"})
	check(one.phase == "enemy" and _buffs(one).is_empty(), "an enemy acts normally after only one pass")

	var battle := _battle(state)
	var enemies := battle.alive(1)
	battle.units[enemies[0]].hp = 5000
	battle.act({"kind": "skill", "skill": "hotfix_jab", "target": enemies[0]})
	battle.act({"kind": "baton", "to": 3})
	check(battle.stats.batons == 1 and _buffs(battle).is_empty(), "one confirmed pass increments the counter without DEF Up")
	var host := Control.new()
	host.size = Vector2(844.0 * 500.0 / 390.0, 500)
	root.add_child(host)
	var view := View.new()
	view.core = battle
	view.arena = ArenaProbe.new()
	view.add_child(view.arena)
	host.add_child(view)
	view.keys = {0: "vig", 1: "claude", 2: "torque", 3: "blitzo"}
	view.arena.actors = {"blitzo": {"home": Vector3.ZERO}}
	var accepted := []
	view.chosen.connect(func(action): accepted.append(action))
	battle.extra = true
	battle.act({"kind": "baton", "to": 99})
	# Mirror the 844x390 phone's 500-unit-tall logical canvas and test both preference values.
	for larger in [false, true]:
		view.dashboard_large_text = larger
		view._pick_baton({"kind": "baton", "to": 2})
		await process_frame
		await process_frame
		var counter := _label(view.top, "COMMITS PUSHED 1/2")
		var warning := _label(view.menu, "The next enemy to act gets DEF Up for 3 of its turns.")
		var title := _label(view.menu, "SECOND PUSH COMMIT")
		var confirm := _button(view.menu, "PUSH TO " + battle.units[2].name.to_upper())
		var back := _button(view.menu, "BACK")
		var layout_ok := is_instance_valid(counter) and is_instance_valid(warning) and is_instance_valid(title) \
			and is_instance_valid(confirm) and is_instance_valid(back)
		if layout_ok:
			var warning_rect := warning.get_global_rect()
			var scale := 390.0 / 500.0
			layout_ok = view.get_global_rect().encloses(counter.get_global_rect()) \
				and counter.get_theme_font_size("font_size") == (22 if larger else 18) \
				and warning.get_theme_font_size("font_size") == (28 if larger else 23) \
				and title.get_global_rect().end.y <= warning_rect.position.y \
				and warning_rect.end.y <= confirm.global_position.y \
				and confirm.get_parent().get_global_rect().encloses(confirm.get_global_rect()) \
				and not confirm.get_global_rect().intersects(back.get_global_rect()) \
				and confirm.size.y * scale >= 48.0 and back.size.y * scale >= 48.0
		check(layout_ok, "844x390 counter, warning and tap targets fit (Larger Text %s)" % larger)
		# Whoever the rerun goes to, his whole name is on the button.
		for i in battle.units.size():
			if battle.units[i].side == 0:
				view.pending = {"kind": "baton", "to": i}
				view._show_menu("dashboard_confirm")
				var b := _button(view.menu, "PUSH TO " + battle.units[i].name.to_upper())
				var free: float = b.size.x - b.get_theme_stylebox("normal").content_margin_left - b.get_theme_stylebox("normal").content_margin_right if is_instance_valid(b) else 0.0
				check(is_instance_valid(b) and b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x <= free,
					"the button names %s, whole (Larger Text %s)" % [battle.units[i].name, larger])
		view._pick_baton({"kind": "baton", "to": 2})
		confirm = _button(view.menu, "PUSH TO " + battle.units[2].name.to_upper())
		back = _button(view.menu, "BACK")
		if is_instance_valid(back) and not larger:
			back.pressed.emit()
			check(accepted.is_empty() and battle.stats.batons == 1 and view.pending.is_empty(),
				"Back and an invalid target leave the first pass as the only confirmed pass")
		if is_instance_valid(confirm) and larger:
			confirm.pressed.emit()
	check(accepted.size() == 1, "only the warning's confirmation emits the second pass")
	if accepted.size() == 1:
		battle.act(accepted[0])
	check(battle.stats.batons == 2 and _buffs(battle).is_empty(), "second confirmed pass arms the effect without granting an action")
	host.free()

	battle.units[enemies[0]].down = true
	battle.queue = [enemies[0], 0, enemies[1]]
	battle.act({"kind": "guard"})
	check(battle.cur == 0 and battle.phase == "input" and not battle.units[enemies[0]].down and _buffs(battle).is_empty(),
		"a downed enemy gets up without consuming or receiving the boost, and the intervening fox still acts")
	_pass(battle, 1)
	battle.act({"kind": "guard"})
	var buffs := _buffs(battle)
	check(battle.stats.batons == 3 and battle.cur == enemies[1] and buffs.size() == 1 and buffs[0].dst == enemies[1] \
		and battle.units[enemies[1]].buff.get("def") == [1, 3] and not battle.units[enemies[0]].buff.has("def"),
		"third pass cannot stack or cancel the single three-turn boost for the first enemy to act")
	for i in [2, 1, 0]:
		battle.queue = [0]
		battle.units[enemies[1]].charging = ""
		# A very recent telegraph and bonus already used guarantee one completed enemy turn.
		battle.units[enemies[1]].charged_at = battle.round_no
		battle.enemy_bonus = true
		battle.enemy_turn()
		check(battle.units[enemies[1]].buff.get("def", [0, 0])[1] == i, "DEF Up expires by enemy turns (%d remaining)" % i)
		battle.queue = [enemies[1]]
		battle.act({"kind": "guard"})
	check(_buffs(battle).size() == 1, "later enemy turns never reapply the effect")

	var finished := _battle(state)
	_pass(finished, 3)
	_pass(finished, 2)
	for i in finished.alive(1):
		finished.units[i].hp = 1
		finished.units[i].down = true
	finished.extra = true
	finished.act({"kind": "all_out"})
	check(finished.stats.batons == 2 and finished.phase == "won" and _buffs(finished).is_empty(), "clearing the fight before an enemy acts discards the pending effect")
	var reopened := State.new(State.load_run())
	var retry := _battle(state)
	var cold := _battle(reopened)
	check(retry.stats.batons == 0 and cold.stats.batons == 0 and cold.dashboard_baton and not cold.dashboard_def_used \
		and reopened.won_here().is_empty(), "Retry and cold Continue at an unpaid room start at 0/2")
	var reward := state.finish_battle(finished)
	state.mark_won(reward)
	state.save()
	var clear := ClearProbe.new()
	clear.state = State.new(State.load_run())
	root.add_child(clear)
	var payout := clear.state.snapshot()
	var resumed := await clear.fight(foes, room.seed + 2000, false, "battle")
	check(resumed and clear.seen == reward and clear.state.data == payout and clear.screen.get_child_count() == 0,
		"cold paid CLEAR takes the production result path without building a fight or replaying rewards")
	clear.free()

	State.erase()
	State.save_path = original
	print("DASHBOARD BATON PASS" if failures == 0 else "DASHBOARD BATON FAIL (%d)" % failures)
	quit(int(failures > 0))

func _battle(state: State) -> Core:
	# Deterministic combat fixture: the production setup and actions, with no random turn ordering.
	var battle := state.new_battle([["lint", 3], ["lint", 3]], 3, false, false, "", "battle")
	battle.cur = 1
	battle.chain = [1]
	battle.phase = "input"
	return battle

func _pass(battle: Core, to: int) -> void:
	battle.extra = true
	battle.act({"kind": "baton", "to": to})

func _buffs(battle: Core) -> Array:
	return battle.events.filter(func(event): return event.t == "buff" and event.stat == "def")

func _label(parent: Node, words: String) -> Label:
	for node in parent.find_children("*", "Label", true, false):
		if node.text == words:
			return node
	return null

func _button(parent: Node, words: String) -> Button:
	for node in parent.find_children("*", "Button", true, false):
		if node.text == words:
			return node
	return null
