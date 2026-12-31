extends SceneTree
## Plays the prologue through its real buttons, by tapping them where they are on screen, as somebody who has never seen
## it would: a line is tapped past, a card answered, and in a fight the tip's own words are followed ("Tap SKILL, then
## Assert"). With no tip up, ATTACK.
##   godot --headless --fixed-fps 20 --path . --script res://tests/episode_touch_run.gd -- win 844x390
##   xvfb-run -a godot --path . --fixed-fps 20 --rendering-driver opengl3 --resolution 844x390 \
##       --script res://tests/episode_touch_run.gd -- win 844x390 <folder for screenshots>       (slow without a graphics card)
## Modes: win (New game to the end card), lose (every incident's last wave lost once: retried, and once in Safe Mode),
## odd (Duff's burger left after the second tap and picked up again, then the raw one tapped first; ends there),
## resume (leaves through the title in False Green's second wave, during the outage and in the backlog's second wave;
## Continue comes back to that wave), menu (Title screen from the menu in the middle of a timed pause, then Restart).
## Uses its own save file. Every run also checks that each button's words and each spoken line fit their boxes, that
## everything tapped is big enough for a thumb, and that no tip covers a command.
## Last line: EPISODE TOUCH PASS, or the failures.

const Episode = preload("res://episode/episode.gd")
const Fights = preload("res://episode/fights.gd")
const D = preload("res://campaign/data.gd")
const SPEED := 6.0
const LEAVES := [["green", 1], ["drift", 0], ["backlog", 1]]       # resume: where it walks out, in order
const JARGON := ["context", "sync", "proof", "glint", "sear", "verify", "cue", "driver", "commit", "repo", "merge", "deploy", "scan"]

var mode := "win"
var shots := ""
var shape := Vector2i(844, 390)
var ep: Node
var fails: Array[String] = []
var cool := 0
var sim := 0.0
var frames := 0
var taps := 0
var small := 9999.0
var smallest := ""
var phase := 0
var phase_at := 0
var advances := 0
var heard := {}
var cards: Array = []
var tips := {}                 # which commands a tip asked for
var met: Array = []
var waves: Array = []  # every wave as it began
var burger: Array = []
var jargon := {}
var signs := {}
var swapped := false
var misfits := {}
var taken := {}
var splash_seen := false
var title_at := -1.0
var left := 0                  # resume: how many times it has walked out
var lost := {}                 # lose: incident -> times lost
var want_skill := ""           # the tip's own next step, once SKILL or ITEM is open
var want_target := ""
var offline_seen := false
var fable_seen := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	if args.size() > 1:
		shape = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	if args.size() > 2 and DisplayServer.get_name() != "headless":
		shots = args[2]
		DirAccess.make_dir_recursive_absolute(shots)
	Episode.save_path = "user://episode_touch_%s_%d.cfg" % [mode, root.size.x]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Episode.save_path))
	Engine.time_scale = SPEED
	_start.call_deferred()

## Without a window the size only sticks once the first frame has begun.
func _start() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = shape
	change_scene_to_file("res://episode/episode.tscn")

func check(ok: bool, what: String) -> void:
	if not ok and not what in fails:
		fails.append(what)
		print("FAIL  ", what)

func snap(name: String) -> void:
	if shots == "" or taken.has(name):
		return
	taken[name] = true
	root.get_texture().get_image().save_png("%s/%s_%dx%d.png" % [shots, name, root.size.x, root.size.y])

func press(at: Rect2, what: String, count := true) -> void:
	if count:
		var px: Vector2 = at.size * root.get_final_transform().get_scale()
		if minf(px.x, px.y) < small:
			small = minf(px.x, px.y)
			smallest = what
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at.get_center()
		ev.global_position = at.get_center()
		root.push_input(ev, true)
	taps += 1
	cool = 3

func find(list: Array, key: String) -> Dictionary:
	for b in list:
		if b.key == key and not b.disabled:
			return b
	return {}

func tap(b: Dictionary) -> void:
	if not b.is_empty():
		press(b.rect, b.label, b.label != "continue")

