extends "res://tests/episode_fights_tests.gd"
## Normal, first dealt seed. Use the existing follow-the-tips driver to reach real pile-ons.
## Run headless with --fixed-fps 30 --script res://tests/ship_feedback.gd
const Battle = preload("res://campaign/battle_view.gd")
const Arena = preload("res://campaign/arena.gd")
const Campaign = preload("res://campaign/campaign.gd")
const Bout = preload("res://episode/bout.gd")
const TIP := "Tap SHIP IT! Everyone piles on. Anyone with HP left gets back up."
const PROMPT := "All down! SHIP IT for team damage?"

class OutageEpisode extends "res://episode/episode.gd":
	func _audio() -> void:
		add_child(music)  # no playback in this headless dialogue test

	func _begin() -> void:
		pass  # start directly at the two speaker scenes

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	OutageEpisode.save_path = "user://ship_feedback_test.cfg"
	for shape in [Vector2i(844, 390), Vector2i(390, 844)]:
		root.size = shape
		root.content_scale_size = Campaign.WIDE_BASE if shape.x > shape.y else Campaign.TALL_BASE
		await process_frame
		for enc in ["green", "drift"]:
			await _fight(enc)
		root.content_scale_size = shape
		await _speakers()
	for error in fails:
		print("FAIL ", error, " x", fails[error])
	print("SHIP FEEDBACK PASS" if fails.is_empty() else "SHIP FEEDBACK FAIL")
	quit(int(not fails.is_empty()))

func _fight(enc: String) -> void:
	told.clear()
	var st := Fights.crew(enc, "normal")
	var b := Fights.core_for(enc, 0, st, Fights.seed_for(enc, 0, 0))
	var left_on := -1
	for step in 100:
		if b.phase not in ["input", "enemy"]:
			break
		match Fights.outage_step(enc, b, left_on):
			"go":
				left_on = b.round_no
				b.leave(Fights.claude_in(b))
				continue
			"back":
				Fights.upgrade(b)
		if b.phase == "enemy":
			b.enemy_turn()
			continue
		var action := choose(enc, "tips", b)
		if action.kind == "all_out":
			await _ship(enc, b, action)
			return
		b.act(action)
	check(false, enc + ": never got to SHIP IT")

func _ship(enc: String, b, action: Dictionary) -> void:
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	arena.go_studio(0, D.ARCS[0].accent)
	var bout := Bout.new()
	root.add_child(bout.layer)
	bout.layer.add_child(bout.screen)
	bout.screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := Battle.new()
	view.core = b
	view.arena = arena
	bout.screen.add_child(view)
	view.stand()
	view._draw_top()
	view._draw_cards()
	bout.view = view
	view.coach = bout._coach.bind(enc)
	check(b.teach == (enc == "green"), "exercise both lesson paths")
	view._show_menu("main")
	await create_timer(0.65).timeout
	var panel: Panel = view.menu.get_children().filter(func(c): return c.has_meta("tip")).front()
	var tip: Label = panel.get_child(0)
	check(root.get_visible_rect().encloses(panel.get_global_rect()), "tip on screen")
	check(tip.get_theme_font_size("font_size") == (18 if view.wide() else 20), "tip type size")
	check(tip.get_minimum_size().y + tip.position.y <= panel.size.y, "tip fit")
	for button in view.menu.get_children():
		if button is Button:
			check(not panel.get_global_rect().intersects(button.get_global_rect()), "tip touches " + button.text)
	check(tip.text == TIP, enc + ": survivor tip")
	Battle.UI.clear(view.menu)
	var rerun: Dictionary = b.events.filter(func(e): return e.t == "one_more").back()
	await view._one_more(rerun)
	_band(view, PROMPT)
	var lead: int = b.cur
	var turns: int = b.stats.turns
	var events: Array = b.act(action)
	var won := enc == "green"
	check(events[0].who == lead and events[0].t == "all_out" and b.stats.turns == turns + 1, "lead and turn")
	check((b.phase == "won") == won, enc + ": actual outcome")
	var hits := events.filter(func(e): return e.t == "hit")
	check(hits.size() == (2 if won else 1) and hits.all(func(h): return h.src == lead and h.ko == won and h.dmg > 0), "KO and credit")
	if not won:
		var boss: Dictionary = b.units[hits[0].dst]
		check(boss.boss and boss.hp > 0 and not boss.down and boss.hits == 0, "surviving boss stands")
	var state := var_to_bytes([b.events, b.units, b.stats, b.rng.state, b.phase, b.queue])
	await view._all_out(events[0], events, 0)
	_band(view, "SHIPPED" if won else "STILL IN IT!")
	check(state == var_to_bytes([b.events, b.units, b.stats, b.rng.state, b.phase, b.queue]), "presentation changed combat")
	print("TRACE ", root.size, " ", enc, " ", b.phase, " ", state.hex_encode().sha256_text())
	bout.layer.queue_free()
	bout.free()
	arena.queue_free()
	await process_frame

func _band(view: Battle, expected: String) -> void:
	var labels := view.over.find_children("*", "Label", true, false)
	var label: Label = labels.back()
	print("BAND ", label.text)
	check(label.text == expected, "banner " + expected)
	check(label.get_theme_font_size("font_size") == 34, "banner type size")
	check(label.get_minimum_size().y + label.position.y <= label.get_parent().size.y, "banner fit")

func _speakers() -> void:
	var ep := OutageEpisode.new()
	root.add_child(ep)
	await process_frame
	ep.dress("drift")
	var finished := [false]
	var scenes := func():
		await ep.outage()
		await ep.fable_returns()
		finished[0] = true
	scenes.call()
	var heard := []
	for frame in 300:
		await process_frame
		if finished[0]:
			break
		if ep.hud.waiting:
			if ep.hud.words in ["Hang on. Give me three rounds.", "Right. He's back. Might've upgraded him a little."]:
				heard.append(ep.hud.speaker)
				var labels: Array = ep.hud.box.find_children("*", "Label", true, false)
				check(labels.any(func(l): return l.text == "DUFF (O.S.)" and l.visible), "offscreen speaker strip")
			ep.hud._advance()
	print("STRIP ", root.size, " ", heard)
	check(finished[0] and heard == ["Duff (O.S.)", "Duff (O.S.)"], "both Duff lines")
	ep.queue_free()
	await process_frame
