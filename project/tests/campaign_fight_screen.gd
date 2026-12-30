extends SceneTree
## The fight screen holds what this turn needs and nothing else (Vig, Dec 22: "a crowded interface"; it had about
## 40 bits of text up at once). With the most enemies a fight has, on every fox's turn:
##   - no more than MOST words-or-numbers on the screen, commands included;
##   - whose turn it is: their name, HP and SP; everyone else a face and a health bar;
##   - every enemy's name and health; a weak spot shows once it's found, and not before;
##   - INFO holds the rest: every type against every enemy, all four roles, SP, the Harness and the hooks, and
##     what the marks mean; BACK returns to the commands;
##   - choosing who to heal shows everyone's numbers;
##   - a big move being wound up is told on a plate of its own, in letters that stand out from it, clear of the enemies'
##     bars and the Baton Pass count (Vig, Dec 30: gold words straight over the room were faint);
##   - every command stays in its own place whatever else is on offer (Vig, Dec 23: SKILL moved when SCAN came).
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 844x390 \
##       --script res://tests/campaign_fight_screen.gd
## Last line: CAMPAIGN FIGHT SCREEN PASS (<size>, <most> bits of text at most) or CAMPAIGN FIGHT SCREEN FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Campaign = preload("res://campaign/campaign.gd")
const MOST := 16
var fails := 0
var view: Control

func _initialize() -> void:
	_run.call_deferred()

## WCAG's contrast between two colours: 4.5 is its floor for reading text.
func contrast(a: Color, b: Color) -> float:
	var light := [a, b].map(func(c: Color): var l := c.srgb_to_linear(); return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b)
	return (maxf(light[0], light[1]) + 0.05) / (minf(light[0], light[1]) + 0.05)

## Every wind-up any enemy has, with and without the Harness, and with the Dashboard's count under it.
func warnings() -> void:
	var u: Dictionary = view.core.units[view.core.alive(1)[0]]
	var was := [u.name, view.core.dashboard_baton]
	var bosses := D.ENEMY.values().filter(func(e): return e.get("big", "") != "")
	ok(bosses.size() > 3 and view.core.harness_live(), "%d enemies wind up a move, and the Harness is %s" % [bosses.size(), view.core.harness_live()])
	for boss in bosses:
		for move in [boss.big]:
			u.name = boss.name
			u.charging = move
			view.core.dashboard_baton = true
			view._draw_top()
			await process_frame
			var l: Label = view.intel
			if l == null:
				ok(false, "%s winds up %s and nothing says so" % [boss.name, move])
				continue
			var plate: Panel = null
			for p in view.top.get_children():
				if p is Panel and p.get_global_rect().encloses(l.get_global_rect()):
					plate = p
			ok(plate != null, "the warning about %s's %s has no plate" % [boss.name, move])
			if plate == null:
				continue
			var r := plate.get_global_rect()
			var ink: Color = l.get_theme_color("font_color")
			var under: Color = plate.get_theme_stylebox("panel").color
			ok(contrast(ink, under) >= 4.5, "the warning's words are %.1f to 1 on their plate" % contrast(ink, under))
			ok(l.get_theme_font_size("font_size") >= 18, "%s's %s is told %d px tall" % [boss.name, move, l.get_theme_font_size("font_size")])
			ok(root.get_visible_rect().encloses(r), "the warning about %s's %s runs off the screen" % [boss.name, move])
			for n in view.top.find_children("*", "Label", true, false):
				if n != l and not n.is_queued_for_deletion() and n.text != "":
					ok(not n.get_global_rect().intersects(r), "'%s' is under the warning about %s's %s" % [n.text, boss.name, move])
	u.name = was[0]
	u.charging = ""
	view.core.dashboard_baton = was[1]
	view._draw_top()
	await process_frame

func ok(good: bool, what: String) -> void:
	if not good:
		fails += 1
		print("FAIL  ", what)

## Every word or number on the screen now.
func said() -> Array:
	var out := []
	for n in view.find_children("*", "Control", true, false):
		if (n is Label or n is Button) and n.is_visible_in_tree() and not n.is_queued_for_deletion() and n.text.strip_edges() != "":
			out.append(n.text)
	return out

func has(words: Array, part: String) -> bool:
	return words.any(func(w): return part in w)

## A finger on the glass there, and off again: whatever is on top gets it.
func tap(at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)

func press(words: String) -> void:
	for b in view.menu.get_children():
		if b is Button and b.text == words:
			tap(b.get_global_rect().get_center())
			return
	ok(false, "no %s button" % words)