func done() -> void:
	check(root.size == shape, "this was played at %s, not %s" % [root.size, shape])
	print("taps %d, smallest target %.0f px, simulated %.0f s, %d different lines; waves: %s" % [taps, small, sim, heard.size(), ", ".join(waves)])
	print("tips asked for: %s" % str(tips))
	check(small >= 43.0, "%s was only %.0f px" % [smallest.c_escape(), small])
	check(splash_seen, "the studio splash with the exact mark never showed")
	check(title_at >= Episode.SPLASH_SECONDS - 0.05, "the title came %.2f s in, before the %.1f s splash ended" % [title_at, Episode.SPLASH_SECONDS])
	print("EPISODE TOUCH PASS (%s, %dx%d)" % [mode, root.size.x, root.size.y] if fails.is_empty() else "EPISODE TOUCH FAIL: " + "; ".join(fails))
	quit(0 if fails.is_empty() else 1)

func _process(delta: float) -> bool:
	sim += delta
	frames += 1
	ep = current_scene
	if ep == null or not is_instance_valid(ep) or not ep.has_method("give_way") or ep.hud == null:
		return false
	if sim > 60.0 * 60.0:
		check(false, "ran out of time in chapter %s, mode %s" % [ep.chapter, ep.hud.mode])
		done()
		return false
	_watch()
	if cool > 0:
		cool -= 1
		return false
	if ep.bout != null and ep.bout.layer.visible:
		_fight()
		return false
	if ep.hud._held():           # like a person, wait for the bar to settle before the next tap
		return false
	if mode == "menu":
		_menu_run()
		return false
	_room()
	return false

## What is on the screen, whoever put it there.
func _watch() -> void:
	var hud: Control = ep.hud
	if title_at < 0.0 and hud.card.get("title", "") == "TOTAL FOXUP":
		title_at = sim
	if title_at < 0.0 and not splash_seen:
		var sheet: Control = ep.get_node_or_null("Splash")
		if sheet != null and sheet.is_visible_in_tree():
			for t in sheet.find_children("*", "TextureRect", true, false):
				if t.texture == Episode.Wardrobe.LOGO and t.get_global_rect().size.x >= minf(root.size.x, root.size.y) * 0.4:
					splash_seen = true
	heard[hud.speaker + ": " + hud.words] = true
	if not hud.visible:
		return
	for c in hud.box.get_children():
		if c is Label and not c.is_queued_for_deletion():
			var bad := ""
			if c.has_meta("fits") and not c.get_meta("fits"):
				bad = "button title too long: "
			elif c.autowrap_mode != TextServer.AUTOWRAP_OFF and not c.clip_text and c.has_meta("box") and c.get_line_count() * c.get_line_height() > float(c.get_meta("box")) + c.get_line_height() * 0.25:
				bad = "text taller than its box: "
			if bad != "" and not misfits.has(c.text):
				misfits[c.text] = true
				check(false, bad + c.text.left(60))
	# The opening and Duff's burger are for somebody who has never seen the game or a line of code (Duff, Dec 22).
	if ep.chapter in ["patty", "greenlight"] and ep.stage.patties[0].node.position.x > ep.stage.patties[1].node.position.x + 0.3:
		swapped = true
	if ep.chapter not in ["opening", "patty"] or hud.phone or hud.card.get("title", "") == "TOTAL FOXUP":
		return
	for c in hud.box.get_children():
		if c is Label and not c.is_queued_for_deletion():
			for w in c.text.to_lower().replace("\n", " ").split(" ", false):
				if w.strip_edges().trim_suffix(".").trim_suffix(",").trim_suffix(":") in JARGON:
					jargon[c.text] = true
	for p in 2:
		var bit: Dictionary = ep.stage.patties[p]
		if ep.stage.table.visible:
			var looked: bool = ep.chapter == "patty" and ep.stats.lunch > 0 and hud.mode == "choices" and not swapped
			var hidden: bool = ep.chapter == "opening" or (ep.chapter == "patty" and ep.stats.lunch == 0 and hud.mode == "choices")
			if looked or hidden:
				signs[bit.name.text + (" after" if looked else " before")] = true

# ---------------------------------------------------------------- the room: lines, cards, the burger

