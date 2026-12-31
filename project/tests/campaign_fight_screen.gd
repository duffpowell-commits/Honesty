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
##     bars, the crew's cards, the commands and the longest lists, and so is the Baton Pass count (Vig, Dec 30: gold words straight over the room
##     were faint; Codex: sideways the first fox's open card lay over them);
##   - every line that flashes across the fight stays whole on its own band (Vig, Dec 30: upright, a wind-up ran past it);
##   - every command stays in its own place whatever else is on offer (Vig, Dec 23: SKILL moved when SCAN came).
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 844x390 \
##       --script res://tests/campaign_fight_screen.gd
## Last line: CAMPAIGN FIGHT SCREEN PASS (<size>, <most> bits of text at most) or CAMPAIGN FIGHT SCREEN FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const UI = preload("res://campaign/ui.gd")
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

## The Dashboard's Baton Pass count takes a warning's place: that rule is off in boss fights, and only bosses wind up.
const COUNT := {"name": "Metric", "big": ""}

## Every wind-up any enemy has, told with the Harness and without it, on each fox's turn (sideways the one who's up has a
## wide card, and the first one's is the nearest to the warning), and the Dashboard's count.
## All of it again with One More in hand and every enemy down, when SHIP IT! and BATON PASS stack the commands highest.
func warnings(one_more: bool) -> void:
	var core = view.core
	var u: Dictionary = core.units[core.alive(1)[0]]
	var spare: Dictionary = core.units[core.bench]
	var was := [u.name, core.dashboard_baton, core.cur]
	var bosses := D.ENEMY.values().filter(func(e): return e.get("big", "") != "")
	ok(bosses.size() > 3, "%d enemies wind up a move" % bosses.size())
	ok(bosses.all(func(e): return e.get("boss", false)), "something that isn't a boss winds up a move, so the count can meet a warning")
	bosses.append(COUNT)
	core.extra = one_more
	for f in core.alive(1):
		core.units[f].down = one_more
	for i in core.front:
		core.cur = i
		view._show_menu("main")
		await process_frame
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
				core.dashboard_baton = boss == COUNT
				view._draw_top()
				await process_frame
				warned("%s's %s on %s's turn%s, Harness %s" % [boss.name, D.SKILL[boss.big].name if boss.big != "" else "Baton Pass count", core.units[i].name, " with One More" if one_more else "", "on" if told else "off"], boss, told)
	spare.ko = false
	core.extra = false
	for f in core.alive(1):
		core.units[f].down = false
	u.name = was[0]
	u.charging = ""
	core.dashboard_baton = was[1]
	core.cur = was[2]
	view._show_menu("main")
	await process_frame

## The lists that open over the commands, at their longest: every item, and every skill a fox has at the end of the
## campaign, in his role, under each warning, with One More in hand and without, with the Harness and without.
func lists() -> void:
	var core = view.core
	var u: Dictionary = core.units[core.alive(1)[0]]
	var spare: Dictionary = core.units[core.bench]
	var was := [u.name, core.dashboard_baton, core.cur, core.items.duplicate(true)]
	var grown := State.new(State.fresh("vig", "normal"))
	for id in D.FOXES:
		grown.data.foxes[id].lv = 31
	var skills := {}
	for i in core.front:
		skills[i] = [core.units[i].skills, core.units[i].sp]
		core.units[i].skills = grown.kit(core.units[i].id, core.units[i].role)
		core.units[i].sp = 99
		ok(core.units[i].skills.size() >= 7, "%s has only %d skills at level 31" % [core.units[i].name, core.units[i].skills.size()])
	ok(core.front.any(func(i): return core.units[i].skills.size() == 8), "nobody has eight skills: this tests nothing")
	for it in D.ITEM:
		core.items[it] = 1
	for boss in D.ENEMY.values().filter(func(e): return e.get("big", "") != "") + [COUNT]:
		u.name = boss.name
		u.charging = boss.big
		core.dashboard_baton = boss == COUNT
		for told in [true, false]:
			spare.ko = not told
			for one_more in [false, true]:
				core.extra = one_more
				for f in core.alive(1):
					core.units[f].down = one_more
				for mode in ["skill", "item"] + (["baton"] if one_more else []):
					for i in core.front:
						core.cur = i
						view._show_menu(mode)
						await process_frame
						await process_frame
						var which := "%s's %s over %s's %s list%s, Harness %s" % [boss.name, D.SKILL[boss.big].name if boss.big != "" else "Baton Pass count", core.units[i].name, mode, " with One More" if one_more else "", "on" if told else "off"]
						warned(which, boss, told)
						var names: Array = {"skill": core.units[i].skills.map(func(s): return D.SKILL[s].name), "item": D.ITEM.values().map(func(d): return d.name), "baton": []}[mode]
						offered(which, names)
	for i in skills:
		core.units[i].skills = skills[i][0]
		core.units[i].sp = skills[i][1]
	spare.ko = false
	core.items = was[3]
	core.extra = false
	for f in core.alive(1):
		core.units[f].down = false
	u.name = was[0]
	u.charging = ""
	core.dashboard_baton = was[1]
	core.cur = was[2]
	view._show_menu("main")
	await process_frame

