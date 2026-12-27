extends SceneTree

const State = preload("res://campaign/state.gd")
const D = preload("res://campaign/data.gd")
const Auto = preload("res://campaign/autoplayer.gd")
const Core = preload("res://campaign/battle_core.gd")
const View = preload("res://campaign/battle_view.gd")
const Dashboard = preload("res://tests/dashboard_baton_tests.gd")

class Targets extends Dashboard.ArenaProbe:
	func shot_targets(_time := 0.35) -> void:
		pass

	func chest(key: String) -> Vector3:
		return Vector3(float(key), 0, 0)

	func on_screen(at: Vector3) -> Vector2:
		return Vector2(0.4 + (at.x - 5) * 0.2, 0.4)

class Notice extends Dashboard.ClearProbe:
	func sfx(_n: String, _pitch := 1.0) -> void:
		pass

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	failures += int(not ok)

func _initialize() -> void:
	run.call_deferred()

func battle(s: State, retry := 0) -> Core:
	var n := s.here()
	return s.new_battle(s.node_foes(n), n.seed + 4000 + retry * 31, n.seed % 3 == 0, false, "", "battle")

func play(b: Core, lose := false) -> void:
	for step in 2000:
		if b.phase == "enemy":
			b.enemy_turn()
		elif b.phase == "input":
			var a := Auto.choose(b)
			if lose:
				a = {"kind": "guard"}
			elif a.kind == "scan":
				a = Auto.choose(b, "mash")
			b.act(a)
		else:
			break

func reviewer(b: Core) -> bool:
	for step in 40:
		if b.phase == "enemy":
			b.enemy_turn()
		elif b.phase == "input":
			if b.units[b.cur].role == "reviewer":
				return true
			b.act({"kind": "guard"})
		else:
			break
	return false

func button(parent: Node, words: String) -> Button:
	for btn in parent.find_children("*", "Button", true, false):
		if btn.text == words:
			return btn
	return null

func scan_input(b: Core, use_scan: bool) -> void:
	var host := Control.new()
	host.size = Vector2(1082, 500)
	root.add_child(host)
	var view := View.new()
	view.core = b
	view.arena = Targets.new()
	view.add_child(view.arena)
	host.add_child(view)
	for i in b.units.size():
		view.keys[i] = str(i)
		view.arena.actors[str(i)] = {"home": Vector3.ZERO}
	var sent := []
	view.chosen.connect(func(a): sent.append(a))
	view._show_menu("main")
	button(view.menu, "SCAN").pressed.emit()
	button(view.over, "BACK").pressed.emit()
	await process_frame
	check(sent.is_empty() and b.stats.scans == 0 and view.picking.is_empty(), "Scan then Back cancels without recording")
	if use_scan:
		button(view.menu, "SCAN").pressed.emit()
		await process_frame
		await process_frame
		for btn in view.over.find_children("*", "Button", true, false):
			if btn.has_meta("label"):
				btn.pressed.emit()
				break
		check(sent.size() == 1 and sent[0].kind == "scan", "select enemy through Scan target control")
		if not sent.is_empty():
			b.act(sent[0])
			b.act(sent[0])
		check(b.stats.scans == 1, "one accepted Scan despite duplicate input")
	host.free()

func notice(s: State, expected: String) -> void:
	var g := Notice.new()
	root.add_child(g)
	g.state = s
	g.set_process(false)
	g.screen.size = Vector2(844.0 * 500 / 390, 500)
	g._foundry_notice()
	await create_timer(0.5).timeout
	var btn := button(g.screen, "Fight")
	var labels := g.screen.find_children("*", "Label", true, false)
	var fits := btn != null and labels.size() >= 2
	var words := ""
	var rects := []
	for l in labels:
		words += l.text
		var r: Rect2 = l.get_global_rect()
		r.size.y = maxf(r.size.y, l.get_combined_minimum_size().y)
		fits = fits and g.screen.get_global_rect().encloses(r) and not r.intersects(btn.get_global_rect())
		for other in rects:
			fits = fits and not r.intersects(other)
		rects.append(r)
	if btn:
		fits = fits and g.screen.get_global_rect().encloses(btn.get_global_rect()) and btn.size.y * 390 / 500 >= 48
		btn.pressed.emit()
	check(fits and expected in words, "844x390 notice and Fight target fit: " + words)
	g.free()

func settle(s: State, b: Core) -> State:
	var old_cash: int = s.data.cash
	var result := s.finish_battle(b)
	s.mark_won(result)
	check(s.save() and result.xp == b.rewards().xp and result.cash == b.rewards().cash and s.data.cash == old_cash + result.cash, "one standard payout %d XP / %d budget" % [result.xp, result.cash])
	var g := Notice.new()
	g.state = State.new(State.load_run())
	root.add_child(g)
	g.set_process(false)
	var paid := g.state.snapshot()
	var resume := await g.fight(s.node_foes(s.here()), 0, false, "battle")
	check(resume and g.seen == result and paid == g.state.data and g.screen.get_child_count() == 0, "cold paid CLEAR skips warning, combat and payout")
	var cold := g.state
	g.free()
	return cold

func order(b: Core) -> Array:
	return [b.cur] + b.queue

