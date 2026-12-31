extends SceneTree
## The crew boxes the enemies in (Duff, Dec 21: "open up the combat arena and place the foxes surrounding
## the enemies and boxing them in"). On every line-up in the game, at the real screen size:
##   - the four stand on four sides of the enemies, facing in; no two enemies or foxes stand in each other;
##   - on each fox's turn and while picking a target, no fox stands in front of an enemy, and the fox whose
##     turn it is can be seen, clear of the commands, under its arrow;
##   - every attack starts at its own spot, lands beside its target on the attacker's side, and goes home;
##     a hit pushes its target away from whoever landed it;
##   - the crew's cards hold their own words, and the gold scrollwork sits on no word and no button;
##   - a swap goes round the outside, through neither the enemies nor another fox, at every corner, both ways.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 390x844 \
##       --script res://tests/campaign_ring.gd
## Two halves, because the first needs a real window and the second needs even frames:
##   godot --headless --fixed-fps 60 --path project --script res://tests/campaign_ring.gd      (the attacks and the swap)
## Last line: CAMPAIGN RING PASS (<size>, <n> checks) or CAMPAIGN RING FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Campaign = preload("res://campaign/campaign.gd")
const SHOULDERS := 0.75        # metres between two foxes for them not to touch
const MAX_HIDDEN := 0.12       # of an enemy's box on the screen that the boxes of nearer foxes may cover
var checks := 0
var fails := 0
var arena: Arena
var view: BattleView
var name := ""
var worst := 0.0
var moves := false
var nearest := {}

func _initialize() -> void:
	_run.call_deferred()

func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL  %s: %s" % [name, what])

func _run() -> void:
	State.save_path = "user://campaign_ring.cfg"
	var s := root.size
	moves = DisplayServer.get_name() == "headless"
	root.content_scale_size = Campaign.WIDE_BASE if s.x > s.y * 1.15 else Campaign.TALL_BASE
	arena = Arena.new()
	root.add_child(arena)
	await process_frame
	var done := []
	for arc in D.ARCS.size():
		for foes in D.ARCS[arc].pool + [D.ARCS[arc].mid, D.ARCS[arc].pair] + ([["shadow_fable"]] if arc == 4 else []) + ([D.DASHBOARD_LINK.foes] if arc == 2 else []):
			if not foes in done:
				done.append(foes)
				await _line_up(arc, foes)
	if not moves:
		await _lists()
	if moves:
		print("closest in a swap: ", nearest)
	else:
		print("most of an enemy hidden behind a fox: %d%%" % roundi(worst * 100))
	var half := "moves" if moves else "%dx%d" % [s.x, s.y]
	print("CAMPAIGN RING PASS (%s, %d checks)" % [half, checks] if fails == 0 else "CAMPAIGN RING FAIL (%s, %d of %d)" % [half, fails, checks])
	quit(0 if fails == 0 else 1)

func flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

## An actor's box on the screen, 0 to 1 both ways.
func box(key: String) -> Rect2:
	var a: Dictionary = arena.actors[key]
	var r := Rect2()
	var half: float = a.girth if a.kind == "enemy" else 0.4
	for k in 8:
		var p: Vector3 = a.home + Vector3(half if k & 1 else -half, a.height if k & 2 else 0.0, half if k & 4 else -half)
		var q := arena.on_screen(p)
		r = Rect2(q, Vector2.ZERO) if k == 0 else r.expand(q)
	return r

func _line_up(arc: int, foes: Array) -> void:
	name = "%s %s" % [D.ARCS[arc].id, "+".join(foes)]
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(arc)
	var team := []
	for id in foes:
		team.append([id, 1])
	var layer := CanvasLayer.new()
	root.add_child(layer)
	view = BattleView.new()
	view.core = st.new_battle(team, 5, false)
	view.arena = arena
	layer.add_child(view)
	arena.set_reduced(true)        # the shots cut, so each one can be read at once
	view.stand()
	var crew: Array = view.core.front.map(func(i): return view.keys[i])
	var them: Array = view.core.alive(1).map(func(i): return view.keys[i])
	_stood(crew, them)
	if moves:
		await _moves(crew, them)
	else:
		_turns(crew, them)
	layer.queue_free()
	arena.clear_enemies()
	await process_frame