## Every one of `names` has a button, its words whole and big enough, and no two buttons touch.
func offered(which: String, names: Array) -> void:
	var rows: Array = view.menu.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion())
	for n in names:
		ok(rows.any(func(b): return b.text.begins_with(n)), "%s: no %s" % [which, n])
	for k in rows.size():
		var b: Button = rows[k]
		var r := b.get_global_rect()
		ok(root.get_visible_rect().encloses(r) and r.size.y >= UI.MIN_TAP - 0.5, "%s: %s is at %s" % [which, b.text, r])
		var name_w := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		ok(name_w <= r.size.x - 20.0, "%s: '%s' needs %.0f and has %.0f" % [which, b.text, name_w, r.size.x - 20.0])
		for l in b.get_children():
			if l is Label and l.text != "":
				var px: int = l.get_theme_font_size("font_size")
				var need: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				ok(need <= l.size.x and px >= 12, "%s: '%s' needs %.0f of %.0f at %d px" % [which, l.text, need, l.size.x, px])
		for other in rows.slice(k + 1):
			ok(not r.intersects(other.get_global_rect()), "%s: %s at %s and %s at %s touch" % [which, b.text, r, other.text, other.get_global_rect()])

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
	var count: Label = null
	for n in view.top.get_children():
		if n is Label and not n.is_queued_for_deletion() and n.text.begins_with("BATON PASSES"):
			count = n
	if boss == COUNT:
		ok(count != null and l == null, "%s: the count is missing, or a warning isn't" % which)
	elif l == null:
		ok(false, "nothing says %s is coming" % which)
	else:
		var sign: Array = view.top.get_children().filter(func(n): return n is Label and n.text == "!" and not n.is_queued_for_deletion())
		ok(sign.size() == 1 and plate_of(l) != null and plate_of(sign[0]) == plate_of(l) and not ink_of(sign[0]).intersects(ink_of(l)), "%s: its warning sign is missing or under its words" % which)
		ok((boss.name in l.text and D.SKILL[boss.big].name in l.text.replace("\n", " ")) == told, "%s is told as '%s'" % [which, l.text])
	var plates := []
	for l2 in view.find_children("*", "Control", true, false):
		if (l2 is Label or l2 is Button) and not l2.is_queued_for_deletion():
			for c in l2.text:
				ok(c == "\n" or l2.get_theme_font("font").has_char(c.unicode_at(0)), "%s: '%s' draws %s as an empty box in a browser" % [which, l2.text, c])
	for words in ([count] if boss == COUNT else [l]):
		if words == null:
			continue
		var plate := plate_of(words)
		if plate == null:
			ok(false, "%s: '%s' has no plate" % [which, words.text])
			continue
		plates.append(plate)
		var c := contrast(words.get_theme_color("font_color"), plate.get_theme_stylebox("panel").color)
		ok(c >= 4.5, "%s: '%s' is %.1f to 1 on its plate" % [which, words.text, c])
		ok(words.get_theme_font_size("font_size") >= 18, "%s is told %d px tall" % [which, words.get_theme_font_size("font_size")])
		var r := plate.get_global_rect()
		ok(root.get_visible_rect().encloses(r), "%s runs off the screen" % which)
		for other in view.cards.get_children() + view.menu.get_children() + view.top.get_children():
			if other == plate or other == words or (other is Label and other.text == "!") or other.is_queued_for_deletion() or not other.is_visible_in_tree() or other in [l, count]:
				continue
			var at: Rect2 = ink_of(other) if other is Label else other.get_global_rect()
			if at.has_area() and not (other is Label and other.text == ""):
				ok(not at.intersects(r), "%s: %s %s is over the plate %s" % [which, other.text if other is Label or other is Button else other.get_class(), at, r])

