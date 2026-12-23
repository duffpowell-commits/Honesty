extends SceneTree
## The first fight of a run teaches its one lesson (Duff, Dec 21): hit a weakness, the enemy goes down, you
## get One More. Two halves:
##   godot --headless --path project --script res://tests/campaign_first_fight.gd
##     every lead and difficulty, and each fox in turn on the Harness: the crew acts before the enemies, whoever is up first can
##     knock an enemy down, that never finishes it off, even after a plain ATTACK, and SHIP IT can follow.
##     And no other fight changes.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 390x844 \
##       --script res://tests/campaign_first_fight.gd -- [folder for pictures]
##     the real screens: the tip is on the first turn, on the screen, clear of the commands and of the fox
##     whose turn it is; doing only what it says, with real taps, gets One More; then it is gone.
## Last line: CAMPAIGN FIRST FIGHT PASS (<half>, <n> checks) or CAMPAIGN FIRST FIGHT FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Campaign = preload("res://campaign/campaign.gd")
const FOES := [["tick", 1], ["flaky", 1]]
var checks := 0
var fails := {}
var game: Node
var shots := ""
var started := Time.get_ticks_msec()

func _initialize() -> void:
	_run.call_deferred()

func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails[what] = fails.get(what, 0) + 1

func _run() -> void:
	var half := "rules"
	if DisplayServer.get_name() == "headless":
		_rules()
	else:
		half = "%dx%d" % [root.size.x, root.size.y]
		await _screens()
	for f in fails:
		print("FAIL  %s (%d times)" % [f, fails[f]])
	print("CAMPAIGN FIRST FIGHT PASS (%s, %d checks)" % [half, checks] if fails.is_empty() else "CAMPAIGN FIRST FIGHT FAIL (%s, %d kinds, %d checks)" % [half, fails.size(), checks])
	quit(0 if fails.is_empty() else 1)

func _begin(diff: String, lead: String, off: String, seed: int, teach := true):
	var st := State.new(State.fresh(lead, diff))
	st.data.field = {"hooks": {"lint": true, "guard": true, "budget": true}}
	if off != "" and st.data.roles["harness"] != off and not st.assign("harness", off):
		return null
	return st.new_battle(FOES, seed, false, teach)

func _rules() -> void:
	for diff in D.DIFFICULTY:
		for lead in D.FOXES:
			for off in D.FOXES:
				for seed in 24:
					for poke_first in [false, true]:
						var b = _begin(diff, lead, off, seed)
						if b == null:
							continue
						_lesson(b, poke_first)
						if not poke_first and off != lead:
							_followed(_begin(diff, lead, off, seed), "%s leading, %s on the Harness" % [lead, off])
	# Any other fight: enemies in their turn order, and a weakness hit can still finish one off.
	var first := 0
	var gone := 0
	for seed in 24:
		var b = _begin("normal", "blitzo", "", seed, false)
		first += int(b.phase == "enemy")
		for w in 20:
			if b.phase != "enemy":
				break
			b.enemy_turn()
		for i in b.front:
			var m: Dictionary = b.teach_move(i)
			if not m.is_empty() and b.units[m.target].id == "tick" and not b.units[i].ko:
				b.phase = "input"
				b.cur = i
				b.act({"kind": "skill", "skill": m.skill, "target": m.target})
				gone += int(b.units[m.target].ko)
				break
	ok(first == 24 and gone > 12, "a fight that isn't the first one has changed (%d enemy starts, %d finished off)" % [first, gone])

## Doing only what the tips say, and guarding when there is none, knocks both enemies over and gets to SHIP IT.
func _followed(b, who: String) -> void:
	var downs := 0
	var quiet := 0
	for turn in 14:
		if b.phase != "input":
			break
		var a: Dictionary = b.teach_step()
		quiet += int(a.is_empty())
		var legal: bool = a.is_empty() or b.legal().any(func(l): return l.kind == a.kind and l.get("skill", "") == a.get("skill", "") \
			and l.get("to", -1) == a.get("to", -1) and (a.kind in ["baton", "all_out"] or l.get("target", -1) == a.get("target", -1)))
		ok(legal, "%s: the tip says something you can't do: %s" % [who, a])
		if not legal:
			return
		var from: int = b.events.size()
		b.act(a if not a.is_empty() else {"kind": "guard"})
		downs += b.events.slice(from).filter(func(e): return e.t == "one_more").size()
		if a.get("kind", "") == "all_out":
			ok(downs == 2 and b.stats.all_outs == 1, "%s: SHIP IT after %d knock-downs" % [who, downs])
			ok(b.teach_step().is_empty(), "%s: still teaching after SHIP IT" % who)
			ok(quiet <= 2, "%s: %d turns with no tip on the way" % [who, quiet])
			return
	ok(false, "%s: the tips never got to SHIP IT" % who)

