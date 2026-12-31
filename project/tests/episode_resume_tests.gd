extends SceneTree
## Leaving the game and pressing Continue, at every moment of Duff's burger and the scene after it (Codex, Dec 22:
## leaving just after the win kept the win and lost the marks the next scene is about). Plays it for real, copies the
## save at each new line, button and card, then comes back from each copy: the same step is asked for, the table looks
## right, and it plays on to Incident 1. The copies include the instant a tap is taken, and the step to expect is
## counted here, tap by tap, not read back from the game. Then every wave of every incident's fight, and saves from when the
## incidents were puzzles: won, half way, or with nonsense in them.
##   godot --headless --path . --script res://tests/episode_resume_tests.gd
## Last line: EPISODE RESUME PASS or EPISODE RESUME FAIL.
const Episode = preload("res://episode/episode.gd")
const Fights = preload("res://episode/fights.gd")
const D = preload("res://campaign/data.gd")
const STEPS := ["look", "mark", "lines"]      # the three taps
const SAVE := "user://episode_resume_tests.cfg"
var fails := 0
var ep: Node
var made := 0      # how many of the three taps this test has made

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
	return "%s | %s | %s | %s" % [ep.chapter, h.card.get("title", ""), h.words if h.waiting else "", asked()]

## The step being asked for in Duff's burger, "" when nothing is.
func asked() -> String:
	return ep.hud.options[0][0] if ep.hud.mode == "choices" else ""

## One step on: a line tapped past, a card answered. Answers that branch take the first button.
func tap() -> void:
	var h = ep.hud
	if not h.card.is_empty():
		h.chose.emit(h.card.buttons[0][0])
	elif h.waiting:
		h.advanced.emit()
	elif asked() != "":
		if asked() == STEPS[mini(made, 2)]:
			made += 1
		h.chose.emit(asked())      # the first button is the right one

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
		t.append("%s%s%s at %.2f" % [p.name.text, " seen inside" if p.done.visible else " gray", " lines" if p.sear.visible else "", p.node.position.x])
	return "%s, table %s" % [str(t), ep.stage.table.visible]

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

## The record as it stands when `enc` begins.
func before(enc: String) -> Dictionary:
	var stats := Episode.fresh_stats()
	stats.done = Episode.ORDER.slice(0, Episode.ORDER.find(enc)).filter(func(c): return c == "patty" or c in Episode.TITLES)
	return stats

## Taps through to the first turn of a fight.
func to_fight(secs := 120.0) -> bool:
	var end: float = ep.clock + secs
	while ep.clock < end:
		await process_frame
		if ep.bout != null and ep.bout.view != null and ep.bout.layer.visible:
			return true
		tap()
	return false