## Everything the fight ever flashes across the screen, for every enemy, skill and hook there is.
func banners() -> void:
	var lines := ["BOSS FIGHT", "YOU GO FIRST", "AMBUSH!", "ENCOUNTER", "CLEAR!", "THE CREW IS DOWN", "SHIPPED", "Everyone's down! SHIP IT?"]
	for e in D.ENEMY.values():
		lines.append_array(["SCAN: " + e.name, e.name + " stops holding back.", e.name + ": ONE MORE", "GUARD HOOK caught " + e.name])
		if e.get("big", "") != "":
			lines.append(e.name + " is winding up " + D.SKILL[e.big].name + "!")
	for k in D.SKILL.values():
		lines.append(k.name)
	for h in D.HOOKS.values():
		lines.append("HOOK CUT: " + h.name)
	for line in lines:
		var band: Panel = view._banner(line, UI.RED)
		await process_frame
		var words: Label = band.get_child(0)
		var r := Rect2(words.get_global_rect().position, Vector2(words.size.x, maxf(words.size.y, words.get_minimum_size().y)))
		var shown := band.get_global_rect().intersection(root.get_visible_rect())
		ok(shown.grow(0.5).encloses(r), "'%s' takes %s and its band has %s on the screen" % [line, r, shown])
		var font := words.get_theme_font("font")
		for word in line.split(" "):
			ok(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x <= words.size.x, "'%s' is wider than its band" % word)
		band.queue_free()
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
	UI.still = true             # nothing slides: what's measured is where it stays
	await warnings(false)
	await warnings(true)
	await lists()
	await banners()
	UI.still = false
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
	# Shown on the screen, not only there behind the button: blank plates lay over all four (Vig, Dec 30).
	for k in 40:
		await process_frame
	var picks: Array = view.over.get_children().filter(func(c): return c is Button and c.has_meta("label") and not c.is_queued_for_deletion())
	ok(picks.size() == 4, "%d foxes to choose from" % picks.size())
	await RenderingServer.frame_post_draw
	var with: Image = root.get_texture().get_image()
	view.over.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var bare: Image = root.get_texture().get_image()
	view.over.show()
	for b in picks:
		var r: Rect2 = (root.get_final_transform() * b.get_global_rect()).grow(-8.0)
		var off := 0.0
		var n := 0
		for x in range(int(r.position.x), int(r.end.x), 3):
			for y in range(int(r.position.y), int(r.end.y), 3):
				var p := with.get_pixel(x, y)
				var q := bare.get_pixel(x, y)
				off += (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) / 3.0
				n += 1
		print("PICK %s: %.3f" % [b.get_meta("label"), off / n])
		ok(off / n < 0.15, "the button to choose %s covers his card (%.2f)" % [b.get_meta("label"), off / n])
	print("CAMPAIGN FIGHT SCREEN PASS (%dx%d, %d bits of text at most)" % [s.x, s.y, most] if fails == 0 else "CAMPAIGN FIGHT SCREEN FAIL (%d problems, %d bits of text)" % [fails, most])
	quit(0 if fails == 0 else 1)
