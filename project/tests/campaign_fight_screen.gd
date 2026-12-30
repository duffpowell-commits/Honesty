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
##     bars, the crew's cards, the commands and the Baton Pass count (Vig, Dec 30: gold words straight over the room
##     were faint; Codex: sideways the first fox's open card lay over them);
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

## Every wind-up any enemy has, told with the Harness and without it, on each fox's turn (sideways the one who's up has a
## wide card, and the first one's is the nearest to the warning), with the Dashboard's count under it.
## All of it again with One More in hand and every enemy down, when SHIP IT! and BATON PASS stack the commands highest.
func warnings(one_more: bool) -> void:
	var core = view.core
	var u: Dictionary = core.units[core.alive(1)[0]]
	var spare: Dictionary = core.units[core.bench]
	var was := [u.name, core.dashboard_baton, core.cur]
	var bosses := D.ENEMY.values().filter(func(e): return e.get("big", "") != "")
	ok(bosses.size() > 3, "%d enemies wind up a move" % bosses.size())
	core.dashboard_baton = true
	core.extra = one_more
	for f in core.alive(1):
		core.units[f].down = one_more
	for i in core.front:
		core.cur = i
		view._show_menu("main")
		await create_timer(1.0).timeout      # the buttons slide in
		var offered: Array = view.menu.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion()).map(func(b): return b.text)
		for want in ["SHIP IT!", "BATON PASS"]:
			ok((want in offered) == one_more, "%s with%s One More: %s" % [want, "" if one_more else "out", offered])
		if one_more:
			for l in view.menu.get_children():
				if l is Label and l.text == "ONE MORE":
					for n in view.top.get_children() + view.menu.get_children():
						if n != l and (n is Panel or n is Button) and not n.is_queued_for_deletion():
							ok(not n.get_global_rect().intersects(ink_of(l)), "ONE MORE %s runs into %s" % [ink_of(l), n.get_global_rect()])
		for told in [true, false]:
			spare.ko = not told
			ok(core.harness_live() == told, "the Harness is %s" % core.harness_live())
			for boss in bosses:
				u.name = boss.name
				u.charging = boss.big
				view._draw_top()
				await process_frame
				warned("%s's %s on %s's turn%s, Harness %s" % [boss.name, D.SKILL[boss.big].name, core.units[i].name, " with One More" if one_more else "", "on" if told else "off"], boss, told)
	spare.ko = false
	# The lists that open over the commands, at their longest.
	var items: Dictionary = core.items.duplicate(true)
	for it in D.ITEM:
		core.items[it] = 1
	for boss in bosses:
		u.name = boss.name
		u.charging = boss.big
		for mode in ["skill", "item"] + (["baton"] if one_more else []):
			for i in core.front:
				core.cur = i
				view._show_menu(mode)
				await create_timer(0.5).timeout
				warned("%s's %s over %s's %s list%s, Harness on" % [boss.name, D.SKILL[boss.big].name, core.units[i].name, mode, " with One More" if one_more else ""], boss, true)
	core.items = items
	core.extra = false
	for f in core.alive(1):
		core.units[f].down = false
	u.name = was[0]
	u.charging = ""
	core.dashboard_baton = was[1]
	core.cur = was[2]
	view._show_menu("main")
	await process_frame

## The plate a label sits on, or null.
func plate_of(l: Label) -> Panel:
	for p in view.top.get_children():
		if p is Panel and not p.is_queued_for_deletion() and p.get_global_rect().encloses(ink_of(l)):
			return p
	return null

## Where a label's letters are: the count's own box is as wide as the screen.
func ink_of(l: Label) -> Rect2:
	var r := l.get_global_rect()
	var need := l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x if l.autowrap_mode else -1.0, l.get_theme_font_size("font_size"))
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		r.position.x += (r.size.x - need.x) / 2.0
	r.size = need
	return r

func warned(which: String, boss: Dictionary, told: bool) -> void:
	var l: Label = view.intel
	if l == null:
		ok(false, "nothing says %s is coming" % which)
		return
	ok((boss.name in l.text and D.SKILL[boss.big].name in l.text) == told, "%s is told as '%s'" % [which, l.text])
	var count: Label = null
	for n in view.top.get_children():
		if n is Label and not n.is_queued_for_deletion() and n.text.begins_with("BATON PASSES"):
			count = n
	ok(count != null, "%s: no Baton Pass count" % which)
	var plates := []
	for words in [l, count]:
		var plate := plate_of(words) if words != null else null
		if plate == null:
			ok(false, "%s: '%s' has no plate" % [which, words.text if words != null else ""])
			continue
		plates.append(plate)
		var c := contrast(words.get_theme_color("font_color"), plate.get_theme_stylebox("panel").color)
		ok(c >= 4.5, "%s: '%s' is %.1f to 1 on its plate" % [which, words.text, c])
		ok(words.get_theme_font_size("font_size") >= 18, "%s is told %d px tall" % [which, words.get_theme_font_size("font_size")])
		var r := plate.get_global_rect()
		ok(root.get_visible_rect().encloses(r), "%s runs off the screen" % which)
		for other in view.cards.get_children() + view.menu.get_children() + view.top.get_children():
			if other == plate or other == words or other.is_queued_for_deletion() or not other.is_visible_in_tree() or other in [l, count]:
				continue
			var at: Rect2 = ink_of(other) if other is Label else other.get_global_rect()
			if at.has_area() and not (other is Label and other.text == ""):
				ok(not at.intersects(r), "%s: %s %s is over the plate %s" % [which, other.text if other is Label or other is Button else other.get_class(), at, r])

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
	await warnings(false)
	await warnings(true)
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
