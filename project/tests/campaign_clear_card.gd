extends SceneTree
## A won campaign fight stays won. The game is closed on the CLEAR card, before Continue, after each kind of fight: the
## first one, one on the map, a hook, a mid-boss, an arc's boss and a practice fight. (Vig, Dec 23: it had to be fought
## again.) Coming back, Continue goes to that same card, not to the fight or the words before it; the rewards are paid
## once, however often it's closed there; a bond scene after the card comes once; a win that can't be written says so; and the game goes on from it, to a next fight that is really fought.
##   godot --headless --path . --script res://tests/campaign_clear_card.gd
## Last line: CAMPAIGN CLEAR CARD PASS (<n> checks) or CAMPAIGN CLEAR CARD FAIL.
const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Campaign = preload("res://campaign/campaign.gd")
# Captured by State.make_floor(1, 3) on 086886e, before the Archive gained a floor.
const LEGACY_ARCHIVE_MAP := "res://tests/fixtures/archive_floor_four_086886e.txt"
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

## Wins the fight that's up. `batons`: foxes the lead passed the baton to on the way.
func win(batons := []) -> void:
	while view() == null and not stuck():
		await process_frame
	var v := view()
	if v == null:
		ok(false, "no fight came up")
		return
	var core = v.core
	var said := -1
	var who := {}
	for i in core.units.size():
		who[core.units[i].id] = i
	while is_instance_valid(v) and not v.is_queued_for_deletion() and not stuck():
		if core.phase == "input" and v.menu.get_child_count() > 0 and said != core.events.size():
			said = core.events.size()
			for u in core.units:
				if u.side == 1 and not u.ko:
					u.hp = 1
			v.chosen.emit({"kind": "attack", "target": core.alive(1)[0]})
		if core.phase == "won" and not batons.is_empty():      # written into the fight's own record, which is what counts
			for id in batons:
				core.events.append({"t": "baton", "from": who["vig"], "to": who[id], "swap": false, "boost": 0})
			batons = []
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

func at_node(st, what: String, floor_i: int, legacy := false) -> void:
	st.data.field.floor = floor_i
	st.data.field.map = State.make_floor(0, floor_i)
	st.data.field.done = [0]
	if legacy:
		# Recreate the stored fourth-floor map as it was before Pipeline grew.
		for room in st.data.field.map.nodes:
			if room.kind == "event" and room.row == 2:
				room.kind = "cache"
			elif room.kind == "stairs":
				room.kind = "boss"
	for n in st.data.field.map.nodes:
		if n.kind == what:
			st.data.field.at = n.id
			return
	ok(false, "fixture contains %s on floor %d" % [what, floor_i + 1])

func _run() -> void:
	State.save_path = "user://campaign_clear_card.cfg"
	Campaign.autoplay = false
	Engine.time_scale = 8.0
	for k in ["the first fight", "a fight on the map", "a hook", "a mid-boss", "a boss", "a legacy fourth-floor boss", "the legacy Archive boss", "a practice fight"]:
		await one(k)
	await bonds()
	await refused()
	await another_run()
	await slow()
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
			at_node(st, "boss", 4)
		"a legacy fourth-floor boss":
			at_node(st, "boss", 3, true)
		"the legacy Archive boss":
			st.start_arc(1)
			st.data.field.floor = 3
			st.data.field.map = str_to_var(FileAccess.get_file_as_string(LEGACY_ARCHIVE_MAP))
			var boss: Dictionary = st.data.field.map.nodes.back()
			st.data.field.at = boss.id
			st.data.field.visited = [0, boss.id]
			st.data.field.done = [0]
			for fox in st.data.foxes.values():
				fox.lv = 12
			ok(st.field_floor_count() == 4 and boss.kind == "boss" and st.node_foes(boss).map(func(foe): return foe[0]) == D.ARCS[1].pair,
				"the saved four-floor Archive map still leads to the Narrators")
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
		"a mid-boss", "a boss", "a legacy fourth-floor boss", "the legacy Archive boss":
			if k == "a boss":
				await wait_words("THE FINAL CHECK")
				await press("Continue")
				await press("SKIP")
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
	match k:
		"the first fight":
			await press("SKIP")
			while game.state.data.step != "arc_intro" and game.state.data.step != "field" and not stuck():
				await process_frame
			ok(game.state.data.arc == 0 and not game.state.data.field.is_empty(), "and on to the first arc")
		"a boss", "a legacy fourth-floor boss", "the legacy Archive boss":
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

## Reads on until these words are up.
func read_to(what: String) -> bool:
	while not stuck():
		if what in words() or what in buttons():
			return true
		if "SKIP" in buttons():
			game.tapped.emit("next")
		await process_frame
	ok(false, "never got to '%s' (reading %s)" % [what, words().left(120)])
	return false

