extends Node
## Slop Wars: the campaign. One long run after the prologue episode: pick a lead, give the crew
## their roles, and take the fight to five pairs of the Full Automation, one arc each, with three
## studio days between arcs. This script is the running order and the screens; the rules live in
## state.gd and battle_core.gd, the words in story.gd, the 3D in arena.gd, the fights in battle_view.gd.
##
## Saves after every step (user://campaign_v1.cfg). `autoplay` plays itself start to credits with
## the autoplayer (tests/campaign_autoplay.gd), on the same screens a player taps through.

const D = preload("res://campaign/data.gd")
const UI = preload("res://campaign/ui.gd")
const State = preload("res://campaign/state.gd")
const Story = preload("res://campaign/story.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Auto = preload("res://campaign/autoplayer.gd")
const SOUNDS := ["tap", "good", "bad", "boom", "stamp", "whoosh", "down", "up", "print", "win", "lose", "scan", "creak"]
const MUSIC := {"theme": "res://episode/audio/theme.mp3", "field": "res://episode/audio/office_loop.ogg",
	"battle": "res://campaign/audio/battle_loop.ogg", "boss": "res://campaign/audio/boss_loop.ogg"}

signal tapped(id: String)

static var autoplay := false
static var auto_lead := "vig"
static var auto_speed := 8.0
static var progress: Array = []
static var demo_menus := false           # autoplay shows the command menu briefly (screenshots)
static var linger := 0.0                 # autoplay holds each screen this long (screenshots)
static var start_at := ""                # autoplay starts here: "field" (arc 1) or "days" (after arc 1)          # what autoplay has got through (the test reads it)

var state: State
var arena: Arena
var layer := CanvasLayer.new()
var screen := Control.new()
var music := AudioStreamPlayer.new()
var music_key := ""
var players: Array = []
var streams := {}
var prefs := {"sound": true, "reduce": false}
var skipping := false
var clock := 0.0

func _ready() -> void:
	arena = Arena.new()
	add_child(arena)
	add_child(layer)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	add_child(music)
	for n in SOUNDS:
		var s = load("res://episode/audio/%s.wav" % n)
		if s != null:
			streams[n] = s
	for k in 4:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	if autoplay:
		arena.base_speed = auto_speed
		Engine.time_scale = auto_speed
		prefs.sound = false
	_main.call_deferred()

func _process(delta: float) -> void:
	clock += delta
	if state != null:
		state.data.stats.play += delta / maxf(1.0, Engine.time_scale)

func W() -> float:
	return screen.size.x

func H() -> float:
	return screen.size.y

# ---------------------------------------------------------------- sound

func sfx(n: String, pitch := 1.0) -> void:
	if not prefs.sound or not streams.has(n):
		return
	for p in players:
		if not p.playing:
			p.stream = streams[n]
			p.pitch_scale = pitch
			p.volume_db = -6.0
			p.play()
			return

func play_music(key: String) -> void:
	if key == music_key:
		return
	music_key = key
	var s = load(MUSIC[key]) if ResourceLoader.exists(MUSIC[key]) else null
	if s == null:
		return
	if s is AudioStreamOggVorbis or s is AudioStreamMP3:
		s.loop = true
	music.stream = s
	music.volume_db = -10.0 if prefs.sound else -80.0
	music.play()

# ---------------------------------------------------------------- waiting for taps

## Waits for one of `ids` to be tapped. In autoplay, takes `auto_pick` (or the first) at once.
func wait_for(ids: Array, auto_pick := "") -> String:
	if autoplay:
		if linger > 0.0:
			await get_tree().create_timer(linger * Engine.time_scale).timeout
		await get_tree().process_frame
		return auto_pick if auto_pick != "" else ids[0]
	while true:
		var id: String = await tapped
		if id in ids:
			sfx("tap")
			return id
	return ""

func backdrop(alpha := 0.93) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.07, alpha)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(dim)

func tap_button(text: String, rect: Rect2, id: String, color := UI.GOLD, size := 28, enabled := true) -> Button:
	var b := UI.button(screen, text, rect, color, size, -0.18, enabled)
	b.pressed.connect(func(): tapped.emit(id))
	return b

## A card with a title, a body and buttons: [[id, label], ...]. Returns the id tapped.
func card(title: String, body: String, buttons: Array, auto_pick := "", tone := UI.GOLD) -> String:
	UI.clear(screen)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(dim)
	var h := 200.0 + buttons.size() * 78.0 + body.length() * 0.35
	var p := UI.panel(screen, Rect2(24, (H() - h) / 2, W() - 48, h), Color(0.07, 0.06, 0.09, 0.96), 0.0, tone)
	UI.label(p, title, Vector2(20, 18), 38, tone, UI.SLANT, W() - 88)
	UI.label(p, body, Vector2(20, 76), 21, UI.CREAM, UI.BODY, W() - 88)
	var ids := []
	for k in buttons.size():
		var b: Array = buttons[k]
		ids.append(b[0])
		var two_lines: bool = "\n" in b[1] or b[1].length() > 30
		var btn := tap_button(b[1], Rect2(44, (H() - h) / 2 + h - 24 - (buttons.size() - k) * 78, W() - 88, 64), b[0], tone if k == 0 else UI.DIM, 18 if two_lines else 26)
		if two_lines:
			btn.clip_text = false
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI.slide_in(btn, Vector2(0, 40), 0.22, k * 0.05)
	UI.pop_in(p, 0.22)
	var id := await wait_for(ids, auto_pick)
	UI.clear(screen)
	return id

# ---------------------------------------------------------------- the running order

