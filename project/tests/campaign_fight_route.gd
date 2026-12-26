extends SceneTree
## Where the crew is at every step of a fight's route, on the real campaign screens with autoplay off
## (Codex review of PR 23): lose, change the lineup, lose, retry, win, back on the map; a second fight,
## back on the map; then the arc's boss, the outro, the studio days, and the second arc, with the first
## arc's place gone. The result of each fight is fixed by hit points, the rest is the game's own flow.
##   godot --headless --path project --script res://tests/campaign_fight_route.gd
## Last line: CAMPAIGN FIGHT ROUTE PASS (<n> checks) or CAMPAIGN FIGHT ROUTE FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Campaign = preload("res://campaign/campaign.gd")
const LIMIT := 90.0            # real seconds before the whole route counts as stuck
var game: Node
var checks := 0
var fails := 0
var route: Array = []          # what happened, in order
var in_studio := 0             # frames of a fight in the studio, and not
var elsewhere := 0
var started := Time.get_ticks_msec()

func _initialize() -> void:
	_run.call_deferred()

func ok(good: bool, what: String) -> void:
	checks += 1
	print("PASS  " if good else "FAIL  ", what)
	if not good:
		fails += 1

func _done() -> void:
	print("route: ", " > ".join(route))
	print("CAMPAIGN FIGHT ROUTE PASS (%d checks)" % checks if fails == 0 else "CAMPAIGN FIGHT ROUTE FAIL (%d of %d)" % [fails, checks])
	Engine.time_scale = 1.0
	State.erase()
	quit(0 if fails == 0 else 1)

func stuck() -> bool:
	return (Time.get_ticks_msec() - started) / 1000.0 > LIMIT

## Up and visible, with nothing else showing.
func at(id: String) -> bool:
	var model := "office"
	for a in D.ARCS:
		if a.id == id:
			model = a.set
	if game.arena.place_now != id or not game.arena.places.has(model):
		return false
	for k in game.arena.places:
		if game.arena.places[k].visible != (k == model):
			return false
	return true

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

## Presses the button with these words, as a finger would, once it is on the screen.
func press(words: String) -> bool:
	while not stuck():
		for b in game.screen.find_children("*", "Button", true, false):
			if b.text == words and b.is_visible_in_tree() and not b.is_queued_for_deletion():
				b.pressed.emit()
				await process_frame
				return true
		await process_frame
	ok(false, "never saw the button '%s' (showing %s)" % [words, buttons()])
	return false

## Plays the fight that is up, to a win or a loss, watching where it is.
func play(win: bool) -> void:
	while view() == null and not stuck():
		await process_frame
	var v := view()
	if v == null:
		ok(false, "no fight came up")
		return
	var core = v.core
	var said := -1
	while is_instance_valid(v) and not v.is_queued_for_deletion() and not stuck():
		if at("studio"):
			in_studio += 1
		else:
			elsewhere += 1
		if core.phase == "input" and v.menu.get_child_count() > 0 and said != core.events.size():
			said = core.events.size()
			for u in core.units:
				if u.side == (1 if win else 0) and not u.ko:
					u.hp = 1
			if not win:
				core.hooks["guard"] = false
			v.chosen.emit({"kind": "attack", "target": core.alive(1)[0]} if win else {"kind": "guard"})
		await process_frame
	route.append("won" if core.phase == "won" else "lost")
	ok(core.phase == ("won" if win else "lost"), "the fight was %s" % ("won" if win else "lost"))

func boot(change: Callable) -> void:
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	st.data.step = "field"
	change.call(st)
	st.save()

func on_map() -> bool:
	return "MENU" in buttons()

func wait_map() -> void:
	while not on_map() and not stuck():
		await process_frame

## Lays a path from where the crew stands to the first unfought node of this kind and taps it on the map.
func walk_to(kind: String) -> void:
	var f: Dictionary = game.state.data.field
	for n in f.map.nodes:
		if n.kind == kind and not n.id in f.get("done", []) and n.id != f.at:
			f.map.nodes[f.at].links = [n.id]
			break
	game.tapped.emit("menu")        # the map is drawn again with the path on it
	await press("Back to the map")
	await wait_map()
	game.tapped.emit("n%d" % game.state.next_nodes()[0])
	while on_map() and not stuck():
		await process_frame