func scene_up() -> String:
	while not stuck():
		if "CLEAR" in words() and "XP each" in words():
			return "CLEAR"
		for l in words().split("\n"):
			if l.begins_with("BOND RANK"):
				return l
		if "MENU" in buttons():
			return "the map"
		if view() != null:
			return "the fight"
		await process_frame
	return "nothing"

## A won fight in which Vig passed the baton to two foxes, and grew closer to both: two scenes after the card. The game
## is closed in each, and after each: none comes twice, and none is lost.
func bonds() -> void:
	kind = "two bond scenes"
	started = Time.get_ticks_msec()
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	st.data.step = "field"
	at_node(st, "battle", 0)
	st.save()
	await open_again()
	await win(["blitzo", "claude"])
	await wait_words("XP each")
	var due := paid(game.state.data)
	var points: Dictionary = game.state.data.bonds.duplicate()
	ok(points["blitzo|vig"] == 2 and points["claude|vig"] == 2, "two foxes are a rank closer to Vig (or this tests nothing)")
	await press("Continue")
	var first := await scene_up()
	ok(first == "BOND RANK 1 · Blitzo & Vig", "the first comes after the card (%s)" % first)
	await open_again()
	var came := await scene_up()
	ok(came == first, "closed in it, it's back at the start of it, not at the card (%s)" % came)
	await read_to("BOND RANK 1 · Claude & Vig")
	await open_again()
	came = await scene_up()
	ok(came == "BOND RANK 1 · Claude & Vig", "closed in the second, the first doesn't come again (%s)" % came)
	await read_to("MENU")
	ok("MENU" in buttons(), "and on to the map")
	await open_again()
	came = await scene_up()
	ok(came == "the map", "closed there, neither comes again (%s)" % came)
	ok(paid(game.state.data) == due and game.state.data.bonds == points, "paid once, and no closer than they were")
	ok(not stuck(), "inside %d seconds" % LIMIT)

## The longest this card gets, every fox a level up and two lines about the save, held both ways: every word is on the
## panel and clear of the buttons.
func fits() -> void:
	var body := "+430 XP each   ·   +184 budget"
	for id in D.FOXES:
		body += "\n%s reaches Lv 7 · learns %s, %s" % [D.FOX[id].name, D.SKILL.release_train.name, D.SKILL.fuzz_storm.name]
	body += "\n" + game._kept()[0]
	var was: Vector2i = root.content_scale_size
	for held in [Campaign.WIDE_BASE, Campaign.TALL_BASE]:
		root.content_scale_size = held
		root.size = held
		await process_frame
		game._draw_card("CLEAR", body, [["ok", "Continue"], ["again", "Try to save again"]], Color.WHITE, false)
		for f in 3:
			await process_frame
		var said: Label
		var panel: Rect2
		for l in game.screen.find_children("*", "Label", true, false):
			if l.text == body and not l.is_queued_for_deletion():
				said = l
				panel = l.get_parent().get_global_rect()
		var box := said.get_global_rect()
		var clear := panel.encloses(box)
		for b in game.screen.find_children("*", "Button", true, false):
			if not b.is_queued_for_deletion() and b.get_global_rect().intersects(box):
				clear = false
		ok(clear, "held %s, every word on the card can be read (%s in %s)" % ["sideways" if held.x > held.y else "upright", box, panel])
	root.content_scale_size = was
	root.size = was
	game.redraw.call()

## The win can't be written: the card says so, lets the player try again, and says nothing once it is.
func refused() -> void:
	kind = "a win that can't be saved"
	started = Time.get_ticks_msec()
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	st.data.step = "field"
	at_node(st, "battle", 0)
	st.save()
	await open_again()
	while view() == null and not stuck():
		await process_frame
	var path: String = State.save_path
	State.save_path = "user://no_such_folder/save.cfg"
	await win()
	await wait_words("XP each")
	ok("NOT SAVED" in words() and "fight this one again" in words() and "Try to save again" in buttons(), "the card says so, and offers to try again")
	await fits()
	await press("Try to save again")
	await wait_words("XP each")
	ok("NOT SAVED" in words(), "and still says so while it can't")
	State.save_path = path
	ok(not State.load_run().has("won"), "the file still has the fight before it")
	await press("Try to save again")
	while "NOT SAVED" in words() and not stuck():
		await process_frame
	ok("XP each" in words() and not "Try to save again" in buttons(), "once it's written the card has nothing more to say")
	ok(not State.load_run().get("won", {}).is_empty(), "and the win is in the file")
	await open_again()
	var came := await first_thing()
	ok(came == "CLEAR", "closed there, it comes back to %s" % came)
	# The other way round: the win is in the file, and it's the saves after it that can't be written.
	var dir := ProjectSettings.globalize_path(path) + ".new"
	DirAccess.make_dir_absolute(dir)             # nothing can be written where the next save goes first
	await open_again()
	came = await first_thing()
	ok(came == "CLEAR" and "NOT SAVED" in words(), "won before, and now it can't save: back at %s, and it says so" % came)
	ok("This win is kept" in words() and not "fight this one again" in words(), "but not that the fight is to be fought again")
	ok(not State.load_run().get("won", {}).is_empty(), "which is so: the win is still in the file")
	# A good while later, and it still can't.
	var clock: float = game.state.data.stats.play
	while game.state.data.stats.play < clock + 3.0 and not stuck():
		await process_frame
	await press("Try to save again")
	await wait_words("XP each")
	ok(game.state.data.stats.play > State.load_run().stats.play + 2.0, "a while later the clock has moved on from the file's (or this tests nothing)")
	ok("This win is kept" in words() and not "fight this one again" in words(), "tried again then, and still refused: the win is still kept, and it says so")
	game.redraw.call()
	await process_frame
	ok("This win is kept" in words(), "also when the card is drawn again")
	DirAccess.remove_absolute(dir)
	await press("Try to save again")
	while "NOT SAVED" in words() and not stuck():
		await process_frame
	ok("XP each" in words(), "and once it can, the card has nothing more to say")