func initiative(s: State, scanned: bool, retry: int) -> void:
	var n := s.here()
	var plain := s.new_battle(s.node_foes(n), n.seed + 4000 + retry * 31)
	var expected := order(plain)
	if scanned:
		for i in expected.size():
			if plain.units[expected[i]].side == 0:
				expected.push_front(expected.pop_at(i))
				break
	else:
		expected = expected.filter(func(i): return plain.units[i].side == 1) + expected.filter(func(i): return plain.units[i].side == 0)
	var b := battle(s, retry)
	check(order(b) == expected and expected.size() == b.front.size() + b.alive(1).size(), "opening order and turn count, scanned=%s retry=%d" % [scanned, retry])

func route(start: State, room: int, scanned: bool) -> void:
	var s := State.new(start.snapshot())
	for id in [1, 4, room]:
		check(id in s.next_nodes(), "reachable node %d" % id)
		s.move_to(id)
		if id != room:
			check(not s.foundry_scan_room(), "earlier room excluded")
	check(s.foundry_scan_room() and s.next_nodes() == [8], "mandatory battle %d leads to rest" % room)
	if room == 6 and scanned:
		await notice(s, "Reviewer")
	s.save()
	var failed := battle(s)
	if reviewer(failed) and not scanned:
		failed.act({"kind": "scan", "target": failed.alive(1)[0]})
	play(failed, true)
	check(failed.phase == "lost" and failed.stats.scans == int(not scanned) and not s.data.field.has("foundry_scanned"), "defeat with opposite Scan choice cannot record a win")
	s = State.new(State.load_run())
	check(not s.data.field.has("foundry_scanned"), "unpaid cold save has no result")
	var b := battle(s, 1)
	check(reviewer(b), "Reviewer receives input")
	await scan_input(b, scanned)
	play(b)
	check(b.phase == "won" and b.stats.scans == int(scanned), "victory with selected Scan behavior")
	s = await settle(s, b)
	check(s.data.field.get("foundry_scanned") == scanned, "winning attempt saved with CLEAR")
	s.move_to(8)
	s.rest()
	s.move_to(9)
	s.next_floor()
	s.data.field.done = [0]
	check(s.next_nodes() == [1] and s.node(1).kind == "battle" and s.node(1).links == [2] and s.node(2).kind == "boss", "one ordinary room then boss")
	s.move_to(1)
	check(s.node_foes(s.here()).map(func(f): return f[0]) in D.ARCS[4].pool, "existing Foundry enemy pool")
	s.save()
	s = State.new(State.load_run())
	check(s.foundry_opening() == ("crew_first" if scanned else "enemies_first"), "rest, stairs and cold entry preserve result")
	if room == 6:
		await notice(s, "One fox" if scanned else "without Scan")
	initiative(s, scanned, 0)
	var loss := battle(s)
	play(loss, true)
	check(loss.phase == "lost" and s.data.field.foundry_scanned == scanned, "floor five defeat leaves marker intact")
	s = State.new(State.load_run())
	s.bench("claude")
	s.data.difficulty = "safe"
	initiative(s, scanned, 1)
	var win := battle(s, 1)
	if not scanned and reviewer(win):
		win.act({"kind": "scan", "target": win.alive(1)[0]})
	play(win)
	check(win.phase == "won" and win.stats.scans == int(not scanned), "opposite Scan behavior wins after lineup and Safe Mode change")
	s = await settle(s, win)
	check(s.data.field.foundry_scanned == scanned, "paid floor five cannot replace marker")
	s.move_to(2)
	check(s.foundry_opening().is_empty() and s.node_foes(s.here()) == [["autopilot", 32], ["loop", 32]], "unchanged Closers boss")
	s.start_arc(0)
	check(not s.data.field.has("foundry_scanned"), "fresh arc drops marker")

func run() -> void:
	State.save_path = "user://foundry_scan_tests.cfg"
	var s := State.new(State.fresh("vig"))
	s.start_arc(4)
	s.data.step = "field"
	for id in D.FOXES:
		s.data.foxes[id].lv = 30
	for i in 3:
		s.next_floor()
	check(s.field_floor_count() == 5 and s.data.field.map.nodes.back().kind == "stairs", "new fourth floor connects to fifth")
	var legacy := State.new(s.snapshot())
	legacy.data.field.map.nodes.back().kind = "boss"
	legacy.move_to(6)
	legacy.save()
	legacy = State.new(State.load_run())
	check(not legacy.foundry_scan_room() and legacy.field_floor_count() == 4, "cold legacy save skips rule")
	legacy.move_to(9)
	check(legacy.node_foes(legacy.here()) == [["autopilot", 32], ["loop", 32]], "legacy boss intact")
	for room in [6, 7]:
		for scanned in [true, false]:
			await route(s, room, scanned)
	s.next_floor()
	s.move_to(1)
	for bad in [null, 0, 1, "true", [], {}]:
		if bad != null:
			s.data.field.foundry_scanned = bad
		s.save()
		var cold := State.new(State.load_run())
		var n := cold.here()
		var normal := cold.new_battle(cold.node_foes(n), n.seed + 4000, n.seed % 3 == 0)
		check(cold.foundry_opening().is_empty() and order(battle(cold)) == order(normal), "missing or malformed marker defaults to ordinary opening: " + str(bad))
	State.erase()
	print("FOUNDRY PASS" if not failures else "FOUNDRY FAIL")
	quit(int(failures > 0))