func _room() -> void:
	var hud: Control = ep.hud
	var list: Array = hud.buttons()
	if not hud.card.is_empty():
		var title: String = hud.card.title
		if cards.is_empty() or cards[-1] != title:
			cards.append(title)
			print("card: %s  (%.0f s)" % [title, sim])
		snap("card_" + title.to_lower().replace(" ", "_").replace("?", ""))
		_card(title, list)
	elif hud.phone:
		return
	elif hud.waiting:
		if ep.stage.offline_sign.visible:
			offline_seen = true
			snap("outage")
			if _walks_out("drift", 0):
				return
		if ep.stage.fable_body.visible and ep.bout != null:
			fable_seen = true
			snap("fable")
		if mode == "odd" and phase == 0 and ep.stats.lunch == 2:      # marked and saved; the printer hasn't spun the table yet
			phase = 1
			_reopen()
			return
		tap(list.filter(func(b): return b.label == "continue")[0])
	elif hud.mode == "choices":
		if ep.chapter == "patty":
			for id in ["look", "mark", "plain" if mode == "odd" and not "plain" in burger else "lines"]:
				var b := find(list, "choice:" + id)
				if not b.is_empty():
					snap("burger_" + id)
					burger.append(id)
					tap(b)
					return
		else:
			snap("ship_it")
			tap(find(list, "choice:ship"))

func _card(title: String, list: Array) -> void:
	var want := ""
	match title:
		"TOTAL FOXUP":
			var back := (mode == "resume" and left > 0) or (mode == "odd" and phase == 1)
			want = "card:continue" if back else "card:new"
			check(not find(list, want).is_empty(), "no %s on the title" % want)
		"ALL CHECKS PASSED":
			if mode == "odd":
				check(burger == ["look", "mark", "plain", "lines"], "left after the mark, then the raw one first: tapped %s" % str(burger))
				check(heard.has("Torque: Not that one. No lines, no lunch. Try the other one."), "nobody stopped the raw one")
				check(swapped, "no swap on the odd route")
				done()
				return
			want = "card:ship" if mode == "lose" else "card:look"
		"THE CREW IS DOWN":
			check(mode == "lose", "a new player who does what the tips say lost %s" % ep.chapter)
			lost[ep.chapter] = lost.get(ep.chapter, 0) + 1
			want = "card:safe" if ep.chapter == "scope" else "card:retry"
		"EPISODE COMPLETE":
			_wrap_up()
			return
		_:
			for b in list:
				if want == "" and b.key.begins_with("card:"):
					want = b.key
	tap(find(list, want))

## resume: leaves for the title here, if this is the next place it's to be done from.
func _walks_out(enc: String, wave: int) -> bool:
	if mode != "resume" or left >= LEAVES.size() or LEAVES[left] != [enc, wave] or ep.chapter != enc:
		return false
	left += 1
	print("leaving %s, wave %d" % [enc, wave + 1])
	_reopen()
	return true

func _reopen() -> void:
	Episode.boot = "title"
	ep.dead = true
	reload_current_scene()
	cool = 20

# ---------------------------------------------------------------- a fight

func _buttons(at: Node) -> Array:
	return at.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion())