func _main() -> void:
	play_music("theme")
	arena.dress(Color("#1b1626"), UI.GOLD, "studio")
	var loaded := State.load_run()
	if autoplay:
		State.erase()
		loaded = {}
		state = State.new(State.fresh(auto_lead, "normal"))
		if start_at in ["field", "days"]:
			state.start_arc(0)
			state.data.step = start_at
			if start_at == "days":
				state.data.cash = 400
				state.start_days()
	else:
		while state == null:
			await _title(loaded)
	while true:
		state.save()
		progress.append(state.data.step + ":%d" % state.data.arc)
		match state.data.step:
			"intro":
				await story(Story.CAMP_INTRO)
				state.data.step = "roles"
			"roles":
				await roles_screen("Give everyone a job. The lead is marked (lead). The Harness stays off the front line and runs the hooks.")
				state.data.step = "tutorial"
			"tutorial":
				await story(Story.TUTORIAL_PRE)
				state.data.field = {"hooks": {"lint": true, "guard": true, "budget": true}}
				if not await fight([["tick", 1], ["flaky", 1]], 11, false, "battle"):
					return
				await story(Story.TUTORIAL_POST)
				state.start_arc(0)
				state.data.step = "arc_intro"
			"arc_intro":
				_dress_arc()
				await arc_title()
				await story(Story.ARC[state.data.arc].intro)
				state.data.step = "field"
			"field":
				if not await field():
					return
				state.data.step = "arc_outro"
			"arc_outro":
				await story(Story.ARC[state.data.arc].outro)
				if state.data.arc < D.ARCS.size() - 1:
					state.start_days()
					state.data.step = "days"
				else:
					state.data.step = "finale"
			"days":
				await days()
				state.start_arc(state.data.arc + 1)
				state.data.step = "arc_intro"
			"finale":
				arena.dress(Color("#1b1626"), UI.GOLD, "studio")
				play_music("theme")
				await story(Story.FINALE)
				await credits()
				state.data.step = "done"
			"done":
				state.save()
				progress.append("done")
				if autoplay:
					return
				await card("CAMPAIGN COMPLETE", "The loop stays open.\nBattles: %d · Losses: %d · SHIP ITs: %d · Baton passes: %d · Dual techs: %d" % [
					state.data.stats.battles, state.data.stats.losses, state.data.stats.all_outs, state.data.stats.batons, state.data.stats.duals],
					[["title", "Title screen"]])
				get_tree().reload_current_scene()
				return