func _lesson(b, poke_first: bool) -> void:
	ok(b.phase == "input", "the enemies act before the crew")
	var m: Dictionary = b.teach_move(b.cur)
	ok(not m.is_empty(), "whoever is up first can't knock anything down")
	if m.is_empty():
		return
	ok(b.known.has(b.units[m.target].id), "the chart of the enemy to hit isn't read")
	if poke_first:      # someone wore it down with plain attacks first
		b.units[m.target].hp = 1 + b.units[m.target].hp / 6
	var from: int = b.events.size()
	b.act({"kind": "skill", "skill": m.skill, "target": m.target})
	var said: Array = b.events.slice(from).map(func(e): return e.t)
	ok(b.units[m.target].down and not b.units[m.target].ko, "the weakness hit doesn't leave the enemy down")
	ok("one_more" in said and b.extra and b.taught, "no One More after it")
	# The other enemy, if anyone on the line can: then everyone is down and SHIP IT is there.
	for i in b.front:
		var n: Dictionary = b.teach_move(i)
		if n.is_empty() or i == b.cur:
			continue
		while b.phase == "input" and b.cur != i:
			b.act({"kind": "guard"})
		if b.phase == "input":
			b.act({"kind": "skill", "skill": n.skill, "target": n.target})
			ok(b.legal().any(func(a): return a.kind == "all_out"), "both are down and there is no SHIP IT")
		return

# ---------------------------------------------------------------- the real screens

func stuck() -> bool:
	return Time.get_ticks_msec() - started > 200000

func view() -> Node:
	for c in game.screen.get_children():
		if "core" in c and not c.is_queued_for_deletion():
			return c
	return null

func find(words: String) -> Button:
	for b in game.screen.find_children("*", "Button", true, false):
		if words in b.text and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null

func tap(words: String) -> void:
	while find(words) == null and not stuck():
		await process_frame
	await create_timer(0.7).timeout
	var b := find(words)
	ok(b != null, "never saw '%s'" % words)
	if b == null:
		return
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = b.get_global_rect().get_center()
		ev.global_position = ev.position
		root.push_input(ev, true)
	await process_frame

func tips(v: Node) -> Array:
	return v.menu.get_children().filter(func(p): return p.has_meta("tip") and not p.is_queued_for_deletion()).map(func(p): return p.get_child(0))

## One tip, on the screen, its words inside its box, clear of every command and of the fox whose turn it is.
func tip_ok(v: Node, about: String) -> void:
	var t := tips(v)
	ok(t.size() == 1, "%d tips when it should explain %s" % [t.size(), about])
	if t.size() != 1:
		return
	var l: Label = t[0]
	ok(about in l.text, "the tip should explain %s: '%s'" % [about, l.text])
	var p: Rect2 = l.get_parent().get_global_rect()
	ok(root.get_visible_rect().encloses(p), "the tip runs off the screen")
	ok(p.encloses(l.get_global_rect()), "the tip's words run out of its box (%s in %s)" % [l.get_global_rect(), p])
	for b in v.menu.get_children():
		if b is Button:
			ok(not p.intersects(b.get_global_rect()), "the tip is under %s" % b.text)
	var a: Dictionary = game.arena.actors[v.keys[v.core.cur]]
	var face: Vector2 = game.arena.on_screen(a.home + Vector3(0, a.height * 0.75, 0)) * v.size
	ok(not p.has_point(face), "the tip about %s is over the fox whose turn it is" % about)

func shot(n: String) -> void:
	if shots != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%d.png" % [shots, n, root.size.x])

func _screens() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		shots = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(shots)
	State.save_path = "user://campaign_first_fight.cfg"
	Campaign.autoplay = false
	await _play("blitzo", "", "")
	await _play("vig", "blitzo", "b")      # the Reviewer goes first, who has more commands
	await _play("blitzo", "torque", "c")   # the lead can't swap with the Harness, where the only Test skill is
	await _play("torque", "blitzo", "d")   # the same the other way round
	State.erase()

