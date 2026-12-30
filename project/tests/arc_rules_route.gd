extends SceneTree
## The Dashboard's and History's floor 5 rules reach the fight a player gets: from Continue, through the map and
## campaign.gd's own fight(), with autoplay off. (GPT's rule suites call State.new_battle() themselves, so a fight()
## that forgot to say what kind of fight it is would switch both rules off and leave them green.)
##   godot --headless --path project --script res://tests/arc_rules_route.gd
## Last line: ARC RULES ROUTE PASS or FAIL.
const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Campaign = preload("res://campaign/campaign.gd")
const LIMIT := 90.0      # real seconds for each arc
var game: Node
var fails := 0
var started := 0

func _initialize() -> void:
	_run.call_deferred()

func ok(good: bool, what: String) -> void:
	print("PASS  " if good else "FAIL  ", what)
	fails += int(not good)

func stuck() -> bool:
	return Time.get_ticks_msec() - started > LIMIT * 1000

func button(text: String) -> Button:
	for b in game.screen.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion():
			return b
	return null

func core():
	for c in game.screen.get_children():
		if "core" in c and not c.is_queued_for_deletion():
			return c.core
	return null

## A run standing at the start of an arc's fifth floor.
func fifth(arc: int) -> State:
	var s := State.new(State.fresh("vig"))
	s.start_arc(arc)
	s.data.step = "field"
	for i in 4:
		s.next_floor()
	s.data.field.done = [0]
	return s

## Opens the save, presses CONTINUE and taps the first room; what comes back is the fight's own rules.
func enter(s: State):
	started = Time.get_ticks_msec()
	s.save()
	change_scene_to_file("res://campaign/campaign.tscn")
	await process_frame
	while current_scene == null or current_scene.get("arena") == null:
		await process_frame
	game = current_scene
	game.prefs.sound = false
	Engine.time_scale = 8.0
	while button("CONTINUE") == null and not stuck():
		await process_frame
	button("CONTINUE").pressed.emit()
	while button("MENU") == null and not stuck():
		await process_frame
	game.tapped.emit("n1")
	while core() == null and not stuck():
		await process_frame
	Engine.time_scale = 1.0
	ok(core() != null, "the fifth floor's room opens a fight")
	return core()

func _run() -> void:
	State.save_path = "user://arc_rules_route.cfg"
	Campaign.autoplay = false
	var dash = await enter(fifth(2))
	ok(dash != null and dash.dashboard_baton, "the Dashboard's Baton Pass rule is on in the fight a player gets")
	var s := fifth(3)
	for foe in s.node_foes(s.node(1)):      # the crew has learned everything about them...
		s.data.known[foe[0]] = {}
		for type in D.TYPES:
			s.data.known[foe[0]][type] = true
	var picks := []
	for i in 3:                             # ...and takes three notes in
		picks.append(s.history_choices(picks).keys()[0])
	s.data.field.history_notes = picks
	var notes := s.history_notes()
	ok(notes != {} and notes.hash() != s.data.known.hash(), "three notes are less than everything the crew knows")
	var hist = await enter(s)
	ok(hist != null and hist.known.hash() == notes.hash(), "History's fight starts from the three notes, not from everything")
	State.erase()
	print("ARC RULES ROUTE PASS" if fails == 0 else "ARC RULES ROUTE FAIL (%d)" % fails)
	quit(int(fails > 0))