func _run() -> void:
	State.save_path = "user://campaign_fight_route.cfg"
	Campaign.autoplay = false
	# The crew is standing on a battle it hasn't fought.
	boot(func(st):
		for n in st.data.field.map.nodes:
			if n.kind == "battle":
				st.data.field.at = n.id
				break)
	change_scene_to_file("res://campaign/campaign.tscn")
	while current_scene == null or current_scene.get("arena") == null:
		await process_frame
	game = current_scene
	game.prefs.sound = false
	Engine.time_scale = 8.0
	await press("CONTINUE")

	await play(false)
	ok(at("studio"), "after a loss the crew is still in the studio")
	await press("Change the lineup, then retry")
	while not "DONE" in buttons() and not stuck():
		await process_frame
	route.append("lineup")
	ok(at("studio"), "changing the lineup happens in the studio")
	await press("DONE")
	await play(false)
	ok(at("studio"), "after a second loss the crew is still in the studio")
	await press("Retry the fight")
	route.append("retry")
	await play(true)
	ok(at("studio"), "the results are read in the studio")
	await press("Continue")
	await wait_map()
	route.append("map")
	ok(at(D.ARCS[0].id), "after the win the map is in %s" % D.ARCS[0].title)
	ok(game.state.data.stats.losses == 2 and game.state.data.stats.retries == 2, "two losses, two retries on the books")

	# A second fight from the same map.
	await walk_to("battle")
	await play(true)
	await press("Continue")
	await wait_map()
	route.append("map")
	ok(at(D.ARCS[0].id), "after the second fight the map is in %s again" % D.ARCS[0].title)

	# The last floor's boss, the outro, the days, and on to the next arc.
	var first: Node = game.arena.places[D.ARCS[0].set]
	var f: Dictionary = game.state.data.field
	f.floor = 3
	f.map = State.make_floor(0, 3)
	f.done = [0]
	f.at = 0
	await walk_to("stairs")
	await press("SKIP")
	await wait_map()
	ok(game.state.data.field.floor == 4, "the fourth-floor stairs open floor five")
	await walk_to("boss")
	await press("Continue")
	await press("SKIP")
	await press("SKIP")
	ok(at(D.ARCS[0].id), "the boss is met in %s" % D.ARCS[0].title)
	await press("Go")
	await play(true)
	await press("Continue")
	while not "SKIP" in buttons() and not stuck():
		await process_frame
	ok(at(D.ARCS[0].id), "the boss's last words are said in %s" % D.ARCS[0].title)
	await press("SKIP")
	while game.state.data.step != "arc_outro" and not stuck():
		await process_frame
	while not "SKIP" in buttons() and not stuck():
		await process_frame
	route.append("outro")
	ok(at("studio"), "the outro is told in the studio")
	await press("SKIP")
	while game.state.data.step != "days" and not stuck():
		await process_frame
	route.append("days")
	ok(at("studio"), "the studio days are in the studio")
	game.state.data.day = D.DAYS_BETWEEN      # the days themselves are not what this checks
	await press("SKIP")
	while not (game.state.data.arc == 1 and "SKIP" in buttons()) and not stuck():
		if "MENU" in buttons():
			break
		await process_frame
	route.append("arc 2")
	ok(at(D.ARCS[1].id), "the second arc opens in %s" % D.ARCS[1].title)
	ok(not is_instance_valid(first), "the first arc's place is gone")
	ok(game.arena.places.size() == 2, "two places are loaded, the studio and this arc's (%s)" % [game.arena.places.keys()])
	await press("SKIP")
	await wait_map()
	await walk_to("battle")
	await play(true)
	await press("Continue")
	await wait_map()
	route.append("map 2")
	ok(at(D.ARCS[1].id), "after a fight in the second arc the map is in %s" % D.ARCS[1].title)
	ok(in_studio > 100 and elsewhere == 0, "all six fights were in the studio (%d frames in, %d out)" % [in_studio, elsewhere])
	ok(not stuck(), "the route finished inside %d seconds" % LIMIT)
	_done()