func _run() -> void:
	await open(written("patty", Episode.fresh_stats(), {}))
	var moments: Array = []
	var last := ""
	var live := ""
	while not (ep.chapter == "green" and not ep.hud.card.is_empty()):
		await process_frame
		var now := moment()
		if now != last:
			last = now
			moments.append([now, FileAccess.get_file_as_bytes(SAVE), made])
			if ep.chapter == "greenlight" and live == "" and ep.hud.waiting:
				live = marks()
		var before := made
		tap()
		if made > before:      # left with the thumb still down: no frame has run since the tap
			moments.append(["the tap on " + STEPS[before], FileAccess.get_file_as_bytes(SAVE), made])
	check(made == 3, "straight through took %d of the three taps" % made)
	check("COOKED seen inside lines at -0.2" in live and "RAW seen inside at 0.2" in live, "played straight through, the table was: " + live)
	check(moments.size() > 20, "only %d moments between the first tap and Incident 1" % moments.size())
	var kinds := {}
	var asks := {}
	for m in moments:
		kinds[m[1].get_string_from_utf8()] = true
		await open(m[1])
		check((ep.chapter == "patty") == (m[2] < 3), "left at “%s”, %d taps made: came back to %s" % [m[0], m[2], ep.chapter])
		if ep.chapter == "patty" and m[2] < 3:
			var end: float = ep.clock + 60.0
			while asked() == "" and ep.clock < end:
				if ep.hud.waiting:
					tap()
				await process_frame
			asks[asked()] = true
			check(asked() == STEPS[m[2]], "left at “%s”: asked for %s, not %s" % [m[0], asked(), STEPS[m[2]]])
			var t: String = marks()
			check((" lines" in t) == (m[2] == 2) and not "inside" in t and ("?" in t) == (m[2] == 0), "left at “%s”: the table came back as %s" % [m[0], t])
		if ep.chapter in ["patty", "greenlight"]:
			check(await to_line("greenlight"), "left at “%s”: never got to serving it" % m[0])
			check(marks() == live, "left at “%s”: it was served as %s" % [m[0], marks()])
		check(await to_line("green"), "left at “%s”: never got to Incident 1" % m[0])
		check(ep.stats.done == ["patty"], "left at “%s”: the burger counted as %s" % [m[0], str(ep.stats.done)])
		check(not ep.stage.table.visible, "left at “%s”: lunch is still out in Incident 1" % m[0])
	check(asks.size() == 3, "only came back to %s" % str(asks.keys()))
	print("%d moments, %d different saves" % [moments.size(), kinds.size()])

	# Left in any wave: Continue is in that wave, with its enemies, the crew whole, and no card or won wave again.
	for enc in Fights.LIST:
		for w in Fights.LIST[enc].waves.size():
			await open(written(enc, before(enc), {"enc": enc, "wave": w}))
			var card: String = ep.hud.card.get("title", "")
			check((card == Episode.TITLES[enc][0]) == (w == 0), "%s, wave %d: came back to the card '%s'" % [enc, w + 1, card])
			check(await to_fight(), "%s, wave %d: never got to the fight" % [enc, w + 1])
			var foes: Array = ep.bout.view.core.alive(1).map(func(i): return ep.bout.view.core.units[i].id)
			check(foes == Fights.LIST[enc].waves[w].foes.map(func(f): return f[0]), "%s, wave %d: came back to %s" % [enc, w + 1, foes])
			check(ep.bout.view.core.front.all(func(i): return ep.bout.view.core.units[i].hp == ep.bout.view.core.units[i].mhp), "%s, wave %d: the crew came back hurt" % [enc, w + 1])
			var kept := ConfigFile.new()
			kept.load(SAVE)
			check(kept.get_value("run", "rules").enc == enc and kept.get_value("run", "rules").wave == w, "%s, wave %d: the save now says %s" % [enc, w + 1, kept.get_value("run", "rules")])

	# Left in a second wave, hurt and with one coffee poured: they are as hurt, and it is as gone, when it comes back (Vig,
	# Dec 30: check what Continue makes of the first wave's costs). A hand-written one can't make them better than whole.
	for odd in [false, true]:
		var st := Fights.crew("backlog", "normal")
		var left := {"foxes": {}, "items": {"coffee": 1}, "known": {"tick": {"break": true}}}
		for id in D.FOXES:
			left.foxes[id] = [11, 5] if not odd else ["x", 9999]
		if odd:
			left.items = {"coffee": 40, "nothing": 3}
			left.known = 7
		await open(written("backlog", before("backlog"), {"enc": "backlog", "wave": 1, "crew": left}))
		check(await to_fight(), "a hurt crew never got to the fight")
		var core: Object = ep.bout.view.core
		for i in core.front:
			var u: Dictionary = core.units[i]
			if odd:
				check(u.hp == u.mhp and u.sp <= u.msp, "an odd save gave %s %s HP and %s SP" % [u.id, u.hp, u.sp])
			else:
				check(u.hp == 11 and u.sp == 5, "%s came back with %d HP and %d SP, not 11 and 5" % [u.id, u.hp, u.sp])
		check(core.items.get("coffee", 0) == (1 if not odd else Fights.LIST.backlog.coffee) and not core.items.has("nothing"), "came back with %s" % core.items)
		var again := ConfigFile.new()
		again.load(SAVE)
		if not odd:
			check(again.get_value("run", "rules").get("crew", {}).get("foxes", {}) == left.foxes, "and it isn't kept for the next time")

	# Saves from the puzzles. Won: it stays won. Part way, or anything odd in it: that incident's fight, from its first wave,
	# with its card and whoever it introduces (the Backlog puzzle had three waves of its own: Codex, Dec 30).
	for enc in Fights.LIST:
		var after: String = Episode.ORDER[Episode.ORDER.find(enc) + 1]
		var old := {"enc": enc, "turns": 5, "context": 2, "chaos": 3, "outcome": "won", "wave": 0, "mistakes": 1}
		await open(written(enc, before(enc).merged({"wrong": {enc: 1}}), old))
		check(await to_line(after), "%s, an old save left on its winning turn, never got to %s" % [enc, after])
		for odd in [["", 1], ["", 2], ["lost", 0], [7, "x"], ["", -4]]:
			old.outcome = odd[0]
			old.wave = odd[1]
			await open(written(enc, before(enc), old))
			check(ep.hud.card.get("title", "") == Episode.TITLES[enc][0], "%s, an old save part way (%s): came back to the card '%s'" % [enc, odd, ep.hud.card.get("title", "")])
			check(await to_fight() and ep.fight.enc == enc and ep.fight.wave == 0, "%s, an old save part way (%s): came back to %s" % [enc, odd, ep.fight])
			for k in 300:
				if ep.bout.card != "":
					break
				await process_frame
			check(ep.bout.card == Fights.LIST[enc].waves[0].meet[0], "%s, an old save part way (%s): nobody was introduced" % [enc, odd])
	print("EPISODE RESUME PASS" if fails == 0 else "EPISODE RESUME FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