func _turns(crew: Array, them: Array) -> void:
	for k in 4:
		view.core.phase = "input"
		view.core.cur = view.core.front[k]
		view._show_menu("main")
		_seen(crew, them, "on %s's turn" % crew[k])
		var me := box(crew[k])
		ok(Rect2(0, 0, 1, 1).grow(0.02).encloses(me), "%s can't be seen whole on their own turn (%s)" % [crew[k], me])
		ok(arena.marked == crew[k], "the arrow isn't over %s on their turn" % crew[k])
		for b in view.menu.get_children():
			if b is Button:
				var r := Rect2(b.position / view.size, b.size / view.size)
				ok(not r.intersects(me.grow(-0.005)), "%s covers %s on their own turn" % [b.text, crew[k]])
		for e in them:
			var look := Vector2(sin(arena.actors[e].yaw), cos(arena.actors[e].yaw))
			ok(look.dot((flat(arena.actors[crew[k]].home) - flat(arena.actors[e].home)).normalized()) > 0.99, "%s doesn't turn to %s" % [e, crew[k]])
		_words_fit()
	arena.shot_targets(0.0)
	_seen(crew, them, "while picking a target")
	# The close-up of a hit, whoever lands it: the fox landing it stands beside its target by then.
	for e in them:
		for f in crew:
			arena.shot_foe(e, 0.0, f)
			_seen(crew.filter(func(k): return k != f), [e], "when %s hits it" % f)

func _moves(crew: Array, them: Array) -> void:
	arena.set_reduced(false)
	# Every fox at the first and last enemy, then each enemy back at the fox across from it.
	for k in 4:
		await _strike(crew[k], them[0 if k % 2 else -1])
	for k in them.size():
		await _strike(them[k], crew[(k + 1) % 4])
	for f in crew:
		await _swap(f, view.keys[view.core.bench], crew, them)

## The crew's cards hold their own words, and the gold scrollwork is on no word and no button.
func _words_fit() -> void:
	var said := []
	for layer in [view.top, view.cards, view.menu]:
		for n in layer.find_children("*", "Label", true, false) + layer.find_children("*", "Button", true, false):
			var r: Rect2 = n.get_global_rect()
			if n is Label:
				if n.text == "":
					continue
				r.size = n.get_theme_font("font").get_multiline_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, n.size.x if n.autowrap_mode else -1.0, n.get_theme_font_size("font_size"))
			said.append([n.text, r])
			if layer == view.cards and n is Label:
				var inside := false
				for k in 4:
					inside = inside or view.card_rect(k).grow(0.5).encloses(Rect2(r.position + Vector2(0, 4), Vector2(r.size.x, 1)))
				ok(inside, "'%s' runs out of its card (%s)" % [n.text, r])
	for g in view.trim.rects():
		for w in said:
			ok(not g.grow(-1.0).intersects(w[1].grow(-1.0)), "gold scrollwork at %s is on '%s' at %s" % [g, w[0], w[1]])

## Every list of choices at its longest, all the skills, items and dual techs a fox can have: each choice says
## its name and what it does, whole, on its own button, one above the other.
func _lists() -> void:
	name = "lists"
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	for id in D.FOXES:
		st.data.foxes[id].lv = 30
	var layer := CanvasLayer.new()
	root.add_child(layer)
	view = BattleView.new()
	view.core = st.new_battle([["tick", 1], ["flaky", 1]], 5, false)
	view.arena = arena
	layer.add_child(view)
	view.stand()
	for key in D.DUAL:
		view.core.bonds[key] = 99
	for it in D.ITEM:
		view.core.items[it] = 9
	for i in view.core.front:
		view.core.phase = "input"
		view.core.cur = i
		view.core.extra = true
		view.core.chain = [i]
		for mode in ["skill", "item", "dual", "baton"]:
			view._show_menu(mode)
			var rows := 0
			for b in view.menu.get_children():
				if not b is Button or b.text == "BACK":
					continue
				rows += 1
				var box: StyleBox = b.get_theme_stylebox("normal")
				var title: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
				ok(title <= b.size.x - box.content_margin_left - box.content_margin_right + 1.0, "'%s' is cut off" % b.text)
				var says: Array = b.get_children().filter(func(c): return c is Label)
				ok(says.size() == 1, "'%s' doesn't say what it does" % b.text)
				if says.size() == 1:
					var l: Label = says[0]
					var px := l.get_theme_font_size("font_size")
					var words: Vector2 = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
					ok(words.x <= l.size.x + 1.0, "'%s' is cut off at %d px" % [l.text, px])
					ok(l.position.y + words.y <= b.size.y and l.position.y >= box.content_margin_top + b.get_theme_font("font").get_height(b.get_theme_font_size("font_size")) - 4.0, "'%s' runs into its name or out of its button" % l.text)
					ok(b.position.y + b.size.y <= view.size.y, "'%s' is off the bottom" % b.text)
			ok(rows > 0 or mode == "dual", "no %s list" % mode)
	layer.queue_free()
	arena.clear_enemies()