func _fight() -> void:
	var bout: Node = ep.bout
	var v: Control = bout.view
	var b = v.core
	var wave := "%s %d" % [ep.fight.enc, ep.fight.wave + 1]
	if waves.is_empty() or waves[-1] != wave:
		waves.append(wave)
		check(b.alive(1).map(func(i): return b.units[i].id) == Fights.LIST[ep.fight.enc].waves[ep.fight.wave].foes.map(func(f): return f[0]), "%s began with the wrong enemies" % wave)
	if bout.card != "":
		var got: Array = _buttons(bout.screen).filter(func(x): return x.text == "GOT IT")
		if got.size() == 1:
			if met.is_empty() or met[-1] != bout.card:
				met.append(bout.card)
				_meet_fits(bout)
			elif got[0].get_parent().scale.is_equal_approx(Vector2.ONE):      # it has finished popping in
				snap("meet_" + bout.card)
				press(got[0].get_global_rect(), "GOT IT")
		cool = 12
		return
	if b.phase != "input" or v.menu.get_child_count() == 0 and v.picking.is_empty():
		return
	if ep.fight.wave > 0 and _walks_out(ep.fight.enc, ep.fight.wave):
		return
	# lose: the last wave of each incident, once. One hit from anybody finishes them, and they only guard.
	var throwing: bool = mode == "lose" and ep.fight.wave == Fights.LIST[ep.fight.enc].waves.size() - 1 and not lost.has(ep.fight.enc)
	if throwing:
		for i in b.front:
			if not b.units[i].get("away", false):
				b.units[i].hp = mini(b.units[i].hp, 1)
	if not v.picking.is_empty():
		_target(v)
		return
	var on: Array = _buttons(v.menu)
	if v.menu_mode == "main":
		var tip := ""
		for c in v.menu.get_children():
			if c.has_meta("tip") and not c.is_queued_for_deletion():
				tip = c.get_child(0).text
				_tip_fits(c, on)
		snap("turn_%s_%d" % [ep.fight.enc, ep.fight.wave + 1])
		want_skill = ""
		var word := "GUARD" if throwing else "ATTACK"
		var cut := tip.find("Tap ")
		if tip != "" and not throwing:
			check(cut >= 0, "a tip that doesn't say what to tap: " + tip)
			for k in ["SHIP IT!", "BATON PASS", "ATTACK", "SKILL", "SCAN", "ITEM", "GUARD"]:
				if tip.substr(cut + 4).begins_with(k):
					word = k
			tips[word] = tips.get(word, 0) + 1
			if word in ["SKILL", "ITEM"]:
				want_skill = tip.substr(cut).get_slice("then ", 1)
			want_target = tip
		if OS.has_environment("TOUCH_DEBUG"):
			print("  %s r%d %s hp %s them %s | %s | %s" % [wave, b.round_no, b.units[b.cur].name, b.front.map(func(i): return b.units[i].hp), b.alive(1).map(func(i): return b.units[i].hp), word, tip])
		var hit: Array = on.filter(func(x): return x.text == word)
		check(hit.size() == 1, "the tip says %s and there's no such button: %s" % [word, tip])
		if hit.size() == 1:
			press(hit[0].get_global_rect(), word)
			cool = 14
		return
	# A list: the one the tip named, or whoever has what the enemy hates.
	for x in on:
		var named: String = x.text.get_slice("  ·", 0).get_slice(" ×", 0).trim_prefix("→ ")
		if named != "BACK" and (want_skill.begins_with(named) if v.menu_mode != "baton" else ("but %s does" % named) in want_target):
			press(x.get_global_rect(), x.text)
			cool = 14
			return
	check(false, "the list has nothing called “%s”: %s" % [want_skill.left(24), on.map(func(x): return x.text)])
	done()

## The enemy it's weak on, the fox the tip was about, or the first there is.
func _target(v: Control) -> void:
	var on: Array = _buttons(v.over)
	if on.is_empty():
		return
	var best = null
	for x in on:
		if x.text == "BACK":
			continue
		if best == null or x.text.begins_with("WEAK!") or (x.text.get_slice("\n", 0) + " is nearly out") in want_target:
			best = x
			if best.text.begins_with("WEAK!"):
				break
	if best != null:
		press(best.get_global_rect(), best.text)
		cool = 14

func _meet_fits(bout: Node) -> void:
	for p in bout.screen.get_children():
		if p.has_meta("meet") and not p.is_queued_for_deletion():
			check(root.get_visible_rect().encloses(p.get_global_rect()), "%s's introduction runs off the screen" % bout.card)
			var foot := 0.0
			for l in p.get_children():
				if l is Label:
					check(l.position.y >= foot - 1.0, "%s's introduction: “%s” runs into the line above" % [bout.card, l.text.left(24)])
					foot = l.position.y + l.get_minimum_size().y
				elif l is Button:
					check(l.position.y >= foot - 1.0, "%s's introduction runs under its button" % bout.card)

func _tip_fits(p: Control, on: Array) -> void:
	var r := p.get_global_rect()
	if p.scale != Vector2.ONE:
		return          # still popping in
	check(root.get_visible_rect().encloses(r), "a tip runs off the screen: " + p.get_child(0).text.left(50))
	for x in on:
		check(not r.intersects(x.get_global_rect().grow(-1.0)) or x.position.x > ep.bout.screen.size.x, "a tip covers %s: %s" % [x.text, p.get_child(0).text.left(50)])

# ---------------------------------------------------------------- the menu, at the moments that used to hang or lose track

func _go(to: int) -> void:
	phase = to
	phase_at = frames

