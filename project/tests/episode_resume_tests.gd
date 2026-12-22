extends SceneTree
## Leaving the game and pressing Continue, at every point between winning Incident 1 and the start of Incident 2
## (Codex, Dec 22: leaving just after the win kept the win and lost the marks the next scene is about). Plays the
## incident for real, copies the save at each new line, card and turn from the winning tap on, then comes back from
## each copy and looks at the table and the build board. Then every other incident, left on its winning turn.
##   godot --headless --path . --script res://tests/episode_resume_tests.gd
## Last line: EPISODE RESUME PASS or EPISODE RESUME FAIL.
const Episode = preload("res://episode/episode.gd")
const Rules = preload("res://episode/rules.gd")
const PLAN := [[Rules.TORQUE, "scan", -1], [Rules.VIG, "brief", -1], [Rules.BLITZO, "glint", 0], [Rules.CLAUDE, "sear", 1],
	[Rules.COFFEE, "coffee", -1], [Rules.TORQUE, "verify", -1]]
## The same win after two wrong calls: more mess in the room, the same marks on the plate.
const MESSY := [[Rules.TORQUE, "scan", -1], [Rules.VIG, "brief", -1], [Rules.BLITZO, "glint", 1], [Rules.BLITZO, "glint", 0], [Rules.COFFEE, "coffee", -1],
	[Rules.CLAUDE, "sear", 1], [Rules.TORQUE, "verify", -1]]
const SAVE := "user://episode_resume_tests.cfg"
var fails := 0
var ep: Node

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", what)

func _initialize() -> void:
	Engine.time_scale = 12.0
	Engine.max_fps = 0
	Episode.save_path = SAVE
	Episode.splashed = true
	_run.call_deferred()

func open(save: PackedByteArray) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_buffer(save)
	f.close()
	Episode.boot = "resume"
	if current_scene != null:
		current_scene.dead = true      # leaving: nothing of it may write the save again
	change_scene_to_file("res://episode/episode.tscn")
	await process_frame
	await process_frame
	while current_scene == null or current_scene.get("hud") == null or not current_scene.running:
		await process_frame
	ep = current_scene
	ep.prefs.sound = false

func written(chapter: String, stats: Dictionary, rules: Dictionary, carry := 1) -> PackedByteArray:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "chapter", chapter)
	cfg.set_value("run", "carry", carry)
	cfg.set_value("run", "stats", stats)
	cfg.set_value("run", "rules", rules)
	cfg.save(SAVE)
	return FileAccess.get_file_as_bytes(SAVE)

## What the player is looking at, in one line; changes with every line, card and turn.
func moment() -> String:
	var h = ep.hud
	return "%s | %s | %s | %s" % [ep.chapter, h.card.get("title", ""), h.words if h.waiting else "", ep.rules.turns]

## One step on: a line tapped past, a card answered. Answers that branch take the first button.
func tap() -> void:
	var h = ep.hud
	if not h.card.is_empty():
		h.chose.emit(h.card.buttons[0][0])
	elif h.waiting:
		h.advanced.emit()

## Everything the set shows apart from the foxes: what is out, and what it says.
func looks() -> Dictionary:
	var out := {}
	for n in ep.stage.find_children("*", "Node3D", true, false):
		if ep.stage.crew.is_ancestor_of(n) or not n.is_visible_in_tree():
			continue
		if n is Label3D:
			out[spot(n)] = n.text
		elif n is MeshInstance3D:
			out[spot(n)] = "there"
	return out

## Where a node sits, by its place among its brothers: names made up by the engine change from run to run.
func spot(n: Node) -> String:
	var at := PackedStringArray()
	while n != ep.stage:
		at.insert(0, "%d%s" % [n.get_index(), "" if n.name.begins_with("@") else " " + n.name])
		n = n.get_parent()
	return "/".join(at)

func marks() -> String:
	var t := []
	for p in ep.stage.patties:
		t.append("%s %s %s %s" % [p.name.text, p.tag.text, "shine" if p.glint.visible else "", "lines" if p.sear.visible else ""])
	return "%s, plan %s, table %s" % [str(t), ep.stage.brief_sheet.visible, ep.stage.table.visible]

## Plays on to the first line of `chapter`. False if it takes too long.
func to_line(chapter: String, secs := 240.0) -> bool:
	var end: float = ep.clock + secs
	while ep.clock < end:
		await process_frame
		if ep.chapter == chapter and (ep.hud.waiting or not ep.hud.card.is_empty()):
			await process_frame
			return true
		if ep.chapter != chapter:
			tap()
	return false

## The room at the printer's scene: the mess around it, and, once the patties have changed places, whether each still
## wears its own mark.
func room() -> String:
	var raw_left: bool = ep.stage.patties[0].node.position.x < ep.stage.patties[1].node.position.x
	return "%s | chaos %d | raw on the %s" % [marks(), ep.stage.chaos_shown, "left" if raw_left else "right"]