## Four sides, facing in, nobody inside anybody.
func _stood(crew: Array, them: Array) -> void:
	var mid := Vector2.ZERO
	for e in them:
		mid += flat(arena.actors[e].home) / them.size()
	var angles := []
	for f in crew:
		var at := flat(arena.actors[f].home) - mid
		angles.append(fposmod(at.angle(), TAU))
		ok(Vector2(sin(arena.actors[f].yaw), cos(arena.actors[f].yaw)).dot(-at.normalized()) > 0.9, "%s doesn't face the enemies" % f)
	angles.sort()
	var widest := 0.0
	for k in 4:
		widest = maxf(widest, fposmod(angles[(k + 1) % 4] - angles[k], TAU))
	ok(widest < deg_to_rad(125), "there is a %d degree way out of the ring" % rad_to_deg(widest))
	var all := crew + them
	for i in all.size():
		for j in range(i + 1, all.size()):
			var a: Dictionary = arena.actors[all[i]]
			var b: Dictionary = arena.actors[all[j]]
			var gap: float = a.home.distance_to(b.home) - a.girth - b.girth
			ok(gap > (0.0 if a.kind == b.kind else 0.6), "%s and %s are %.2f m apart" % [all[i], all[j], gap])

func _seen(crew: Array, them: Array, when: String) -> void:
	for e in them:
		var r := box(e)
		ok(Rect2(0, 0, 1, 1).encloses(r), "%s runs off the screen %s (%s)" % [e, when, r])
		var hidden := 0.0
		for f in crew:
			if arena.actors[f].home.distance_to(arena.cam_pos) < arena.actors[e].home.distance_to(arena.cam_pos):
				hidden += r.intersection(box(f)).get_area() / r.get_area()
		worst = maxf(worst, hidden)
		ok(hidden <= MAX_HIDDEN, "%d%% of %s is behind a fox %s" % [roundi(hidden * 100), e, when])

func _strike(who: String, whom: String) -> void:
	var a: Dictionary = arena.actors[who]
	var b: Dictionary = arena.actors[whom]
	var home := flat(a.home)
	var to := flat(b.home)
	var what := "%s at %s" % [who, whom]
	arena.lunge(who, whom)
	# Where it stops: the frame it is nearest its target.
	var at := home
	var turned := 0.0
	var t := 0.0
	while t < 0.5:
		await process_frame
		t += root.get_process_delta_time()
		if flat(a.root.position).distance_to(to) < at.distance_to(to):
			at = flat(a.root.position)
			turned = a.root.rotation.y
	var arm: float = a.girth + 0.6 if a.rig == null else maxf(a.girth + 0.6, a.rig.reach("attack") + 0.25)      # a long one needn't come as close
	ok((at - to).length() < arm + b.girth and (at - to).length() > b.girth, "%s stops %.2f m off, theirs is %.2f" % [what, (at - to).length(), b.girth])
	ok((at - to).normalized().dot((home - to).normalized()) > 0.95, "%s lands on the wrong side" % what)
	ok(Vector2(sin(turned), cos(turned)).dot((to - home).normalized()) > 0.95, "%s isn't facing them" % what)
	arena.flinch(whom, Color.WHITE, true, who)
	var pushed := 0.0
	t = 0.0
	while t < 0.2:
		await process_frame
		t += root.get_process_delta_time()
		pushed = maxf(pushed, (flat(b.root.position) - to).dot((to - home).normalized()))
	ok(pushed > 0.1, "%s doesn't push them away (%.2f)" % [what, pushed])
	await create_timer(1.0).timeout
	ok(flat(a.root.position).distance_to(home) < 0.05 and flat(b.root.position).distance_to(to) < 0.08, "%s: someone isn't back on their spot" % what)
	ok(absf(angle_difference(a.root.rotation.y, a.rest)) < 0.1, "%s doesn't turn back" % what)

## The Harness in for a fox and back out again: they never touch each other, the other three or an enemy.
func _swap(out: String, bench: String, crew: Array, them: Array) -> void:
	for pair in [[out, bench], [bench, out]]:
		var a := flat(arena.actors[pair[0]].home)
		var b := flat(arena.actors[pair[1]].home)
		arena.swap_places(pair[0], pair[1])
		var apart := {"each other": 99.0, "the others": 99.0, "an enemy": 99.0}
		var t := 0.0
		while t < 0.8:
			await process_frame
			t += root.get_process_delta_time()
			var at := [flat(arena.actors[pair[0]].root.position), flat(arena.actors[pair[1]].root.position)]
			apart["each other"] = minf(apart["each other"], at[0].distance_to(at[1]))
			for k in 2:
				for f in crew:
					if f != out:
						apart["the others"] = minf(apart["the others"], at[k].distance_to(flat(arena.actors[f].root.position)))
				for e in them:
					apart["an enemy"] = minf(apart["an enemy"], at[k].distance_to(flat(arena.actors[e].home)) - arena.actors[e].girth + SHOULDERS / 2.0)
		for who in apart:
			nearest[who] = minf(nearest.get(who, 99.0), apart[who])
			ok(apart[who] > SHOULDERS, "swapping %s for %s passes %.2f m from %s" % [pair[0], pair[1], apart[who], who])
		ok(flat(arena.actors[pair[0]].root.position).distance_to(b) < 0.05 and flat(arena.actors[pair[1]].root.position).distance_to(a) < 0.05, "%s and %s didn't trade places" % pair)