## The commands on every fox's turn (only the reviewer can SCAN), with items and without: ATTACK, SKILL and the four
## under them.
func places() -> void:
	var core = view.core
	var items: Dictionary = core.items.duplicate(true)
	var at := {}
	var offered := {}
	for i in core.front:
		for with_items in [true, false]:
			core.cur = i
			core.items = items.duplicate(true) if with_items else {}
			view._show_menu("main")
			await create_timer(1.0).timeout      # the buttons slide in
			for b in view.menu.get_children():
				if b is Button and b.text in ["ATTACK", "SKILL", "DUAL", "SCAN", "ITEM", "GUARD"]:
					if not at.has(b.text):
						at[b.text] = b.position
					ok(b.position.distance_to(at[b.text]) < 0.5, "%s moved from %s to %s" % [b.text, at[b.text], b.position])
					offered[b.text + (" off" if b.disabled else " on")] = true
	ok(at.size() == 6, "the commands are %s" % str(at.keys()))
	for want in ["SCAN on", "SCAN off", "ITEM on", "ITEM off"]:
		ok(offered.has(want), "never saw %s: this tests nothing" % want)
	core.items = items
	view._show_menu("main")
	await process_frame

func _run() -> void:
	var s := root.size
	root.content_scale_size = Campaign.WIDE_BASE if s.x > s.y * 1.15 else Campaign.TALL_BASE
	var wide := s.x > s.y * 1.15
	State.save_path = "user://campaign_fight_screen.cfg"
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	arena.go_studio(0, D.ARCS[0].accent)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	view = BattleView.new()
	view.core = st.new_battle([["tick", 1], ["flaky", 1], ["lint", 1]], 5, false)
	view.arena = arena
	layer.add_child(view)
	arena.set_reduced(true)
	view.stand()
	view.core.known.clear()
	view.core.phase = "input"
	var most := 0
	for i in view.core.front:
		var u: Dictionary = view.core.units[i]
		view.core.cur = i
		view._show_menu("main")
		view._draw_top()
		await process_frame
		var w := said()
		most = maxi(most, w.size())
		if wide:
			ok(w.size() <= MOST, "%d bits of text on %s's turn: %s" % [w.size(), u.name, w])
		ok(has(w, u.name) and has(w, "HP %d" % u.hp) and has(w, "SP %d" % u.sp), "%s is up and their name, HP or SP is missing" % u.name)
		for f in view.core.alive(1):
			ok(has(w, view.core.units[f].name), "%s isn't named" % view.core.units[f].name)
		ok(not has(w, "Weak"), "a weak spot nobody has found yet is on the screen")
	await places()
	await warnings()
	# The Tick's weak spot, once it's been hit there.
	var foe: Dictionary = view.core.units[view.core.alive(1)[0]]
	var weak: String = D.TYPES.filter(func(t): return foe.aff.get(t, "") == "weak")[0]
	view.core.known[foe.id] = {weak: true}
	view._draw_top()
	await process_frame
	ok(has(said(), "Weak: " + D.TYPE_NAMES[weak]), "the weak spot doesn't show once it's found")
	for h in D.HOOKS:
		view.core.hooks[h] = true
	press("INFO")
	await process_frame
	var w := said()
	for t in D.TYPES:
		ok(has(w, D.TYPE_NAMES[t]), "INFO has no column for %s" % t)
	ok(w.count("?") == D.TYPES.size() * 3 - 1 and w.count("weak") == 1, "INFO's chart is wrong: %s" % [w])
	ok(has(w, "nobody has tried"), "INFO doesn't say what ? means")
	for i in view.core.front:
		ok(has(w, view.core.units[i].name) and has(w, D.ROLE[view.core.units[i].role].name) and has(w, "SP %d" % view.core.units[i].sp), "INFO is missing something about %s" % view.core.units[i].name)
	ok(has(w, view.core.units[view.core.bench].name + ", on the Harness"), "INFO doesn't say who is on the Harness")
	for h in D.HOOKS:
		ok(has(w, D.HOOKS[h].text), "INFO doesn't say what the %s does" % D.HOOKS[h].name)
	var back: Rect2
	for b in view.menu.get_children():
		if b is Button:
			back = b.get_global_rect()
	for l in view.menu.get_children():
		if l is Label:
			var r: Rect2 = l.get_global_rect()
			r.size.y = l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x if l.autowrap_mode else -1.0, l.get_theme_font_size("font_size")).y
			ok(not r.intersects(back), "'%s' runs under BACK" % l.text)
			ok(root.get_visible_rect().encloses(r), "'%s' runs off the screen" % l.text)
	press("BACK")
	await process_frame
	ok(has(said(), "ATTACK") and view.top.visible, "BACK doesn't bring the fight back")
	view._pick_target({"kind": "item", "item": "coffee"}, "ally")
	await process_frame
	for i in view.core.front:
		ok(has(said(), "HP %d" % view.core.units[i].hp), "choosing who to heal doesn't show %s's HP" % view.core.units[i].name)
	print("CAMPAIGN FIGHT SCREEN PASS (%dx%d, %d bits of text at most)" % [s.x, s.y, most] if fails == 0 else "CAMPAIGN FIGHT SCREEN FAIL (%d problems, %d bits of text)" % [fails, most])
	quit(0 if fails == 0 else 1)