## Plays the printer's scene to the line said over the swapped patties.
func to_swap() -> bool:
	var end: float = ep.clock + 60.0
	while ep.clock < end and ep.chapter == "greenlight":
		await process_frame
		if ep.hud.waiting and "the marks are for" in ep.hud.words:
			return true
		tap()
	return false

func _run() -> void:
	await incident_one("cleanly", PLAN)
	await incident_one("after wrong calls", MESSY)
	await the_others()
	print("EPISODE RESUME PASS" if fails == 0 else "EPISODE RESUME FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)

func incident_one(how: String, plan: Array) -> void:
	# Play Incident 1 and keep every moment from the winning tap to Incident 2's first card.
	await open(written("patty", Episode.fresh_stats(), {}))
	var moments: Array = []
	var step := 0
	var last := ""
	var live := ""
	var live_room := ""
	var live_swap := ""
	while not (ep.chapter == "green" and not ep.hud.card.is_empty()):
		await process_frame
		if step == plan.size():
			var now := moment()
			if now != last:
				last = now
				moments.append([now, FileAccess.get_file_as_bytes(SAVE)])
				if ep.chapter == "greenlight" and live == "" and ep.hud.waiting:
					live = marks()
					live_room = room()
				if ep.chapter == "greenlight" and ep.hud.waiting and "the marks are for" in ep.hud.words:
					live_swap = room()
		if ep.hud.mode == "foxes" and step < plan.size() and not ep.hud.waiting and ep.hud.card.is_empty():
			var move: Array = plan[step]
			step += 1
			ep.hud.mode = "none"
			ep.hud.picked.emit(move[0], move[1], move[2])
			if step == plan.size():
				check(ep.rules.outcome == "won", "the plan didn't win: %s" % ep.rules.outcome)
				last = moment()
				moments.append(["the winning tap", FileAccess.get_file_as_bytes(SAVE)])
		elif step == 0 or step == plan.size() or ep.hud.waiting:
			tap()
	check("shine" in live and "lines" in live and live.count("CHECKED") == 2 and not "NOT CHECKED" in live, "played straight through, the marks were: " + live)
	check(live_swap != "" and live_swap != live_room, "%s: the patties never changed places" % how)
	print("won %s: %s" % [how, live_room])
	if plan == MESSY:
		check("chaos 1" not in live_room, "the wrong calls left no mess to check: " + live_room)
	check(moments.size() > 12, "only %d moments between the win and Incident 2" % moments.size())
	var kinds := {}
	for m in moments:
		kinds[m[1].get_string_from_utf8()] = true
		await open(m[1])
		if ep.chapter in ["patty", "greenlight"]:
			check(await to_line("greenlight"), "left at “%s”: never got to the printer's scene" % m[0])
			check(room() == live_room, "won %s, left at “%s”: the room came back as %s, not %s" % [how, m[0], room(), live_room])
			check(await to_swap() and room() == live_swap, "won %s, left at “%s”: after the swap it is %s, not %s" % [how, m[0], room(), live_swap])
		check(await to_line("green"), "left at “%s”: never got to Incident 2" % m[0])
		check(ep.stats.done == ["patty"], "left at “%s”: Incident 1 counted as %s" % [m[0], str(ep.stats.done)])
		check(not ep.stage.table.visible, "left at “%s”: lunch is still out in Incident 2" % m[0])
	print("%d moments, %d different saves" % [moments.size(), kinds.size()])

func the_others() -> void:
	# The other incidents, left on the winning turn: the next scene finds the room as it does after a win.
	for i in Episode.ORDER.size() - 1:
		var enc: String = Episode.ORDER[i]
		var after: String = Episode.ORDER[i + 1]
		if enc == "patty" or not enc in Episode.TITLES:
			continue
		var stats := Episode.fresh_stats()
		stats.done = Episode.ORDER.slice(0, i).filter(func(c): return c in Episode.TITLES)
		var r := Rules.new()
		r.start(enc, 1, enc in Episode.AS_FABLE)
		r.outcome = "won"
		r.chaos = 3                # won, but not tidily
		await open(written(enc, stats.duplicate(true), r.to_dict()))
		check(await to_line(after), "%s: left on the winning turn, never got to %s" % [enc, after])
		var came_back := looks()
		came_back["chaos"] = str(ep.stage.chaos_shown)
		await open(written(after, stats.duplicate(true), {}, 3))
		check(await to_line(after), "%s never started" % after)
		var should := looks()
		should["chaos"] = str(ep.stage.chaos_shown)
		for k in should:
			check(came_back.get(k) == should[k], "%s, left on the winning turn: %s is %s, should be %s" % [enc, k, came_back.get(k, "gone"), should[k]])
		for k in came_back:
			check(should.has(k), "%s, left on the winning turn: %s (%s) is still out" % [enc, k, came_back[k]])