## Another run's win, in the same place, is in the file when this run wins there and can't be written.
func another_run() -> void:
	kind = "a win over another run's save"
	started = Time.get_ticks_msec()
	var st := State.new(State.fresh("torque", "normal"))
	st.start_arc(0)
	st.data.step = "field"
	at_node(st, "battle", 0)
	st.save()
	await open_again()
	while view() == null and not stuck():
		await process_frame
	var old := State.new(State.fresh("vig", "normal"))
	old.start_arc(0)
	old.data.step = "field"
	at_node(old, "battle", 0)
	old.data.stats.battles = 1
	old.mark_won({"xp": 25, "cash": 12, "news": {}, "rank_up": []})
	old.save()
	var dir := ProjectSettings.globalize_path(State.save_path) + ".new"
	DirAccess.make_dir_absolute(dir)
	await win()
	await wait_words("XP each")
	ok(old.data.won.at == game.state.data.won.at, "both are won in the same place (or this tests nothing)")
	ok("fight this one again" in words() and not "This win is kept" in words(), "the card doesn't take the other's win for this one")
	DirAccess.remove_absolute(dir)

## In a browser that won't take the quick copy: what the card says, and doesn't.
func slow() -> void:
	kind = "a win in a slow browser"
	started = Time.get_ticks_msec()
	var web = State.SaveFile.WebSave
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	st.data.step = "field"
	at_node(st, "battle", 0)
	st.mark_won({"xp": 25, "cash": 12, "news": {}, "rank_up": []})
	st.save()
	web.stand_in = FullBrowser.new()
	await open_again()
	await wait_words("XP each")
	ok("This browser is slow to keep a save. Wait a few seconds before you close the tab." in words(), "the card says to wait")
	ok(not "NOT SAVED" in words() and not "Try to save again" in buttons(), "and nothing worse")
	web.stand_in = null
	web.thin = false
	web.seen.clear()

class FullBrowser extends RefCounted:
	func take(_key: String) -> String:
		return ""
	func put(_key: String, _text: String) -> bool:
		return false
	func moved() -> void:
		pass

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
	back.data.won = {"at": st.data.won.at, "res": {}, "read": "yes", "scenes": 1}
	ok(back.read_here() == -1, "read, in words: the card comes again")
	for n in [-4, "two", null]:
		back.data.won = {"at": st.data.won.at, "res": {}, "read": true, "scenes": n}
		ok(back.read_here() == 0, "%s scenes seen: none" % str(n))
	for won in [null, 3, "field", {}, {"at": 5}, {"at": "field 0 0 1 0 0"}]:
		back.data.won = won
		ok(back.won_here().is_empty(), "%s: not this fight" % str(won))
	st.save()
	ok(st.win_is_kept(), "the win in the file is this one")
	st.mark_read(1)
	ok(st.win_is_kept(), "also from past the card")
	st.data.stats.play += 60.0
	ok(st.win_is_kept(), "and a minute later")
	for change in [func(d): d.lead = "torque", func(d): d.cash += 1, func(d): d.foxes.vig.xp += 1, func(d): d.stats.battles += 1, func(d): d.won.res.xp += 1, func(d): d.items.clear()]:
		var other := State.new(st.data.duplicate(true))
		change.call(other.data)
		ok(not other.win_is_kept(), "another run's win in the same place is not this one")
	var stale := State.new(st.data.duplicate(true))
	stale.data.field.at += 1
	stale.save()
	ok(not st.win_is_kept() and not stale.win_is_kept(), "nor one that's in the file for a fight the run isn't at")
	st.data.day += 1
	ok(st.won_here().is_empty(), "and not once the crew has moved on")