func _menu_run() -> void:
	var hud: Control = ep.hud
	var list: Array = hud.buttons()
	if frames - phase_at > 1500:
		check(false, "stuck at step %d of the menu run (chapter %s)" % [phase, ep.chapter])
		done()
		return
	var title: String = hud.card.get("title", "")
	match phase:
		0, 4:
			if title == "TOTAL FOXUP" or title == "START OVER?":
				tap(find(list, "card:new"))
			elif ep.chapter == "opening" and hud.cinema and title == "":
				_go(1 if phase == 0 else 5)
		1:      # tap through the first lines; the next thing is a timed pause
			if hud.waiting:
				var was: String = hud.words
				tap(list.filter(func(b): return b.label == "continue")[0])
				if was.begins_with("I checked that it"):
					_go(2)
		2:
			if not hud.waiting and not find(list, "menu").is_empty():
				tap(find(list, "menu"))
				_go(3)
		3, 7:
			if not find(list, "tab:Settings").is_empty() and hud.tab != 3:
				tap(find(list, "tab:Settings"))
			elif phase == 3 and not find(list, "title").is_empty():
				tap(find(list, "title"))
				cool = 12
				_go(4)
			elif phase == 7 and not find(list, "restart").is_empty():
				if find(list, "restart").label == "Tap again to restart":
					_go(8)
				tap(find(list, "restart"))
				cool = 12
		5:
			if title == "INCIDENT 1":
				tap(find(list, "menu"))      # above the card, as everywhere
				_go(7)
			elif title == "ALL CHECKS PASSED":
				tap(find(list, "card:look"))
			elif hud.mode == "choices":
				burger.append(hud.options[0][0])
				tap(find(list, "choice:" + burger[-1]))
			elif not find(list, "skip").is_empty():
				tap(find(list, "skip"))
		8:
			if title == "INCIDENT 1" and not hud.phone:
				check(ep.fight.is_empty() and ep.stats.done == ["patty"], "Restart incident came back to %s, %s" % [ep.fight, ep.stats.done])
				done()

# ---------------------------------------------------------------- the end

func _wrap_up() -> void:
	var said := "\n".join(heard.keys())
	for need in ["Can you make me one burger?", "ONE IS RAW. GUESS.", "NOW GUESS.", "It's going in the game.", "What raw one?", "WE COME IN PEACE",
			"make me want a second look", "They've got legs!", "Oh. That's us.", "He's offline. Budget ran out.", "Give me three rounds.", "Might've upgraded him a little.",
			"We had meetings.", "This is the copy we needed.", "That's Draper.", "Wash, Rinse, Regret is open", "That was breakfast.", "Don't touch it.", "Working as intended."]:
		check(need in said, "never said: " + need)
	check(jargon.is_empty(), "studio words in the tutorial: %s" % str(jargon.keys()))
	check(offline_seen and fable_seen, "the outage was %s and Fable was %s" % ["seen" if offline_seen else "never seen", "seen" if fable_seen else "never seen"])
	check(ep.stats.done == ["patty", "green", "drift", "backlog", "scope"], "closed %s, not the burger and the four incidents in order" % str(ep.stats.done))
	check(("longer than zero seconds" in said) == (mode == "lose"), "Torque's signing line doesn't match what was done at the green board")
	check(ep.stage.qa_label.visible, "the QA label isn’t on the cabinet at the end")
	check(ep.stage.chaos_shown == 0, "the mess wasn’t cleaned up")
	if mode == "win":
		check(signs.has("? before") and signs.has("RAW after") and signs.has("COOKED after") and signs.size() == 3, "the patties' signs: %s" % str(signs.keys()))
		check(burger == ["look", "mark", "lines"], "Duff's burger took %s, not the three taps" % str(burger))
		check(swapped, "the printer never swapped the patties")
		check(met == ["torque", "claude", "blitzo", "vig", "draper"], "introduced: %s" % str(met))
		check(waves == ["green 1", "green 2", "drift 1", "backlog 1", "backlog 2", "scope 1"], "the waves came as %s" % str(waves))
		var shown := ["TOTAL FOXUP", "ALL CHECKS PASSED", "INCIDENT 1", "INCIDENT 2", "INCIDENT 3", "FINAL INCIDENT", "SHIPPED", "EPISODE COMPLETE"]
		check(cards == shown, "the cards came up as %s" % str(cards))
		for word in ["SKILL", "SHIP IT!", "SCAN", "GUARD"]:
			check(tips.has(word), "no tip ever said to tap " + word)
	if mode == "lose":
		check(lost.size() == 4 and ep.stats.mistakes == 4, "lost %s, and the book says %d" % [lost, ep.stats.mistakes])
		check(ep.stats.safe, "Safe Mode was taken and not kept")
	if mode == "resume":
		check(left == LEAVES.size(), "walked out only %d times" % left)
		check(waves == ["green 1", "green 2", "drift 1", "backlog 1", "backlog 2", "scope 1"] or waves.count("green 1") == 1 and waves.count("backlog 1") == 1, "a won wave was fought again: %s" % str(waves))
	done()