func _title(loaded: Dictionary) -> void:
	UI.clear(screen)
	arena.hide_foxes()
	var spots := [Vector3(-2.4, 0, 0.6), Vector3(-1.2, 0, 1.1), Vector3(0, 0, 1.3), Vector3(1.2, 0, 1.1), Vector3(2.4, 0, 0.6)]
	for k in D.FOXES.size():
		arena.add_fox(D.FOXES[k], spots[k], 0.0)
		arena.pose(D.FOXES[k], ["cross", "hero", "scan", "think", "steeple"][k])
	arena.frame(Vector3(0, 1.6, 6.5), Vector3(0, 1.2, 0), 0.0, 48)
	UI.label(screen, "SLOP WARS", Vector2(0, 70), 72, UI.GOLD, UI.SLANT, W(), HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(screen, "THE FULL AUTOMATION", Vector2(0, 160), 30, UI.CREAM, UI.SLANT, W(), HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(screen, "A campaign in five arcs · placeholder art build", Vector2(0, 204), 18, UI.DIM, UI.BODY, W(), HORIZONTAL_ALIGNMENT_CENTER)
	var y := H() - 330
	var ids := ["new", "prologue"]
	if not loaded.is_empty():
		tap_button("CONTINUE", Rect2(60, y, W() - 120, 64), "continue", UI.GOLD, 30)
		y += 78
		ids.append("continue")
	tap_button("NEW CAMPAIGN", Rect2(60, y, W() - 120, 64), "new", UI.CREAM if not loaded.is_empty() else UI.GOLD, 30)
	tap_button("PROLOGUE: THE MORNING", Rect2(60, y + 78, W() - 120, 64), "prologue", UI.DIM, 24)
	var id := await wait_for(ids)
	match id:
		"continue":
			state = State.new(loaded)
		"prologue":
			get_tree().change_scene_to_file("res://episode/episode.tscn")
			await get_tree().create_timer(10.0).timeout
		"new":
			if not loaded.is_empty():
				if await card("START OVER?", "This erases the campaign save.", [["yes", "Erase and start"], ["no", "Keep it"]], "", UI.RED) != "yes":
					return
			var diff := await card("DIFFICULTY", "Safe Mode: for the story.\nNormal: read the weakness chart and it rewards you.\nCrunch: every wasted turn hurts.\nYou can drop to Safe Mode after any loss.",
				[["normal", "Normal"], ["safe", "Safe Mode"], ["hard", "Crunch"]])
			var lead := await lead_screen()
			state = State.new(State.fresh(lead, diff))

func lead_screen() -> String:
	UI.clear(screen)
	backdrop()
	UI.label(screen, "WHO LEADS?", Vector2(24, 24), 46, UI.GOLD, UI.SLANT)
	UI.label(screen, "Every fox can lead. The lead is always on the front line and says the lines that matter.", Vector2(24, 84), 19, UI.CREAM, UI.BODY, W() - 48)
	var h := (H() - 170) / 5.0
	for k in D.FOXES.size():
		var id: String = D.FOXES[k]
		var f: Dictionary = D.FOX[id]
		var y := 150 + k * h
		var b := tap_button("", Rect2(16, y, W() - 32, h - 10), id, Color(f.color, 0.85), 20, true)
		UI.portrait(b, id, Rect2(10, 8, h - 26, h - 26))
		UI.label(b, f.name + " · " + f.title, Vector2(h, 6), 26, UI.INK, UI.SLANT, W() - h - 60)
		# Strong and weak on their own lines: on one line the mono text wrapped under the blurb
		# and the two overlapped on a phone (Duff, Dec 18).
		UI.label(b, "Strong: %s\nWeak to: %s" % [D.TYPE_NAMES[f.native], D.TYPE_NAMES[f.weak]], Vector2(h, 40), 16, UI.INK, UI.MONO, W() - h - 60)
		UI.label(b, f.blurb, Vector2(h, 86), 15, UI.INK, UI.BODY, W() - h - 60)
		# Dark text on a light card: no dark outline on any of it, or the small lines smear (Duff, Dec 18).
		for c in b.get_children():
			if c is Label:
				c.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
		UI.slide_in(b, Vector2(W(), 0), 0.25, k * 0.05)
	var id := await wait_for(D.FOXES, auto_lead)
	return id

func arc_title() -> void:
	var a: Dictionary = D.ARCS[state.data.arc]
	UI.clear(screen)
	var p := UI.panel(screen, Rect2(-30, H() * 0.32, W() + 60, 210), Color(a.accent, 0.95), -0.3)
	UI.label(p, "ARC %d" % (state.data.arc + 1), Vector2(60, 14), 30, UI.INK, UI.SLANT)
	UI.label(p, a.title.to_upper(), Vector2(60, 54), 40, UI.INK, UI.SLANT, W() - 60)
	UI.label(p, "vs. " + a.pair_name + ": " + D.ENEMY[a.pair[0]].name + " & " + D.ENEMY[a.pair[1]].name, Vector2(60, 150), 22, UI.INK, UI.BODY, W() - 60)
	UI.slide_in(p, Vector2(-W(), 0), 0.3)
	sfx("boom", 0.8)
	await get_tree().create_timer(2.2 if not autoplay else 0.3).timeout
	UI.clear(screen)

func _dress_arc() -> void:
	var a: Dictionary = D.ARCS[state.data.arc]
	arena.dress(a.tint, a.accent, "field")

# ---------------------------------------------------------------- story

func _speaker(line: String) -> Array:
	var c := line.find(": ")
	if c < 0 or c > 28:
		return ["", line]
	var name := line.substr(0, c)
	var words := line.substr(c + 2)
	if name == "Lead":
		return [state.data.lead, words]
	for id in D.FOXES:
		if D.FOX[id].name == name:
			return [id, words]
	for id in D.ENEMY:
		if D.ENEMY[id].name == name:
			return [id, words]
	if name == "Duff":
		return ["duff", words]
	if name == "Both":
		return ["crew", words]
	return ["", line]

func story(steps: Array) -> void:
	skipping = false
	play_music("field" if state.data.step != "days" else "theme")
	var on_stage := []
	_stage_cast(["lead", "vig", "torque", "claude"], [])
	arena.frame(Vector3(0.3, 2.4, 7.0), Vector3(0.3, 1.2, 0), 0.6, 48)
	for s in steps:
		if skipping:
			break
		if s is Dictionary:
			if s.has("cast"):
				on_stage = s.cast
				_stage_cast(s.cast, null)
			if s.has("foes"):
				_stage_cast(null, s.foes)
			if s.has("pose"):
				var who: String = s.pose[0]
				if who == "crew":
					for id in D.FOXES:
						arena.pose(id, s.pose[1], "happy")
				else:
					arena.pose(state.data.lead if who == "lead" else who, s.pose[1])
			if s.has("sfx"):
				sfx(s.sfx)
				if s.sfx == "boom":
					arena.shake = 0.9
			if s.get("shot", "") == "wide":
				arena.frame(Vector3(0.3, 2.4, 7.0), Vector3(0.3, 1.2, 0), 0.6, 48)
			continue
		var line: String = (s as String).replace("{lead}", D.FOX[state.data.lead].name)
		var sp := _speaker(line)
		await _say(sp[0], sp[1])
	UI.clear(screen)

## Who stands where in a scene: the crew on the left, turned toward the right; foes on the right.
func _stage_cast(cast, foes) -> void:
	if cast != null:
		var ids := []
		for c in cast:
			var id: String = state.data.lead if c == "lead" else c
			if not id in ids:
				ids.append(id)
		arena.hide_foxes()
		for k in ids.size():
			var x := -2.6 + k * 0.95
			arena.add_fox(ids[k], Vector3(x, 0, 0.9 + absf(k - 2) * -0.25), 0.75)
			arena.pose(ids[k], "")
	if foes != null:
		arena.clear_enemies()
		for k in foes.size():
			arena.add_enemy("s%d" % k, foes[k], Vector3(2.2 + k * 1.4, 0, -0.4 - k * 0.6), -1.0)

## A gesture that fits the line instead of one picked by its length: a question shrugs or thinks,
## a shout points, a plain line keeps the hands mostly down (the arms-out "present" read as stiff).
func _gesture_for(words: String) -> String:
	var w := words.strip_edges()
	if w.ends_with("?"):
		return ["shrug", "think"][w.length() % 2]
	if w.ends_with("!"):
		return ["point", "hero"][w.length() % 2]
	if w.begins_with("\"") or "letter" in w.to_lower():
		return "hold_out"
	return ["", "think", "", "point", "cross"][w.length() % 5]

## A mood for the line, so ears, head and (on rigs that have them) brows react. The approved fox
## rigs have no face bones, so on them this moves the ears and head only.
func _mood_for(words: String) -> String:
	var w := words.to_lower()
	if w.ends_with("?") or "panic" in w or "worse" in w or "blind" in w:
		return "worried"
	if w.ends_with("!") or "we go" in w or "get them" in w:
		return "angry"
	if "record" in w or "criminal" in w or "nobody" in w:
		return "smug"
	if "thank" in w or "nice" in w or "good" in w:
		return "happy"
	return "calm"   # not in Acting.MOODS: clears the last line's mood instead of keeping it

func _say(who: String, words: String) -> void:
	UI.clear(screen)
	var key := ""
	if arena.actors.has(who) and arena.actors[who].root.visible:
		key = who
	else:
		for k in arena.actors:
			if arena.actors[k].get("id", "") == who and arena.actors[k].root.visible:
				key = k
	if key != "":
		if arena.actors[key].kind == "fox":
			arena.shot_face(key, 0.45)
			arena.talk(key, clampf(words.length() * 0.05, 0.8, 3.5))
			arena.pose(key, _gesture_for(words), _mood_for(words))
		else:
			arena.shot_enemy(key, 0.45)
			arena.hop(key)
	var lay: Dictionary = UI.say_layout(words, W(), H())
	var box: Rect2 = lay.box
	var p := UI.panel(screen, box, Color(0.06, 0.05, 0.08, 0.94), 0.0, UI.color_of(who) if who != "" else UI.DIM)
	if who != "" and who != "crew":
		UI.portrait(p, who, Rect2(14, -64, 110, 110), _mood_for(words))
		UI.label(p, UI.name_of(who), Vector2(136, -44), 30, UI.color_of(who), UI.SLANT)
	elif who == "crew":
		UI.label(p, "Everyone", Vector2(20, -44), 30, UI.GOLD, UI.SLANT)
	var text: Rect2 = lay.text
	var l := UI.label(p, words, text.position - box.position, UI.SAY_SIZE, UI.CREAM if who != "" else UI.GOLD, UI.BODY, text.size.x)
	l.visible_ratio = 0.0
	var t := l.create_tween()
	t.tween_property(l, "visible_ratio", 1.0, minf(1.4, words.length() * 0.018))
	var skip_rect: Rect2 = lay.skip
	var next := tap_button("", Rect2(0, 0, W(), skip_rect.position.y - 4), "next", Color(0, 0, 0, 0.0), 10)
	next.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	next.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	next.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	next.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	next.z_index = -1
	tap_button("SKIP", skip_rect, "skip", UI.DIM, 22)
	UI.slide_in(p, Vector2(0, 40), 0.18)
	if autoplay:
		await get_tree().create_timer(maxf(0.05, linger * Engine.time_scale)).timeout
		return
	var id := await wait_for(["next", "skip"])
	if id == "next" and l.visible_ratio < 1.0:
		t.kill()
		l.visible_ratio = 1.0
		id = await wait_for(["next", "skip"])
	if id == "skip":
		skipping = true

# ---------------------------------------------------------------- roles

func roles_screen(note: String) -> void:
	while true:
		UI.clear(screen)
		backdrop()
		UI.label(screen, "ROLES", Vector2(24, 20), 46, UI.GOLD, UI.SLANT)
		UI.label(screen, note, Vector2(24, 80), 18, UI.CREAM, UI.BODY, W() - 48)
		var h := (H() - 300) / 5.0
		var ids := ["done"]
		for k in D.ROLES.size():
			var r: String = D.ROLES[k]
			var role: Dictionary = D.ROLE[r]
			var who: String = state.data.roles[r]
			var y := 150 + k * h
			var b := tap_button("", Rect2(16, y, W() - 32, h - 10), "role:" + r, Color(role.color, 0.25), 18)
			UI.portrait(b, who, Rect2(10, 8, h - 28, h - 28))
			UI.label(b, role.name.to_upper() + " · " + D.FOX[who].name + " Lv %d" % state.data.foxes[who].lv, Vector2(h, 4), 19, role.color, UI.SLANT, W() - h - 50)
			UI.label(b, role.text, Vector2(h, 34), 14, UI.CREAM, UI.BODY, W() - h - 50)
			var kit := []
			for s in state.kit(who, r):
				kit.append(D.SKILL[s].name)
			# "Lead" sits with the skills: in the header it pushed "Lv" onto a second line (Duff, Dec 18).
			UI.label(b, ("LEAD · " if who == state.data.lead else "") + ", ".join(kit), Vector2(h, h - 40), 13, UI.GOLD if who == state.data.lead else UI.DIM, UI.BODY, W() - h - 50)
			ids.append("role:" + r)
		tap_button("DONE", Rect2(60, H() - 100, W() - 120, 70), "done", UI.GOLD, 30)
		var id := await wait_for(ids, "done")
		if id == "done":
			return
		var r := id.trim_prefix("role:")
		var who := await _pick_fox("Who takes %s?" % D.ROLE[r].name, D.FOXES, state.data.roles[r])
		if who == state.data.lead and r == "harness":
			await card("THE LEAD FIGHTS", "%s is leading this run and stays on the front line." % D.FOX[who].name, [["ok", "OK"]])
			continue
		state.assign(r, who)
		state.save()

func _pick_fox(title: String, pool: Array, auto_pick: String) -> String:
	UI.clear(screen)
	backdrop()
	UI.label(screen, title, Vector2(24, 30), 34, UI.GOLD, UI.SLANT, W() - 48)
	var h := minf(140.0, (H() - 200) / pool.size())
	var ids := []
	for k in pool.size():
		var id: String = pool[k]
		var b := tap_button("", Rect2(16, 110 + k * h, W() - 32, h - 10), id, Color(D.FOX[id].color, 0.8), 20)
		UI.portrait(b, id, Rect2(8, 6, h - 22, h - 22))
		UI.label(b, "%s  Lv %d  ·  %s" % [D.FOX[id].name, state.data.foxes[id].lv, D.ROLE.get(state.role_of(id), {"name": "-"}).name], Vector2(h, 10), 24, UI.INK, UI.SLANT, W() - h - 50)
		UI.label(b, "HP %d/%d  SP %d/%d" % [state.hp_of(id), state.stats_of(id).mhp, state.sp_of(id), state.stats_of(id).msp], Vector2(h, 46), 16, UI.INK, UI.MONO)
		ids.append(id)
		UI.slide_in(b, Vector2(W(), 0), 0.2, k * 0.04)
	return await wait_for(ids, auto_pick)

# ---------------------------------------------------------------- fights

## Plays a fight on the arena. On a loss: retry, drop to Safe Mode, or change the lineup. Returns
## false only if the player quits to the title.
func fight(foes: Array, seed: int, ambush: bool, kind: String) -> bool:
	var snap := state.snapshot()
	var tries := 0
	while true:
		play_music("boss" if kind in ["mid", "boss"] else "battle")
		UI.clear(screen)
		var b := state.new_battle(foes, seed + tries * 31, ambush)
		var view := BattleView.new()
		view.core = b
		view.arena = arena
		view.game = self
		view.auto = autoplay
		view.show_menus = demo_menus
		view.lead = state.data.lead
		screen.add_child(view)
		var won: bool = await view.run()
		view.queue_free()
		if won:
			var res := state.finish_battle(b)
			await results(res)
			play_music("field")
			return true
		tries += 1
		state.data = snap.duplicate(true)
		state.data.stats.losses += 1
		state.data.stats.retries += 1
		snap = state.snapshot()
		if autoplay:
			if tries >= 3 and state.data.difficulty != "safe":
				state.data.difficulty = "safe"
				progress.append("dropped to safe")
			if tries > 8:
				progress.append("stuck")
				return false
			continue
		var line: String = Story.LOSS_LINES[tries % Story.LOSS_LINES.size()]
		var opts := [["retry", "Retry the fight"], ["lineup", "Change the lineup, then retry"]]
		if state.data.difficulty != "safe":
			opts.append(["safe", "Switch to Safe Mode and retry"])
		opts.append(["title", "Save and quit to title"])
		var id := await card("THE CREW IS DOWN", line + "\n\nEverything is as it was before the fight.", opts, "", UI.RED)
		match id:
			"lineup":
				await roles_screen("Line up for this fight. Look at what they're weak to, and what they hit you with.")
				snap = state.snapshot()
			"safe":
				state.data.difficulty = "safe"
				snap = state.snapshot()
			"title":
				state.save()
				get_tree().reload_current_scene()
				return false
	return false

func results(res: Dictionary) -> void:
	var lines := ["+%d XP each   ·   +%d budget" % [res.xp, res.cash]]
	for id in res.news:
		var n: Dictionary = res.news[id]
		var txt: String = "%s reaches Lv %d" % [D.FOX[id].name, state.data.foxes[id].lv] if n.levels > 0 else D.FOX[id].name
		if not n.learned.is_empty():
			var names := []
			for s in n.learned:
				names.append(D.SKILL[s].name)
			txt += " · learns " + ", ".join(names)
		lines.append(txt)
	if autoplay:
		await get_tree().process_frame
	else:
		await card("CLEAR", "\n".join(lines), [["ok", "Continue"]])
	for r in res.get("rank_up", []):
		await bond_scene(r[0], r[1], r[2])

func bond_scene(a: String, b: String, rank: int) -> void:
	var key := "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]
	var lines: Array = Story.BONDS.get(key, [])
	if rank < 1 or rank > lines.size():
		return
	var title := "BOND RANK %d · %s & %s" % [rank, D.FOX[a].name, D.FOX[b].name]
	var dual: Dictionary = D.DUAL.get(key, {})
	sfx("good")
	UI.clear(screen)
	var p := UI.panel(screen, Rect2(-20, H() * 0.18, W() + 40, 120), Color("#ff9a3a", 0.95), -0.25)
	UI.label(p, title, Vector2(40, 30), 28, UI.INK, UI.SLANT, W() - 40)
	UI.slide_in(p, Vector2(-W(), 0), 0.25)
	await get_tree().create_timer(1.0 if not autoplay else 0.05).timeout
	_stage_cast([a, b], [])
	for line in lines[rank - 1]:
		var sp := _speaker(line)
		await _say(sp[0], sp[1])
	if not dual.is_empty() and rank == dual.rank:
		await card("DUAL TECH UNLOCKED", "%s\n%s and %s can fight together when both are on the front line.\n\"%s\"" % [dual.name, D.FOX[a].name, D.FOX[b].name, dual.line], [["ok", "Nice"]])
	elif not dual.is_empty() and rank == D.BOND_MAX:
		await card("DUAL TECH MAXED", "%s now hits 40%% harder." % dual.name, [["ok", "Nice"]])

# ---------------------------------------------------------------- the field

func field() -> bool:
	_dress_arc()
	while true:
		var f: Dictionary = state.data.field
		var n := state.here()
		if not n.id in f.get("done", []):
			var ok := await resolve(n)
			if not ok:
				return false
			f = state.data.field
			if n.kind == "boss":
				return true
			if not f.has("done"):
				f["done"] = []
			f.done.append(n.id)
			if n.kind in ["stairs", "mid"]:
				if n.kind == "stairs":
					var lines: Array = Story.ARC[state.data.arc].floor
					await story([lines[state.data.field.floor % lines.size()]])
				state.next_floor()
				state.data.field["done"] = [0]
			state.save()
			continue
		var pick := await map_screen()
		if pick < 0:
			return false
		state.move_to(pick)
		state.save()
	return true

## What a node does when the crew steps onto it.
func resolve(n: Dictionary) -> bool:
	var arc: Dictionary = D.ARCS[state.data.arc]
	match n.kind:
		"battle":
			return await fight(state.node_foes(n), n.seed + state.data.arc * 1000, n.seed % 3 == 0, "battle")
		"hook":
			var h := state.hook_at_floor()
			await card(D.HOOKS[h].name.to_upper(), "The cut end of the %s. Something's guarding it.\n%s" % [D.HOOKS[h].name, D.HOOKS[h].text], [["go", "Fight for it"]])
			if not await fight(state.node_foes(n), n.seed + state.data.arc * 1000, false, "battle"):
				return false
			state.restore_hook(h)
			sfx("up")
			await story([Story.ARC[state.data.arc].hook])
			await card("HOOK RESTORED", "%s is live again for the rest of this arc, while someone is on the Harness." % D.HOOKS[h].name, [["ok", "Good"]], "", UI.CYAN)
		"mid", "boss":
			var pre: Array = Story.ARC[state.data.arc]["mid_pre" if n.kind == "mid" else "boss_pre"]
			await story([{"cast": ["lead", state.data.roles.orchestrator, state.data.roles.reviewer, state.data.roles.builder]}] + pre)
			var bench := state.suggest_bench(state.node_foes(n))
			var choice := await card("BEFORE THE FIGHT", "%s\nTorque's read: %s would be safest on the Harness for this one." % [_threat_note(state.node_foes(n)), D.FOX[bench].name],
				[["go", "Go"], ["lineup", "Change the lineup"], ["suggest", "Bench %s and go" % D.FOX[bench].name]], "suggest")
			if choice == "lineup":
				await roles_screen("Line up for the fight.")
			elif choice == "suggest" and bench != state.data.lead:
				state.bench(bench)
			if not await fight(state.node_foes(n), n.seed + state.data.arc * 1000 + 7, false, n.kind):
				return false
			var post: Array = Story.ARC[state.data.arc]["mid_post" if n.kind == "mid" else "boss_post"]
			await story(post)
		"rest":
			state.rest()
			sfx("up")
			await card("SAFE ROOM", "The crew gets their breath back. HP and SP restored. Progress saved.", [["ok", "Move on"], ["roles", "Change the lineup"]])
			if autoplay:
				pass
		"cache":
			var r := state.cache_reward(n)
			sfx("good")
			await card("SUPPLY CACHE", "+%d budget and a %s." % [r.cash, D.ITEM[r.item].name], [["ok", "Take it"]])
		"event":
			var lines: Array = Story.EVENTS[state.data.arc]
			var line: String = lines[n.seed % lines.size()]
			var pairs: Array = state.data.bonds.keys()
			var pair: PackedStringArray = pairs[n.seed % pairs.size()].split("|")
			var up := state.add_bond(pair[0], pair[1], 1)
			await card("ON THE WAY", line, [["ok", "Keep going"]])
			if up > 0:
				await bond_scene(pair[0], pair[1], up)
		"stairs", "start":
			pass
	return true

func _threat_note(foes: Array) -> String:
	var weak := {}
	var hits := {}
	for f in foes:
		var e: Dictionary = D.ENEMY[f[0]]
		var known: Dictionary = state.data.known.get(f[0], {})
		for t in e.aff:
			if e.aff[t] == "weak" and known.has(t):
				weak[D.TYPE_NAMES[t]] = true
		for m in e.moves:
			var ty: String = D.SKILL[m[0]].get("type", "none")
			if ty != "none":
				hits[D.TYPE_NAMES[ty]] = true
	var w := "Known weak spots: " + (", ".join(weak.keys()) if not weak.is_empty() else "none yet (scan them)")
	return w + "\nThey hit with: " + ", ".join(hits.keys())

## The floor map: tap where to go next. Returns the node id, or -1 to quit to the title.
func map_screen() -> int:
	UI.clear(screen)
	var f: Dictionary = state.data.field
	var map: Dictionary = f.map
	var arc: Dictionary = D.ARCS[state.data.arc]
	# The crew stands around in the field behind the map, alive.
	arena.hide_foxes()
	for k in 4:
		var id: String = state.data.roles[D.FRONT[k]]
		arena.add_fox(id, Arena.PARTY_SPOTS[k] + Vector3(0, 0, -2.0), 0.0)
	arena.frame(Vector3(sin(clock * 0.1) * 2.0, 2.2, 4.4), Vector3(0, 1.0, 0.2), 0.8, 52)
	var shade := ColorRect.new()
	shade.color = Color(arc.tint.darkened(0.5), 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)
	UI.label(screen, "%s · FLOOR %d/4" % [arc.title.to_upper(), f.floor + 1], Vector2(16, 12), 24, arc.accent, UI.SLANT, W() - 32)
	var hooks := []
	for h in f.hooks:
		hooks.append(D.HOOKS[h].name + (" on" if f.hooks[h] else " CUT"))
	UI.label(screen, "   ".join(hooks), Vector2(16, 48), 15, UI.CYAN, UI.BODY, W() - 32)
	var cy := 74.0
	for k in 4:
		var id: String = state.data.roles[D.FRONT[k]]
		var x := 16 + k * (W() - 32) / 4.0
		UI.label(screen, D.FOX[id].name, Vector2(x, cy), 14, D.FOX[id].color, UI.MONO)
		UI.bar(screen, Rect2(x, cy + 20, (W() - 32) / 4.0 - 10, 6), float(state.hp_of(id)) / state.stats_of(id).mhp, UI.GREEN)
		UI.bar(screen, Rect2(x, cy + 28, (W() - 32) / 4.0 - 10, 4), float(state.sp_of(id)) / state.stats_of(id).msp, Color("#5fb3ff"))
	UI.label(screen, "Budget %d" % state.data.cash, Vector2(16, cy + 36), 15, UI.GOLD, UI.MONO)
	# The map: rows from the bottom (start) to the top (stairs, the mid-boss, the pair).
	var top_y := 150.0
	var bottom_y := H() - 120.0
	var rows: int = map.rows
	var pos := {}
	for n in map.nodes:
		var px: float = 70 + n.x * (W() - 140)
		var py: float = bottom_y - n.row * (bottom_y - top_y) / maxf(1, rows - 1)
		pos[n.id] = Vector2(px, py)
	var lines := Control.new()
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(lines)
	var visited: Array = f.visited
	for n in map.nodes:
		for l in n.links:
			var line := Line2D.new()
			line.points = [pos[n.id], pos[l]]
			line.width = 5 if (n.id == f.at) else 3
			line.default_color = Color(arc.accent, 0.9) if n.id == f.at else Color(1, 1, 1, 0.18)
			lines.add_child(line)
	var nexts: Array = state.next_nodes()
	var ids := ["menu"]
	for n in map.nodes:
		var p: Vector2 = pos[n.id]
		var icon: String = {"start": "o", "battle": "VS", "hook": "H", "rest": "Zz", "cache": "$", "event": "?", "stairs": "v", "mid": "!!", "boss": "!!!"}[n.kind]
		var col: Color = {"battle": UI.CREAM, "hook": UI.CYAN, "rest": UI.GREEN, "cache": UI.GOLD, "event": Color("#c58cff"), "stairs": UI.DIM, "mid": UI.RED, "boss": UI.RED, "start": UI.DIM}[n.kind]
		var can: bool = n.id in nexts
		var here: bool = n.id == f.at
		var sz := 74.0 if n.kind in ["mid", "boss"] else 62.0
		if can:
			var b := tap_button(icon, Rect2(p - Vector2(sz, sz) / 2, Vector2(sz, sz)), "n%d" % n.id, col, 30, true)
			b.add_theme_stylebox_override("normal", UI.style(col, 0.0, UI.CREAM, int(sz / 2)))
			UI.pop_in(b, 0.25)
			var t := b.create_tween().set_loops()
			t.tween_property(b, "scale", Vector2(1.08, 1.08), 0.5).set_trans(Tween.TRANS_SINE)
			t.tween_property(b, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
			ids.append("n%d" % n.id)
			UI.label(screen, n.kind.capitalize() if n.kind != "mid" else "Mid-boss", p + Vector2(-60, sz / 2), 14, col, UI.BODY, 120, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			var dot := UI.panel(screen, Rect2(p - Vector2(sz, sz) / 2.6, Vector2(sz, sz) / 1.3), Color(col, 0.55 if n.id in visited else 0.22), 0.0, UI.GOLD if here else Color(0, 0, 0, 0))
			dot.add_theme_stylebox_override("panel", UI.style(Color(col, 0.55 if n.id in visited else 0.22), 0.0, UI.GOLD if here else Color(0, 0, 0, 0), int(sz / 2.6)))
			UI.label(screen, icon, p - Vector2(20, 18), 26, Color(UI.INK, 0.8), UI.BODY, 40, HORIZONTAL_ALIGNMENT_CENTER)
	tap_button("MENU", Rect2(16, H() - 84, 150, 64), "menu", UI.DIM, 24)
	UI.label(screen, "Tap a glowing node", Vector2(180, H() - 64), 18, UI.DIM, UI.BODY)
	var auto_pick := "n%d" % _auto_next()
	var id := await wait_for(ids, auto_pick)
	if id == "menu":
		var m := await card("MENU", "Field: %s\nLv %d crew · Budget %d" % [arc.field, state.data.foxes[state.data.lead].lv, state.data.cash],
			[["back", "Back to the map"], ["roles", "Roles and lineup"], ["items", "Items"], ["title", "Save and quit to title"]])
		match m:
			"roles":
				await roles_screen("Change the lineup. Changes stick until you change them back.")
			"items":
				await _items_screen()
			"title":
				state.save()
				get_tree().reload_current_scene()
				return -1
		return await map_screen()
	return int(id.trim_prefix("n"))

func _auto_next() -> int:
	var opts: Array = state.next_nodes()
	var hp := 0.0
	for id in D.FOXES:
		hp += float(state.hp_of(id)) / state.stats_of(id).mhp
	hp /= D.FOXES.size()
	var pref := ["hook", "rest", "battle", "cache", "event", "stairs", "mid", "boss"] if hp >= 0.6 else ["rest", "cache", "event", "hook", "battle", "stairs", "mid", "boss"]
	for k in pref:
		for i in opts:
			if state.node(i).kind == k:
				return i
	return opts[0] if not opts.is_empty() else 0

func _items_screen() -> void:
	while true:
		var opts := []
		for it in state.data.items:
			if state.data.items[it] > 0 and D.ITEM[it].kind in ["heal", "sp"]:
				opts.append([it, "%s ×%d · %s" % [D.ITEM[it].name, state.data.items[it], D.ITEM[it].text]])
		opts.append(["back", "Back"])
		var it := await card("ITEMS", "Use one outside a fight.", opts, "back")
		if it == "back":
			return
		var who := await _pick_fox("On whom?", D.FOXES, D.FOXES[0])
		state.data.items[it] -= 1
		var st := state.stats_of(who)
		if D.ITEM[it].kind == "heal":
			var targets: Array = D.FOXES if D.ITEM[it].target == "allies" else [who]
			for t in targets:
				state.data.foxes[t].hp = mini(state.stats_of(t).mhp, state.hp_of(t) + int(state.stats_of(t).mhp * D.ITEM[it].heal))
		else:
			state.data.foxes[who].sp = mini(st.msp, state.sp_of(who) + D.ITEM[it].sp)
		sfx("good")

# ---------------------------------------------------------------- studio days

func days() -> void:
	arena.dress(Color("#1b1626"), UI.GOLD, "studio")
	play_music("theme")
	await story(Story.DAYS_INTRO[mini(state.data.arc, Story.DAYS_INTRO.size() - 1)])
	var k := 0
	while not state.days_done():
		k += 1
		var act := await _day_menu()
		var a: Dictionary = D.ACTIVITY[act]
		var args := {}
		match a.pick:
			"pair":
				var x := await _pick_fox("%s: first fox" % a.name, D.FOXES, D.FOXES[k % 5])
				var rest := D.FOXES.filter(func(i): return i != x)
				var y := await _pick_fox("%s with %s and..." % [a.name, D.FOX[x].name], rest, rest[(k * 2) % rest.size()])
				args = {"a": x, "b": y}
			"one":
				var lowest := D.FOXES[0]
				for i in D.FOXES:
					if state.data.foxes[i].lv < state.data.foxes[lowest].lv:
						lowest = i
				args = {"a": await _pick_fox("Who trains?", D.FOXES, lowest)}
			"base":
				var room := await _base_screen()
				if room == "":
					continue
				args = {"room": room}
			"shop":
				var buy := await _shop_screen()
				if buy == "":
					continue
				args = {"buy": buy}
		var res := state.do_activity(act, args)
		if res.spar:
			if not await fight(state.spar_foes(), 900 + state.data.arc * 10 + state.data.day, false, "battle"):
				return
			arena.dress(Color("#1b1626"), UI.GOLD, "studio")
			play_music("theme")
			state._advance_slot()
		elif not res.lines.is_empty():
			sfx("good")
			if act in ["lunch", "arcade", "review_session"]:
				await _hangout(args.a, args.b, act)
			await card(a.name.to_upper(), "\n".join(res.lines), [["ok", "OK"]])
		for r in res.rank_up:
			await bond_scene(r[0], r[1], r[2])
		state.save()

func _day_menu() -> String:
	UI.clear(screen)
	arena.hide_foxes()
	for k in D.FOXES.size():
		arena.add_fox(D.FOXES[k], Vector3(-2.4 + k * 1.2, 0, -2.6 + absf(k - 2) * 0.3), 0.0)
		arena.pose(D.FOXES[k], ["type", "shrug", "scan", "think", "steeple"][(k + state.data.day + state.data.slot) % 5])
	arena.frame(Vector3(0, 2.0, 3.6), Vector3(0, 1.0, -2.6), 0.7, 55)
	var day: int = state.data.day + 1
	backdrop(0.5)
	UI.panel(screen, Rect2(-10, 10, W() + 20, 120), Color(0.06, 0.05, 0.08, 0.9), -0.15)
	UI.label(screen, "STUDIO DAY %d of %d · %s" % [day, D.DAYS_BETWEEN, D.SLOTS[state.data.slot].to_upper()], Vector2(20, 18), 28, UI.GOLD, UI.SLANT, W() - 40)
	UI.label(screen, "Budget %d · %d slots left before %s%s" % [state.data.cash, state.days_left(), D.ARCS[state.data.arc + 1].title, "\nThe crew is TIRED (-20% HP next arc). Rest clears it." if state.data.tired else ""], Vector2(20, 60), 17, UI.CREAM, UI.BODY, W() - 40)
	var acts := ["lunch", "review_session", "arcade", "train", "build_base", "shop", "spar", "crunch", "rest"]
	var ids := []
	var y := 150.0
	var h := minf(84.0, (H() - 170) / acts.size())
	for act in acts:
		var a: Dictionary = D.ACTIVITY[act]
		var ok := state.can_do(act)
		var b := tap_button("", Rect2(16, y, W() - 32, h - 8), act, UI.GOLD if ok else UI.DIM, 20, ok)
		UI.label(b, a.name.to_upper() + ("  (free)" if a.get("free", false) else ""), Vector2(16, 2), 24, UI.INK if ok else UI.DIM, UI.SLANT)
		UI.label(b, a.text, Vector2(16, 32), 17, UI.INK if ok else UI.DIM, UI.BODY, W() - 70)
		if ok:
			ids.append(act)
		y += h
	return await wait_for(ids, _auto_day())

func _auto_day() -> String:
	for room in ["lab", "server", "kitchen", "dock", "wall"]:
		if state.can_upgrade(room) and state.data.cash > D.BASE[room].costs[state.data.base.get(room, 0)] + 80:
			return "build_base"
	if state.data.tired and state.days_left() == 1:
		return "rest"
	if state.is_evening() and state.can_do("arcade"):
		return "arcade"
	return "lunch" if state.can_do("lunch") else "review_session"

func _hangout(a: String, b: String, act: String) -> void:
	_stage_cast([a, b], [])
	arena.pose(a, "present", "happy")
	arena.pose(b, "shrug", "happy")
	arena.frame(Vector3(-1.6, 1.8, 3.6), Vector3(-2.1, 1.2, 0.8), 0.6, 45)
	var lines := {"lunch": "%s and %s argue about whether a burrito is a sandwich. Nobody wins. Everybody eats.",
		"arcade": "%s beats %s at the claw machine. Rematch scheduled. Bond grows.",
		"review_session": "%s reads %s's diff line by line. They find two bugs and one good idea."}
	await _say("", lines[act] % [D.FOX[a].name, D.FOX[b].name])

func _base_screen() -> String:
	var opts := []
	for room in D.BASE:
		var lvl: int = state.data.base.get(room, 0)
		if lvl >= 3:
			opts.append(["max:" + room, "%s · MAX" % D.BASE[room].name])
		else:
			opts.append([room if state.can_upgrade(room) else "no:" + room, "%s Lv%d → %d · %d budget\n%s" % [D.BASE[room].name, lvl, lvl + 1, D.BASE[room].costs[lvl], D.BASE[room].text[lvl]]])
	opts.append(["back", "Back"])
	var auto := ""
	for room in ["lab", "server", "kitchen", "dock", "wall"]:
		if state.can_upgrade(room) and auto == "":
			auto = room
	var id := await card("UPGRADE THE STUDIO", "Budget %d. Upgrades last the whole campaign." % state.data.cash, opts, auto if auto != "" else "back")
	if id == "back" or id.begins_with("no:") or id.begins_with("max:"):
		return ""
	return id

func _shop_screen() -> String:
	var opts := []
	for it in D.ITEM:
		if state.data.cash >= D.ITEM[it].price:
			opts.append([it, "%s · %d budget (have %d)" % [D.ITEM[it].name, D.ITEM[it].price, state.data.items.get(it, 0)]])
	opts.append(["back", "Back"])
	var id := await card("SUPPLY RUN", "Budget %d." % state.data.cash, opts, "back")
	return "" if id == "back" else id

# ---------------------------------------------------------------- the end

func credits() -> void:
	UI.clear(screen)
	var y := H()
	var holder := Control.new()
	holder.size = Vector2(W(), 1600)
	screen.add_child(holder)
	for k in Story.CREDITS.size():
		UI.label(holder, Story.CREDITS[k], Vector2(30, k * 90), 30 if k == 0 else 22, UI.GOLD if k == 0 else UI.CREAM, UI.SLANT if k == 0 else UI.BODY, W() - 60, HORIZONTAL_ALIGNMENT_CENTER)
	holder.position.y = y
	var t := holder.create_tween()
	t.tween_property(holder, "position:y", -Story.CREDITS.size() * 90.0, 14.0 if not autoplay else 0.4)
	tap_button("SKIP", Rect2(W() - 150, H() - 84, 136, 64), "skip", UI.DIM, 22)
	if autoplay:
		await t.finished
		return
	var wait := func(): await t.finished; tapped.emit("skip")
	wait.call()
	await wait_for(["skip"])
