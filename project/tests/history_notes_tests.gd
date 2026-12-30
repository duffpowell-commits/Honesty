extends SceneTree

const State = preload("res://campaign/state.gd")
const D = preload("res://campaign/data.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

const DashboardTests = preload("res://tests/dashboard_baton_tests.gd")

class Entrance extends DashboardTests.ClearProbe:
	var prompts := []
	var restart := true
	var more := true

	func _dress_arc() -> void:
		pass

	func map_screen() -> int:
		return -1

	func card(title: String, body: String, buttons: Array, _auto_pick := "", _tone := UI.GOLD, _choice_font_size := 0) -> String:
		prompts.append([title, body, buttons])
		if more and buttons.back()[0] == "more":
			more = false
			return "more"
		if restart and buttons[0][0] == "keep":
			restart = false
			return "reset"
		return buttons[0][0]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	State.save_path = "user://history_notes_test.cfg"
	var s := State.new(State.fresh("vig"))
	s.data.step = "field"
	s.start_arc(3)
	for i in 3:
		var ordinary := s.new_battle([["lint", 3]], 1, false, false, "", "battle")
		check(is_same(ordinary.known, s.data.known), "earlier floor uses shared knowledge")
		s.next_floor()
	check(s.data.field.map.nodes.back().kind == "stairs", "History fourth floor connects to fifth")
	var legacy := State.new(s.snapshot())
	legacy.data.field.map.nodes.back().kind = "boss"
	legacy.move_to(legacy.data.field.map.nodes.back().id)
	legacy.save()
	legacy = State.new(State.load_run())
	check(legacy.field_floor_count() == 4 and not legacy.history_room() and legacy.node_foes(legacy.here()) == [["forcepush", 26], ["squash", 26]], "legacy fourth-floor boss remains playable")
	s.next_floor()
	s.data.field.done = [0]
	var foes := s.node_foes(s.node(1))
	print("History pool draw ", foes)
	check(s.next_nodes() == [1] and s.node(1).kind == "battle" and s.node(1).links == [2] and s.node(2).kind == "boss" and foes.map(func(f): return f[0]) in D.ARCS[3].pool, "one ordinary pool fight then boss")
	var facts := s.history_facts()
	await controls(s)
	s.data.field.history_notes = ["fake", "fake", "fake"]
	check(s.history_notes().is_empty(), "invalid notebook cannot be reused")
	s.data.field.erase("history_notes")
	for count in [0, 1, 2, 3, facts.size()]:
		var game := Entrance.new()
		root.add_child(game)
		game.state = State.new(s.snapshot())
		var st := game.state
		st.data.known = {"lint": {"ship": true}}
		for key in facts.keys().slice(0, count):
			var fact: Dictionary = facts[key]
			if not st.data.known.has(fact.id):
				st.data.known[fact.id] = {}
			st.data.known[fact.id][fact.type] = true
		var permanent: Dictionary = st.data.known.duplicate(true)
		await game.field()
		var cold := State.new(State.load_run())
		var picks: Array = cold.data.field.history_notes
		var notes := cold.history_notes()
		var shown := 0
		for prompt in game.prompts:
			if prompt[0].begins_with("HISTORY") and prompt[1].begins_with("Floor hint"):
				shown += 1
		check(shown == 2 * maxi(0, 3 - count) and not game.restart and (count <= 3 or not game.more), "explicit hints only for missing notes, reset and pagination (%d learned)" % count)
		var correct := true
		for key in picks:
			var f: Dictionary = facts[key]
			correct = correct and notes[f.id][f.type] and f.label.ends_with(D.ENEMY[f.id].aff.get(f.type, "normal"))
		check(correct and picks.size() == 3 and notes.values().reduce(func(n, v): return n + v.size(), 0) == 3, "three distinct accurate facts persist")
		game.state = cold
		game.prompts.clear()
		await game.field()
		check(game.prompts.is_empty(), "cold entrance does not reprompt")
		cold.move_to(1)
		cold.save()
		var b := cold.new_battle(foes, 5, false, false, "", "battle")
		check(b.known == notes and not b.known.has("lint"), "only confirmed notebook enters battle")
		b._reveal(b.alive(1)[0])
		var retry := cold.new_battle(foes, 36, false, false, "", "battle")
		var reopened := State.new(State.load_run())
		check(b.known != notes and retry.known == notes and reopened.new_battle(foes, 5, false, false, "", "battle").known == notes and cold.data.known == permanent, "scan isolated across retry and cold load")
		for i in b.alive(1):
			b.units[i].hp = 1
			b.units[i].down = true
		b.phase = "input"
		b.cur = 0
		b.extra = true
		b.act({"kind": "all_out"})
		var reward := cold.finish_battle(b)
		check(b.phase == "won" and reward.xp == b.rewards().xp and reward.cash == b.rewards().cash and cold.data.known == permanent, "standard payout, no knowledge leak")
		cold.mark_won(reward)
		cold.save()
		game.state = State.new(State.load_run())
		var before := game.state.snapshot()
		await game.fight(foes, 5, false, "battle")
		check(game.seen == reward and game.state.data == before, "paid CLEAR resumes without a second payout")
		cold.move_to(2)
		var boss := cold.new_battle(cold.node_foes(cold.here()), 1, false, false, "", "boss")
		check(is_same(boss.known, cold.data.known) and not cold.history_room(), "boss retains shared table")
		game.free()
	State.erase()
	quit(int(failures > 0))

func controls(s: State) -> void:
	for canvas in [Vector2(540, 1169), Vector2(1082, 500)]:
		var game := DashboardTests.ClearProbe.new()
		root.add_child(game)
		game.state = State.new(s.snapshot())
		game.screen.size = canvas
		game._history_notebook()
		for step in 4:
			await create_timer(0.48).timeout
			var buttons := game.screen.find_children("*", "Button", true, false)
			var fits := not buttons.is_empty()
			for button in buttons:
				fits = fits and game.screen.get_global_rect().encloses(button.get_global_rect())
			check(fits, "notebook buttons in bounds %s step %d" % [canvas, step])
			if buttons.is_empty():
				break
			buttons[0].pressed.emit()
		check(not game.state.history_notes().is_empty(), "production card signals confirm notes")
		game.free()
