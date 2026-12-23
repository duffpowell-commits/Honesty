extends SceneTree
## A won campaign fight stays won. The game is closed on the CLEAR card, before Continue, after each kind of fight: the
## first one, one on the map, a hook, a mid-boss, an arc's boss and a practice fight. (Vig, Dec 23: it had to be fought
## again.) Coming back, Continue goes to that same card, not to the fight or the words before it; the rewards are paid
## once, however often it's closed there; and the game goes on from it, to a next fight that is really fought.
##   godot --headless --path . --script res://tests/campaign_clear_card.gd
## Last line: CAMPAIGN CLEAR CARD PASS (<n> checks) or CAMPAIGN CLEAR CARD FAIL.
const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Campaign = preload("res://campaign/campaign.gd")
const LIMIT := 25.0            # real seconds for one kind of fight before it counts as stuck
var game: Node
var checks := 0
var fails := 0
var kind := ""
var started := 0

func _initialize() -> void:
	_run.call_deferred()

func ok(good: bool, what: String) -> void:
	checks += 1
	fails += int(not good)
	print("PASS  " if good else "FAIL  ", kind, ": ", what)

func stuck() -> bool:
	return Time.get_ticks_msec() - started > LIMIT * 1000.0

func view() -> Node:
	for c in game.screen.get_children():
		if "core" in c and not c.is_queued_for_deletion():
			return c
	return null

func buttons() -> Array:
	var out := []
	for b in game.screen.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion():
			out.append(b.text)
	return out

func words() -> String:
	var out := PackedStringArray()
	for l in game.screen.find_children("*", "", true, false):
		if (l is Label or l is RichTextLabel) and l.is_visible_in_tree() and not l.is_queued_for_deletion():
			out.append(l.text)
	return "\n".join(out)

func press(what: String) -> void:
	while not stuck():
		for b in game.screen.find_children("*", "Button", true, false):
			if b.text == what and b.is_visible_in_tree() and not b.is_queued_for_deletion():
				b.pressed.emit()
				await process_frame
				return
		await process_frame
	ok(false, "never saw the button '%s' (showing %s)" % [what, buttons()])

func wait_words(what: String) -> bool:
	while not stuck():
		if what in words():
			return true
		await process_frame
	ok(false, "never read '%s' (reading %s)" % [what, words().left(120)])
	return false

## Closes the game where it is, whatever it was doing, and opens it again: only the file is left of it.
func open_again() -> void:
	change_scene_to_packed(load("res://campaign/campaign.tscn"))
	await process_frame
	await process_frame
	while current_scene == null or current_scene.get("arena") == null or current_scene == game:
		await process_frame
	game = current_scene
	game.prefs.sound = false
	await press("CONTINUE")

func win() -> void:
	while view() == null and not stuck():
		await process_frame
	var v := view()
	if v == null:
		ok(false, "no fight came up")
		return
	var core = v.core
	var said := -1
	while is_instance_valid(v) and not v.is_queued_for_deletion() and not stuck():
		if core.phase == "input" and v.menu.get_child_count() > 0 and said != core.events.size():
			said = core.events.size()
			for u in core.units:
				if u.side == 1 and not u.ko:
					u.hp = 1
			v.chosen.emit({"kind": "attack", "target": core.alive(1)[0]})
		await process_frame

## The CLEAR card, or the fight: whichever comes first. SKIPs nothing, so words before either show up as "words".
func first_thing() -> String:
	while not stuck():
		if view() != null:
			return "the fight"
		if "CLEAR" in words() and "XP each" in words():
			return "CLEAR"
		if "SKIP" in buttons():
			return "words"
		if "Fight for it" in buttons() or "Go" in buttons():
			return "the card before the fight"
		await process_frame
	return "nothing"

func paid(d: Dictionary) -> Array:
	var out := [d.cash, d.stats.battles, d.items]
	for id in D.FOXES:
		out.append([d.foxes[id].lv, d.foxes[id].xp])
	return out

func at_node(st, what: String, floor_i: int) -> void:
	st.data.field.floor = floor_i
	st.data.field.map = State.make_floor(0, floor_i)
	st.data.field.done = [0]
	for n in st.data.field.map.nodes:
		if n.kind == what:
			st.data.field.at = n.id
			return

func _run() -> void:
	State.save_path = "user://campaign_clear_card.cfg"
	Campaign.autoplay = false
	Engine.time_scale = 8.0
	for k in ["the first fight", "a fight on the map", "a hook", "a mid-boss", "a boss", "a practice fight"]:
		await one(k)
	kind = "a save with the wrong things in it"
	bad()
	print("CAMPAIGN CLEAR CARD PASS (%d checks)" % checks if fails == 0 else "CAMPAIGN CLEAR CARD FAIL (%d of %d)" % [fails, checks])
	State.erase()
	quit(0 if fails == 0 else 1)