func _play(lead: String, off: String, tag: String) -> void:
	started = Time.get_ticks_msec()
	var st := State.new(State.fresh(lead, "normal"))
	if off != "":
		st.assign("harness", off)
	st.data.step = "tutorial"
	st.save()
	change_scene_to_file("res://campaign/campaign.tscn")
	await process_frame
	while current_scene == null or current_scene.get("arena") == null:
		await process_frame
	game = current_scene
	game.prefs.sound = false
	await tap("CONTINUE")
	await tap("SKIP")
	while (view() == null or find("ATTACK") == null) and not stuck():
		await process_frame
	var v := view()
	await create_timer(1.2).timeout
	ok(not v.core.events.any(func(e): return e.t == "act"), "something happened before the first tap")
	await shot(tag + "1_tip")
	tip_ok(v, "Tap SKILL")
	# The weak spot is up beside its name, and the whole chart with what ? means is one tap away.
	ok(v.top.get_children().any(func(l): return l is Label and l.text.begins_with("Weak: ")), "the weak spot to hit isn't shown")
	await tap("INFO")
	await create_timer(0.3).timeout
	ok(v.menu.get_children().any(func(l): return l is Label and "nobody has tried" in l.text), "INFO doesn't say what ? means")
	await shot(tag + "1b_info")
	await tap("BACK")
	# Only what the tip says.
	var m: Dictionary = v.core.teach_move(v.core.cur)
	await tap("SKILL")
	await shot(tag + "2_skills")
	await tap(D.SKILL[m.skill].name)
	await create_timer(0.4).timeout
	await shot(tag + "3_target")
	await tap(v.core.units[m.target].name)
	await create_timer(1.0).timeout
	ok(v.core.taught, "following the tip gives no One More")
	while not (v.core.phase == "input" and find("BATON PASS") != null) and not stuck():
		await process_frame
	await create_timer(0.8).timeout
	await shot(tag + "4_one_more")
	if v.core.teach_step().get("kind", "") != "baton":      # nobody the lead can pass to has it: the other way round
		await _follow(v, tag)
		return
	tip_ok(v, "BATON PASS")
	await tap("BATON PASS")
	await create_timer(1.0).timeout
	await shot(tag + "5_baton")
	# Settled, every word on the screen is clear of every other choice's button.
	var rows: Array = v.menu.get_children().filter(func(b): return b is Button)
	ok(rows.size() >= 4, "only %d choices in the baton list, BACK included" % rows.size())
	for b in rows:
		for l in b.get_children().filter(func(c): return c is Label):
			for other in rows:
				ok(other == b or not l.get_global_rect().intersects(other.get_global_rect()), "'%s' runs into %s" % [l.text, other.text])
	# Hand the go over, as the tip said, and follow the rest.
	var to: int = v.core.teach_step().get("to", -1)
	ok(to >= 0, "nobody to pass to")
	if to < 0:
		return
	await tap("→ " + v.core.units[to].name)
	await _follow(v, tag)

## The rest of the fight by its tips alone, with real taps, until SHIP IT.
func _follow(v: Node, tag: String) -> void:
	for turn in 10:
		while not (v.core.phase == "input" and find("GUARD") != null) and not stuck():
			await process_frame
		await create_timer(1.0).timeout
		var a: Dictionary = v.core.teach_step()
		await shot("%s6_follow%d_%s" % [tag, turn, a.get("kind", "none")])
		if a.is_empty():
			ok(tips(v).is_empty(), "a tip with nothing to say")
			await tap("GUARD")
			await create_timer(1.0).timeout
			continue
		match a.kind:
			"all_out":
				tip_ok(v, "SHIP IT!")
				await tap("SHIP IT!")
				while is_instance_valid(v) and v.core.phase not in ["won", "lost"] and find("ATTACK") == null and not stuck():
					await process_frame
				if is_instance_valid(v):
					ok(v.core.stats.all_outs == 1, "SHIP IT did nothing")
				await create_timer(1.0).timeout
				ok(not is_instance_valid(v) or tips(v).is_empty(), "a tip is still up after SHIP IT")
				return
			"baton":
				tip_ok(v, "BATON PASS")
				await tap("BATON PASS")
				await tap("→ " + v.core.units[a.to].name)
			"attack":
				tip_ok(v, "Tap ATTACK")
				await tap("ATTACK")
				await create_timer(0.4).timeout
				await tap(v.core.units[a.target].name)
			"skill":
				tip_ok(v, "Tap SKILL")
				await tap("SKILL")
				await tap(D.SKILL[a.skill].name)
				await create_timer(0.4).timeout
				await tap(v.core.units[a.target].name)
		await create_timer(1.0).timeout
	ok(false, "%s: the tips never got to SHIP IT on the screens" % tag)