func one(k: String) -> void:
	kind = k
	started = Time.get_ticks_msec()
	var st := State.new(State.fresh("vig", "normal"))
	if k == "the first fight":
		st.data.step = "tutorial"
	else:
		st.start_arc(0)
		st.data.step = "field"
	match k:
		"a fight on the map":
			at_node(st, "battle", 0)
		"a hook":
			at_node(st, "hook", 0)
		"a mid-boss":
			at_node(st, "mid", 2)
		"a boss":
			at_node(st, "boss", 3)
		"a practice fight":
			st.start_days()
			st.data.step = "days"
			while not st.is_evening():
				st._advance_slot()
	st.save()
	var before := paid(st.data)
	var day: Array = [st.data.day, st.data.slot]
	await open_again()
	match k:
		"the first fight":
			await press("SKIP")
		"a hook":
			await press("Fight for it")
		"a mid-boss", "a boss":
			await press("SKIP")
			await press("Go")
		"a practice fight":
			await press("SKIP")
			while game.redraw != game._draw_day_menu and not stuck():
				await process_frame
			game.tapped.emit("spar")
	await win()
	await wait_words("XP each")
	for f in 20:                                 # the fight's own words go
		await process_frame
	var card := words()
	var due := paid(game.state.data)
	ok(due != before and due[1] == before[1] + 1, "it's won, and it pays")

	for time in ["closed there", "closed there again"]:
		if k == "a fight on the map" and time == "closed there again":      # and it brought two foxes closer
			var run := State.new(State.load_run())
			run.data.won.res.rank_up = [["blitzo", "claude", 1]]
			run.save()
		await open_again()
		var came := await first_thing()
		ok(came == "CLEAR", "%s, Continue comes back to %s" % [time, came])
		if came != "CLEAR":
			return
		for f in 20:
			await process_frame
		ok(words() == card, "%s, the card says the same" % time + ("" if words() == card else ": %s, not %s" % [words(), card]))
		ok(paid(game.state.data) == due and paid(State.load_run()) == due, "%s, it's paid once" % time)
	await press("Continue")
	if k == "a fight on the map":
		ok(await wait_words("BOND RANK 1"), "and on to the two foxes' scene, which is still owed")
		await open_again()                       # closed in that, too
		ok(await first_thing() == "CLEAR", "closed in that scene, it's back at the card")
		await press("Continue")
		while not "MENU" in buttons() and not stuck():
			if view() == null and game.screen.get_child_count() > 0:
				game.tapped.emit("next")
				game.tapped.emit("ok")
			await process_frame

	match k:
		"the first fight":
			await press("SKIP")
			while game.state.data.step != "arc_intro" and game.state.data.step != "field" and not stuck():
				await process_frame
			ok(game.state.data.arc == 0 and not game.state.data.field.is_empty(), "and on to the first arc")
		"a boss":
			await press("SKIP")
			while game.state.data.step != "arc_outro" and not stuck():
				await process_frame
			ok(game.state.data.step == "arc_outro", "and on to the end of the arc")
		"a practice fight":
			while [game.state.data.day, game.state.data.slot] == day and not stuck():
				await process_frame
			ok([game.state.data.day, game.state.data.slot] == ([day[0] + 1, 0] if day[1] + 1 >= D.SLOTS.size() else [day[0], day[1] + 1]), "and the evening is spent, once")
		_:
			if k in ["a hook", "a mid-boss"]:
				await press("SKIP")
			if k == "a hook":
				ok(game.state.data.field.hooks.values().any(func(h): return h), "and the hook is live")
				await press("Good")
			while not "MENU" in buttons() and not stuck():
				await process_frame
			ok("MENU" in buttons(), "and on to the map")
			if k == "a mid-boss":
				ok(game.state.data.field.floor == 3, "on the next floor")
	for f in 5:
		await process_frame
	ok(paid(game.state.data) == due, "with nothing paid twice on the way")
	if k == "a fight on the map":
		# The next fight is a fight: nothing left over from this one.
		var f: Dictionary = game.state.data.field
		for n in f.map.nodes:
			if n.kind == "battle" and n.id != f.at:
				f.map.nodes[f.at].links = [n.id]
				break
		game.tapped.emit("menu")
		await press("Back to the map")
		while not "MENU" in buttons() and not stuck():
			await process_frame
		game.tapped.emit("n%d" % game.state.next_nodes()[0])
		while "MENU" in buttons() and not stuck():
			await process_frame
		await open_again()
		var came := await first_thing()
		ok(came == "the fight", "the next one, closed before it's fought, comes back to %s" % came)
	ok(not stuck(), "inside %d seconds" % LIMIT)

## The record of a won fight is only text in a file: it may hold anything, and the fight still stays won.
func bad() -> void:
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	st.data.step = "field"
	st.mark_won({"xp": 5, "cash": 6, "news": {"vig": {"levels": 1, "learned": [D.SKILL.keys()[0]]}}, "rank_up": [["claude", "vig", 1]]})
	st.save()
	var back := State.new(State.load_run())
	ok(back.won_here() == st.data.won.res, "one that's right comes back whole")
	for res in [null, 4, "won", {}, {"xp": "lots", "cash": [], "news": 3, "rank_up": {}},
			{"news": {"nobody": {}, "vig": 7, "claude": {"levels": 1, "learned": "all"}, 3: {}}, "rank_up": [3, ["vig"], ["vig", "nobody", 1], ["vig", "claude", "one"]]}]:
		back.data.won.res = res
		ok(back.won_here() == {"xp": 0, "cash": 0, "news": {}, "rank_up": []}, "%s: won, with nothing on the card" % str(res).left(40))
	for won in [null, 3, "field", {}, {"at": 5}, {"at": "field 0 0 1 0 0"}]:
		back.data.won = won
		ok(back.won_here().is_empty(), "%s: not this fight" % str(won))
	st.data.day += 1
	ok(st.won_here().is_empty(), "and not once the crew has moved on")
