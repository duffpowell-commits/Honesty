extends Control
## Total Foxup, episode one: "We Come in Peace (Probably)". One morning in the studio. Duff asks for one burger
## for Wash, Rinse, Regret, his restaurant game, which opens today; the printer Claude never checked makes two,
## one raw (lunch(): three taps, nothing to lose). Then four incidents, each caused by how the last was closed:
## the build board that passes everything (False Green), the Drift Hydra with Claude's three-round outage and his return
## as Fable, the backlog that piled up meanwhile, the Scope Creep, and shipping the game with the burger in it. The
## incidents are fights on the campaign's own rules: between them they teach how it fights and introduce the crew. This
## script is the running order. What is fought is in fights.gd, how it goes on the screen in bout.gd, the room in
## stage.gd, the words and buttons in hud.gd; what it adds is who says what, when.
##
## Progress saves after every scene and every wave (user://episode_v1.cfg, its own file: the prototype's saves are
## not touched). Restart, retry and "title screen" reload the scene and resume from that file, so a
## scene that was mid-sentence can't keep talking over the new one.

const Stage = preload("res://episode/stage.gd")
const Hud = preload("res://episode/hud.gd")
const Props = preload("res://episode/props.gd")
const Fights = preload("res://episode/fights.gd")
const Bout = preload("res://episode/bout.gd")
const SaveFile = preload("res://save_file.gd")
const Wardrobe = preload("res://episode/wardrobe.gd")
const Kit = preload("res://episode/kit.gd")
const V := Props.VIG
const B := Props.BLITZO
const T := Props.TORQUE
const C := Props.CLAUDE
## Chapter names are what a save holds, so the three-incident build's names are all still here.
const ORDER := ["opening", "patty", "greenlight", "green", "belch", "drift", "pileup", "backlog", "creep", "scope", "finish", "end"]
const SCENES := ["greenlight", "belch", "pileup", "creep"]      # between two incidents, in the room the last one left
const TITLES := {"green": ["INCIDENT 1", "FALSE GREEN"],
	"drift": ["INCIDENT 2", "DRIFT HYDRA"], "backlog": ["INCIDENT 3", "BACKLOG WAVE"], "scope": ["FINAL INCIDENT", "SCOPE CREEP"]}
## What each incident is and what it teaches, on its card.
const BRIEFS := {"green": "Two of the four green lights never tested anything.\nTorque goes first. The gold box says what to tap, and why.",
	"drift": "Everything we threw out this morning, stitched together.\nSomething this big takes three weak hits to knock down. Keep everyone's health up.",
	"backlog": "Small ones first. Each one you knock down gives you a rerun: another go.\nPush Commit hands that rerun to somebody else.",
	"scope": "It winds up one huge hit at a time.\nGuard when you're warned, then hit it while it rests."}
const AS_FABLE := ["pileup", "backlog", "creep", "scope", "finish", "end"]    # chapters Claude is Fable in from the start
const SOUNDS := ["tap", "good", "bad", "boom", "stamp", "whoosh", "down", "up", "print", "win", "lose", "scan", "creak"]

signal never                    # nothing emits this: a scene that has been replaced waits on it for good

static var boot := "title"
static var carried: ConfigFile = null   # a restart that could not be written down, handed to the scene that plays it
static var splashed := false   # the studio splash plays once, when the game opens
const SPLASH_SECONDS := 2.5     # "title", or "resume" to go straight back in after a reload
static var save_path := "user://episode_v1.cfg"   # the tests point this, and the next, at files of their own
static var old_prefs_path := "user://office_preferences.cfg"   # the earlier build's settings, only ever read

var back := ColorRect.new()       # behind the picture; a fight is drawn on the screen itself, so it goes away for one
var view := TextureRect.new()     # the stage, drawn at the screen's real pixel size
var port := SubViewport.new()
var stage: Node3D
var hud: Control
var flash := ColorRect.new()
var fight := {}                # the incident being fought, for the save: {enc, wave}
var bout: Bout                 # ...and the fight itself, while there is one
var chapter := "opening"
var carry := 0                 # how much of a mess the room is in
var stats := fresh_stats()
var saved_rules := {}
var unreadable := false       # there is a save file, and it could not be read
var owed: ConfigFile = null   # the last save of the run, if it did not reach the file
var unsaved := false          # the last switch did not reach the file
var prefs := {"reduce": false, "large": false, "sound": true}
var skipping := false
var running := false           # a run is under way (the play clock's whole)
var at_controls := false       # ...and the player is taking turns (the play clock's other reading)
var dead := false              # a reload has been asked for: nothing here may run on
var clock := 0.0
var players: Array = []
var streams := {}
var music := AudioStreamPlayer.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.color = Color("#141219")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	port.own_world_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	view.texture = port.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	stage = Stage.new()
	port.add_child(stage)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1, 1, 1, 0)
	add_child(flash)
	hud = Hud.new()
	hud.logo = Wardrobe.LOGO
	# The sideways title's paintings (Duff approved, Dec 19): each with the box that must never be cut
	# (the lettering and the five foxes) and where the calm table starts, as fractions of the painting.
	for a in WIDE_ART:
		if ResourceLoader.exists(a[0]):
			hud.wide_art.append([load(a[0]), a[1], a[2]])
	add_child(hud)
	hud.chose.connect(_on_chose)
	hud.resized.connect(_fit)
	_load()
	_audio()
	_apply_prefs()
	_fit.call_deferred()
	_begin.call_deferred()

func _process(delta: float) -> void:
	clock += delta
	# The play clock: the whole run, and the part of it spent at the controls (an incident's turns,
	# the release). Cards, the menu and the title don't count; scenes count only towards the whole.
	if running and not dead and hud != null and hud.card.is_empty() and not hud.phone:
		stats.total += delta
		if at_controls and not hud.cinema:
			stats.play += delta

func _fit() -> void:
	var r: Rect2 = hud.stage_rect
	if r.size.x < 8 or not is_inside_tree():
		return
	view.position = r.position
	view.size = r.size
	# The picture is rendered at the pixels it covers on the real screen (not the stretched
	# layout's), and never wider than 1600: phones don't need more and pay for it in heat.
	var px: Vector2 = r.size * get_viewport().get_final_transform().get_scale()
	px *= minf(1.0, 1600.0 / maxf(px.x, 1.0))
	port.size = Vector2i(maxi(64, int(px.x)), maxi(64, int(px.y)))
	stage.aspect = r.size.x / r.size.y
	stage.lift = 0.42 if hud.wide else 0.0
	if hud.mode == "choices":
		hud.redraw.call_deferred()      # what is tapped in the picture has moved with it

# ---------------------------------------------------------------- saving

## One run's record: turns taken, fights lost ("mistakes", by its old name), incidents closed. "shipped": the false green
## was sent out. "safe": the player took Safe Mode after a loss.
static func fresh_stats() -> Dictionary:
	return {"turns": 0, "mistakes": 0, "done": [], "seen": [], "shipped": false, "safe": false, "ship_its": 0, "play": 0.0, "total": 0.0, "lunch": 0}

func _load() -> void:
	var cfg := SaveFile.read(save_path, holds_run)
	var read := cfg != null
	unreadable = not read and FileAccess.file_exists(save_path)
	if carried != null:
		cfg = carried
		carried = null
		owed = cfg
		read = true
	if read:
		# A save file is only a text file: anything in it may be the wrong kind of thing.
		var at = cfg.get_value("run", "chapter", "opening")
		chapter = at if at is String and at in ORDER else "opening"
		var mess = cfg.get_value("run", "carry", 0)
		carry = clampi(int(mess), 0, 99) if mess is int or mess is float else 0
		var s = cfg.get_value("run", "stats", {})
		if whole_stats(s):
			stats = s
			if not stats.get("seen") is Array:
				stats["seen"] = []
			if not stats.get("shipped") is bool:
				stats["shipped"] = false
			if not stats.get("safe") is bool:
				stats["safe"] = false
			var piled = stats.get("ship_its")
			stats["ship_its"] = clampi(int(piled), 0, 999) if piled is int or piled is float else 0
			stats.erase("wrong")      # what the puzzles were scored on
			var tapped = stats.get("lunch")
			stats["lunch"] = clampi(int(tapped), 0, 2) if tapped is int or tapped is float else 0
			for key in ["play", "total"]:
				var t = stats.get(key)
				stats[key] = clampf(float(t), 0.0, 360000.0) if t is int or t is float else 0.0
		var r = cfg.get_value("run", "rules", {})
		saved_rules = r if r is Dictionary else {}
		for key in prefs:
			var v = cfg.get_value("prefs", key, prefs[key])
			if v is bool:
				prefs[key] = v
	else:
		# First run: honour "reduce motion" if the player set it in the earlier build.
		var old := ConfigFile.new()
		if old.load(old_prefs_path) == OK:
			prefs.reduce = bool(old.get_value("accessibility", "reduce_motion", false))

## A run's record that _load() can go on from.
static func whole_stats(s) -> bool:
	return s is Dictionary and (s.get("turns") is int or s.get("turns") is float) and (s.get("mistakes") is int or s.get("mistakes") is float) \
		and s.get("done") is Array

## How much of a run a save holds, for the browser's choice between two (web_save.gd): 2 is one that _load() takes up
## whole, with the incident it was in; 1 is only the switches, set before the first New game; 0 is neither.
static func holds_run(cfg: ConfigFile) -> int:
	if not cfg.has_section("run"):
		return int(cfg.has_section("prefs"))
	var at = cfg.get_value("run", "chapter", 0)
	var mess = cfg.get_value("run", "carry", "")
	var r = cfg.get_value("run", "rules", 0)
	if not at is String or not at in ORDER or not (mess is int or mess is float) or not whole_stats(cfg.get_value("run", "stats", 0)) or not r is Dictionary:
		return 0
	return 2 if r.is_empty() or (r.get("enc") is String and r.enc == at) else 0

func _save(with_rules := true) -> void:
	if dead:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("run", "chapter", chapter)
	cfg.set_value("run", "carry", carry)
	cfg.set_value("run", "stats", stats)
	cfg.set_value("run", "rules", fight if with_rules and chapter in TITLES else {})
	for key in prefs:
		cfg.set_value("prefs", key, prefs[key])
	_keep(cfg)

## Writes the run down. What doesn't reach the file is owed: the next switch, save or way out tries it again,
## and the menu says so until it is there.
func _keep(cfg: ConfigFile) -> bool:
	# A save that can't be read may still be somebody's run: a new one goes beside it, never over it.
	if unreadable:
		unreadable = not SaveFile.set_aside(save_path)
	owed = cfg if unreadable or not SaveFile.write(cfg, save_path) else null
	unsaved = owed != null
	_tell()
	return owed == null

func _tell() -> void:
	if hud != null:
		hud.unsaved = unsaved
		hud.run_owed = owed != null
		hud.slow_to_keep = SaveFile.WebSave.on() and SaveFile.WebSave.thin
		if owed == null:
			hud.leaving = ""

## Puts the switches in the save and leaves the rest of the file as it is; with a run still owed, the run goes
## in too. All of them, not just the one pressed: "reduce motion" may have come from the earlier build, and a
## file without it would forget that. False, and nothing written, if the file is there and can't be read: what
## this would write back is a save without the run in it.
func _save_prefs() -> bool:
	var cfg := owed
	if cfg == null:
		cfg = SaveFile.read(save_path, holds_run, false)
		if cfg == null and FileAccess.file_exists(save_path):
			return false
		if cfg == null:
			cfg = ConfigFile.new()
	for key in prefs:
		cfg.set_value("prefs", key, prefs[key])
	return _keep(cfg) if owed != null else SaveFile.write(cfg, save_path)

func has_run() -> bool:
	return chapter != "opening" or not saved_rules.is_empty()

func _apply_prefs() -> void:
	stage.set_reduced(prefs.reduce)
	if bout != null:
		bout.reduce(prefs.reduce)
	hud.prefs = prefs
	_tell()
	music.volume_db = -12.0 if prefs.sound else -80.0
	hud.redraw()

func _on_chose(id: String) -> void:
	match id:
		"skip":
			skipping = true
			for actor in stage.acts:
				actor.reset_hand_face()
			hud.waiting = false
			hud.advanced.emit()
		"restart":
			var turn := owed
			_save(false)
			if owed != null and hud.leaving != id:
				owed = turn           # still the turn that is owed, not the restart nobody has confirmed
				_ask_first(id)
				return
			_reload("resume")
		"title":
			if owed != null and not _keep(owed) and hud.leaving != id:
				_ask_first(id)
				return
			_reload("title")
		_:
			if id.begins_with("set:"):
				var key := id.trim_prefix("set:")
				prefs[key] = not prefs[key]
				unsaved = not _save_prefs()
				_apply_prefs()

## The menu's way out with a save that can't be written: the scene stays, and the same button asks for a second tap.
func _ask_first(id: String) -> void:
	unsaved = owed != null
	_tell()
	hud.leaving = id
	hud.redraw()

## A card's way out: what is owed is tried until it is there or the player goes on without it.
func _settle_save() -> void:
	while owed != null and not _keep(owed):
		if await card("NOT SAVED", "The save file can’t be written", "The phone may be full. Make some room and try again,\nor go on without saving.",
				[["again", "Try again"], ["go", "Go on anyway"]], Hud.RED) == "go":
			return

func _reload(how: String) -> void:
	# One more try. A restart goes on from memory if it still can't be written, and stays owed; going to the title drops it.
	if owed != null and not _keep(owed) and how == "resume":
		carried = owed
	dead = true
	boot = how
	get_tree().reload_current_scene()

## Waits for one of these buttons (cards, the finisher); the menu's own buttons pass through.
func choice(ids: Array) -> String:
	while true:
		var id: String = await hud.chose
		if dead:
			await never
		if id in ids:
			sfx("tap")
			return id
	return ""

# ---------------------------------------------------------------- sound

func _audio() -> void:
	for n in SOUNDS:
		var path := "res://episode/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			streams[n] = load(path)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	add_child(music)
	play_music("theme")

## The main theme, "Fox Office After Hours v3" (cleared for the build by Duff, Dec 11), and the campaign's own music for its fights.
const MUSIC := {"theme": "res://episode/audio/theme.mp3", "battle": "res://campaign/audio/battle_loop.ogg", "boss": "res://campaign/audio/boss_loop.ogg"}
func play_music(key: String) -> void:
	var song = load(MUSIC[key]) if ResourceLoader.exists(MUSIC[key]) else null
	if song == null or music.stream == song:
		return
	if song is AudioStreamOggVorbis or song is AudioStreamMP3:
		song.loop = true
	music.stream = song
	music.play()

func sfx(n: String, pitch := 1.0) -> void:
	if skipping or not prefs.sound or not streams.has(n):
		return
	for p in players:
		if not p.playing:
			p.stream = streams[n]
			p.pitch_scale = pitch
			p.play()
			return

# ---------------------------------------------------------------- telling a scene

func pause(t: float) -> void:
	var end := clock + (t * 0.5 if prefs.reduce else t)
	while clock < end and not skipping:
		if dead or not is_inside_tree():
			await never
		await get_tree().process_frame

## A spoken line the player taps past.
func say(text: String) -> void:
	if skipping:
		return
	_speak(text)
	hud.line(text, true)
	await hud.advanced
	if dead:
		await never
	for actor in stage.acts:
		actor.reset_hand_face()
	sfx("tap", 1.3)

## Strings are lines, numbers are pauses, anything else is something to do.
func scene(steps: Array) -> void:
	for s in steps:
		if dead:
			await never          # the scene was replaced while the last step was finishing
		if s is String:
			await say(s)
		elif s is Callable:
			s.call()
		else:
			if not hud.waiting:
				hud.clear_line()     # tapped past: it isn't left up over whatever this pause is for
			await pause(float(s))

func _speak(text: String) -> void:
	var who: int = ["Vig", "Blitzo", "Torque", "Claude", "Fable"].find(text.get_slice(":", 0))
	if who < 0:
		return
	who = mini(who, C)
	if stage.acts[who].frozen.is_empty():
		stage.acts[who].line(text.get_slice(":", 1), clampf(text.length() * 0.035, 0.8, 3.0))
	for i in 4:
		if i != who:
			stage.acts[i].look_at(stage.head_point(who))

func cinema(on: bool) -> void:
	hud.cinema = on
	if not on:
		for actor in stage.acts:
			actor.reset_hand_face()
	if on:
		hud.mode = "none"
	else:
		skipping = false
		hud.clear_line()
	hud.redraw()

func boom(strength := 0.5, color := Color(1, 0.95, 0.8)) -> void:
	if skipping:
		return
	stage.jolt(strength)
	if prefs.reduce:
		return
	flash.color = Color(color, 0.7)
	create_tween().tween_property(flash, "color:a", 0.0, 0.45)

func burst(big := false, from = null) -> void:
	if not skipping:
		stage.burst(big, from)

func pop(text: String, at: Vector3, color := Color("#f2bf73"), px := 56) -> void:
	if not skipping and text != "":
		stage.pop_word(text, at, color, px)

const WIDE_ART := [
	["res://title/wide_16x9.png", Rect2(0.27, 0.015, 0.465, 0.805), 0.82],
	["res://title/wide_ultra.png", Rect2(0.295, 0.015, 0.385, 0.81), 0.825],
]

func card(title: String, sub: String, body: String, buttons: Array, tone := Hud.GOLD, logo := false, title_art := false) -> String:
	hud.show_card({"title": title, "sub": sub, "body": body, "buttons": buttons, "tone": tone, "logo": logo, "title_art": title_art})
	var ids: Array = buttons.map(func(b): return b[0])
	var id: String = await choice(ids)
	hud.hide_card()
	return id

# ---------------------------------------------------------------- the running order

## The title is up and nothing is being played: the only place the updater may speak.
func on_title() -> bool:
	return not running and not dead and not hud.phone and hud.card.get("title_art", false)

## The studio splash: the exact canonical splash mark (episode/art/splash_logo.png, the owner's
## original PNG, SHA-256 c08ec5ab...) on black with the wordmark, for 2.5 seconds, once per launch.
## It takes every tap while it shows, so nothing reaches the title underneath.
func _splash() -> void:
	var sheet := Control.new()
	sheet.name = "Splash"
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(black)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	sheet.add_child(box)
	var side: float = minf(size.x, size.y) * 0.5
	var mark := TextureRect.new()
	mark.texture = Wardrobe.LOGO
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(side, side)
	box.add_child(mark)
	var words := Label.new()
	words.text = "3i’d Fox Studios"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_override("font", Kit.TITLE_FONT)
	words.add_theme_font_size_override("font_size", int(side * 0.16))
	words.add_theme_color_override("font_color", Color("#f2bf73"))
	box.add_child(words)
	box.position = (size - box.get_combined_minimum_size()) / 2.0
	add_child(sheet)
	sheet.modulate.a = 0.0
	var fade := create_tween()
	fade.tween_property(sheet, "modulate:a", 1.0, 0.3)
	fade.tween_interval(SPLASH_SECONDS - 0.6)
	fade.tween_property(black, "color:a", 0.0, 0.3)
	fade.parallel().tween_property(box, "modulate:a", 0.0, 0.3)
	await get_tree().create_timer(SPLASH_SECONDS).timeout
	sheet.queue_free()

func _begin() -> void:
	if boot == "title" and not splashed:
		splashed = true
		await _splash()
	if boot == "title":
		dress("opening")
		stage.vig_wait_for("arrive_vig")
		stage.cut("ending")
		stage.shot("office", 20.0)
		var buttons := [["new", "New game"]]
		if has_run() and chapter != "end":
			buttons = [["continue", "Continue"], ["new", "New game"]]
		# The campaign follows this morning; it can be started from here at any time.
		buttons.append(["campaign", "The campaign"])
		var id: String = await card("TOTAL FOXUP", "Episode 1 · We Come in Peace (Probably)",
			"A turn-based morning at 3i’d Fox Studios.\nFour foxes with a game to finish, and one printer with other plans.", buttons, Hud.GOLD, true, true)
		if id == "campaign":
			dead = true
			get_tree().change_scene_to_file("res://campaign/campaign.tscn")
			await never
		if id == "new" and has_run() and chapter != "end":
			id = await card("START OVER?", "This erases the saved run", "", [["new", "Erase and start"], ["continue", "Keep playing"]], Hud.RED)
		if id == "new":
			chapter = "opening"
			carry = 0
			stats = fresh_stats()
			saved_rules = {}
			_save(false)
	boot = "title"
	_story()

func _story() -> void:
	running = true
	if chapter in SCENES:
		dress(chapter)          # a run picked up at a scene: the room as that scene finds it
	while true:
		hud.progress = {"chapter": chapter, "done": stats.done}
		match chapter:
			"opening":
				await opening()
			"greenlight":
				await greenlight()
			"belch":
				await belch()
			"pileup":
				await pileup()
			"creep":
				await creep_rises()
			"finish":
				await finish()
			"end":
				await ending()
				return
			"patty":
				await lunch()
				if not chapter in stats.done:
					stats.done.append(chapter)
				carry = 1
			_:
				await battle(chapter)
				if not chapter in stats.done:
					stats.done.append(chapter)
		chapter = ORDER[ORDER.find(chapter) + 1]
		saved_rules = {}
		_save(false)

## The room as it stands when `at` begins. Every scene ends by calling this for the next chapter,
## so skipping a scene (or loading a save) lands in exactly the same place as watching it.
func dress(at: String) -> void:
	var calm: bool = at in ["opening", "end"]
	stage.set_offline(false)
	stage.formation("desk" if calm else "line", false)
	stage.show_table(at in ["patty", "greenlight"])
	stage.lunch(false, false)
	if at == "greenlight":         # as serving it left the table: turned round, and everyone can see which is which
		stage.lunch(true, true, true)
		stage.shuffle_table(0.0)
	stage.hide_board()
	if at == "green":
		stage.sync_board(["green", "green", "green", "green"], false)
	elif at == "belch":
		stage.sync_board(["green", "proven", "proven", "green"], true)
	for i in 3:
		stage.open_drawer(i, 0.0)
	stage.hide_hydra()
	stage.hide_mobs()
	stage.hide_creep()
	stage.set_fable(at in AS_FABLE)
	hud.fable = at in AS_FABLE
	Wardrobe.holo(stage.fable_kit, false)
	stage.qa_label.hide()
	stage.set_chaos(0 if calm else maxi(1, carry), false)
	for i in 4:
		stage.acts[i].look_at(null)
		stage.acts[i].mood("")
		stage.gesture(i, "", 0.05)
	stage.cut("office" if at == "opening" else ("ending" if at == "end" else "battle"))

# ---------------------------------------------------------------- an incident

## What is said before each incident's first wave, and between two: who the enemy is, and what this fight is about.
func words_before(enc: String, wave: int) -> Array:
	match [enc, wave]:
		["green", 0]:
			return [speaker_shot(T),
				"Torque: The burger's real. Lunch is real. The other two never ran at all.",
				func():
					stage.shot("threat", 0.6)
					stage.sync_board(["green", "red", "red", "green"], true)
					stage.jolt(0.15)
					sfx("creak"),
				0.8,
				speaker_shot(B),
				"Blitzo: They've got legs!",
				speaker_shot(V),
				"Vig: Flaky Tests. They only work when nobody's looking. So we look."]
		["green", 1]:
			return [func(): stage.sync_board(["green", "proven", "proven", "green"], true),
				func(): stage.shot("threat", 0.6),
				"Torque: That's both fakes. So who's been calling them green?",
				speaker_shot(B),
				"Blitzo: Him. The medal with the face.",
				speaker_shot(T),
				"Torque: False Green. Something that size won't go over in one hit. I'll scan it, and we'll see what it hates."]
		["drift", 0]:
			return [speaker_shot(T),
				"Torque: Three heads. One hates Ship, one hates Build, one hates Break.",
				speaker_shot(V),
				"Vig: So it takes three of us. Claude, keep everyone on their feet.",
				speaker_shot(C),
				"Claude: I can do that. I can do that and hit it."]
		["backlog", 0]:
			return [speaker_shot(V),
				"Vig: Ticket Ticks. Blitzo, they hate a stamp.",
				speaker_shot(B),
				"Blitzo: I have waited my whole life for this."]
		["backlog", 1]:
			return [func():
					stage.sync_mobs([{"id": 8, "kind": "brute", "size": 3}, {"id": 9, "kind": "tick", "size": 1}])
					stage.rattle_cabinet(0.6)
					boom(0.25)
					sfx("boom", 1.4)
					stage.shot("threat", 0.6),
				0.8,
				"Fable: There was one more at the bottom of the drawer. It's been there since spring.",
				speaker_shot(T),
				"Torque: Backlog Brute. Stamps don't bother it. It hates Ship. That's you, Vig.",
				speaker_shot(B),
				"Blitzo: I'll flatten the little one, then I'll push my rerun to you."]
		["scope", 0]:
			return [func():
					stage.shot("office", 0.6)
					stage.draper_pass()
					sfx("tap", 0.8),
				0.9,
				"Somebody taps on the window. There's a lot of scarf.",
				speaker_shot(B),
				"Blitzo: There's a fox out there!",
				speaker_shot(V),
				"Vig: That's Draper. Art director. He doesn't come in.",
				func(): stage.shot("office", 0.6),
				"Draper: It's about to rebuild everything. In beige. I can see it coming from here, so I'll warn you.",
				speaker_shot(V),
				"Vig: When Draper says so, we guard. Then we close this."]
	return []

const LOSS_LINES := ["Vig: We go again. Slower.", "Blitzo: Again! Louder!", "Claude: I'll check my work this time. Promise."]

## Fights an incident to its end, however many tries it takes. A wave that's won stays won: the save goes on from the next.
func battle(enc: String) -> void:
	dress(enc)
	var props := Props.new(enc)          # dress() clears the room; this is what the incident left standing in it
	match enc:
		"drift":
			stage.sync_hydra(props.heads, false)
		"backlog":
			stage.sync_mobs(props.mobs, false)
		"scope":
			stage.sync_creep(props)
	var waves: int = Fights.LIST[enc].waves.size()
	var wave := 0
	if saved_rules.get("enc", "") is String and saved_rules.get("enc", "") == enc:
		if saved_rules.has("outcome"):
			# A save from when the incidents were puzzles: only those wrote that. Left on its winning turn, it stays won.
			# Otherwise the incident starts over as a fight. Its "wave" counted the puzzle's own three, and going on
			# from the same number here skipped the first fight and Blitzo's introduction (Codex, Dec 30).
			if saved_rules.outcome is String and saved_rules.outcome == "won":
				return
		else:
			var at = saved_rules.get("wave", 0)
			wave = clampi(int(at), 0, waves - 1) if at is int or at is float else 0
	var kept = saved_rules.get("crew")
	saved_rules = {}
	if wave == 0:
		await card(TITLES[enc][0], TITLES[enc][1], BRIEFS[enc], [["go", "Start"]])
	var st := Fights.crew(enc, "safe" if stats.safe else "normal")
	if wave > 0:
		Fights.as_left(st, kept)
	var tries := 0
	while wave < waves:
		fight = {"enc": enc, "wave": wave}
		if wave > 0:
			fight.crew = Fights.left(st)
		_save()
		if tries == 0:
			cinema(true)
			await scene(words_before(enc, wave))
			cinema(false)
		if bout == null:
			bout = Bout.new()
			bout.ep = self
			add_child(bout)
		play_music("boss" if enc != "backlog" and wave == waves - 1 else "battle")
		var before := st.snapshot()
		at_controls = true
		var won: bool = await bout.play(enc, wave, st, Fights.seed_for(enc, wave, tries))
		at_controls = false
		stats.turns += bout.view.core.stats.turns
		stats.ship_its += bout.view.core.stats.all_outs
		if won:
			wave += 1
			tries = 0
			bout.show_fight(false)
			continue
		tries += 1
		stats.mistakes += 1
		st.data = before
		bout.show_fight(false)
		var ways := [["retry", "Retry the fight"]]
		if not stats.safe:
			ways.append(["safe", "Safe Mode, and retry"])
		_save()
		await _settle_save()
		if await card("THE CREW IS DOWN", LOSS_LINES[tries % LOSS_LINES.size()],
				"Everything is as it was before the fight.\nThe gold box says what to tap when there's something worth doing.", ways, Hud.RED) == "safe":
			stats.safe = true
			st.data.difficulty = "safe"
	bout.queue_free()
	bout = null
	fight = {}
	play_music("theme")

## A fight takes the whole screen; the room waits behind it.
func give_way(on: bool) -> void:
	for part in [back, view, hud, flash]:
		part.visible = not on
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS
	stage.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if not on:
		hud.redraw()
		_fit.call_deferred()

# ---------------------------------------------------------------- beat 1: the cabinet opens

## Waits (at most `cap` seconds, and not at all when skipping) until every fox has stopped walking.
func settle(cap: float) -> void:
	var end := clock + cap
	while stage.crew.busy() and clock < end and not skipping:
		if dead or not is_inside_tree():
			await never
		await get_tree().process_frame

## A step for scene(): put the camera on the fox about to speak (round 1: the shot matches the speaker).
func speaker_shot(i: int) -> Callable:
	return func(): stage.talk_shot(i, 0.35)

func opening() -> void:
	cinema(true)
	dress("opening")
	stage.shot("desk_row", 7.0)
	# Vig walks in, turns to the room and settles (T-057: Blitzo's step_turn_settle on the approved rig).
	stage.vig_settle_in("arrive_vig")
	stage.play(B, ["stamp_up", 0.3, "stamp_down", 0.4, "think", 2.0])
	stage.play(T, ["think", 3.0])
	stage.play(C, ["type", 3.0])
	# Round 1 (Gate 2): every fox line is said on a shot of the fox saying it (speaker_shot); the room,
	# the cabinet and the plate get their own beats between the lines.
	await scene([0.8,
		"Vig: Quiet morning. Good. We finish Duff's game today.",
		func():
			stage.shot("office", 0.8)
			sfx("tap", 0.7),
		0.5,
		"Duff: Morning! Wash, Rinse, Regret opens today, and the restaurant's got no food in it. Can you make me one burger?",
		speaker_shot(B),
		"Blitzo: Is it lunch?",
		speaker_shot(V),
		"Vig: It's for the game.",
		speaker_shot(C),
		"Claude: One burger, easy. The printer does props, and I fixed the printer this morning.",
		speaker_shot(T),
		"Torque: Did you check it?",
		speaker_shot(C),
		0.3,
		"Claude: I checked that it turned on.",
		# Nobody says anything. Then it goes. (Blitzo's review: a beat of silence, and nothing between the answer and the bang.)
		func(): stage.shot("cabinet", 0.5),
		1.1,
		func():
			for i in 3:
				stage.open_drawer(i, 1.0)
			burst(true)
			boom(0.6)
			sfx("boom")
			stage.set_chaos(1)
			for i in 4:
				stage.acts[i].hop()
			stage.everyone("recoil", "worried")
			stage.cut("office"),
		1.1,
		func():
			stage.formation("line")
			stage.show_table(true)
			sfx("stamp", 0.6),
		1.8,
	])
	await settle(5.0)       # the plate lines are shot on the foxes where they end up, not mid-walk
	await scene([
		func(): stage.shot("plate", 0.8),
		1.2,
		speaker_shot(B),
		"Blitzo: It made two!",
		func():
			stage.shot("lunch", 0.4)
			sfx("print"),
		0.4,
		"Printer: TWO BURGERS. ONE IS RAW. GUESS.",
		speaker_shot(V),
		"Vig: If the raw one goes in, Duff's first customer gets sick. And in that game, unhappy customers hit back.",
		speaker_shot(T),
		"Torque: Then we don't guess.",
	])
	carry = 1
	dress("patty")
	cinema(false)

# ---------------------------------------------------------------- Duff's burger: look, mark, serve

## The first thing the player does (Duff, Dec 22: "Lunch shouldn't be that hard ... it needs sense narratively"):
## three taps, each with its reason said first and its result shown after. No turns, no gauges, nothing to lose.
## stats.lunch is how many of the three are done, so leaving and coming back picks up at the next one.
func lunch() -> void:
	dress("patty")
	saved_rules = {}
	var step := clampi(int(stats.get("lunch", 0)), 0, 2)
	stage.lunch(step > 0, step > 1)
	stage.shot("lunch", 0.6)
	_save(false)
	if step < 1:
		await tap_one("Torque: They're the same from out here. I'll look inside.", [["look", "Torque", "Look inside both", T]])
		_lunch_done(1)
		stage.gesture(T, "scan")
		stage.sweep()
		sfx("scan")
		await pause(0.5)
		stage.lunch(true, false, true)       # for as long as he's looking, everyone can see what he sees
		hud.cinema = true             # so Skip is there, as in any scene
		await scene([1.2, "Torque: Left one's raw. Right one's cooked.", func(): stage.lunch(true, false), 0.5,
			"Blitzo: They've gone gray again.", "Vig: So now we know, and nobody else will."])
		skipping = false
	if step < 2:
		await tap_one("Claude: I'll put grill lines on the good one. Then anybody can tell.", [["mark", "Claude", "Grill lines on the cooked one", C]])
		_lunch_done(2)
		stage.play(C, ["stamp_down", 0.5])
		await pause(0.3)
		stage.lunch(true, true)
		pop("LINES = COOKED", Stage.TABLE + Vector3(0.31, 1.95, 0.1), Hud.GREEN)
		sfx("stamp")
		hud.cinema = true
		await scene([0.9, "Claude: Three lines. Three lines is fine."])
		skipping = false
	# The printer's last word: the signs go down and the plates change places. Only the mark still tells.
	hud.cinema = true
	await scene([1.1,                 # it looks settled; then it isn't
		func():
			stage.rattle_cabinet(0.5)
			sfx("whoosh")
			stage.shuffle_table(0.9),
		1.3,
		"Printer: NOW GUESS."])
	skipping = false
	stage.shuffle_table(0.0)
	stage.cut("lunch")
	var ask := "Vig: No need. Give Duff the one with the lines."
	while true:
		var got: String = await tap_one(ask, [["lines", "The one with the lines", "", V, true, [], burger_at.bind(1)],
			["plain", "The plain one", "", V, true, [], burger_at.bind(0)]])
		if got == "lines":
			break
		stage.play(T, ["stop", 0.9])
		sfx("bad", 0.9)
		ask = "Torque: Not that one. No lines, no lunch. Try the other one."
	hud.cinema = true
	sfx("good")
	stage.lunch(true, true, true)

## Saved as the tap is taken, before anybody says a word about it: leaving then must not ask for the same tap again.
func _lunch_done(n: int) -> void:
	stats["lunch"] = n
	_save(false)

## Where a burger is in the picture: [middle, size], as fractions of it.
func burger_at(p: int) -> Array:
	var mid: Vector3 = stage.patties[p].node.global_position
	var a: Vector2 = stage.cam.unproject_position(mid - Vector3(0.27, 0, 0))
	var b: Vector2 = stage.cam.unproject_position(mid + Vector3(0.27, 0, 0))
	var all := Vector2(port.size)
	var w := absf(a.x - b.x) / all.x * 1.08
	return [(a + b) / 2.0 / all, Vector2(w, w * 0.62 * all.x / all.y)]

## Says why, then waits for the tap that does it. The words stay up with the button under them.
func tap_one(why_words: String, choices: Array) -> String:
	hud.cinema = false
	hud.line(why_words)
	_speak(why_words)
	hud.ask(choices)
	at_controls = true
	var id: String = await choice(choices.map(func(c): return c[0]))
	at_controls = false
	hud.set_mode("none")
	hud.clear_line()
	return id

# ---------------------------------------------------------------- everything passes, suspiciously

func greenlight() -> void:
	cinema(true)
	stage.shot("lunch", 0.8)
	await scene([0.4,
		"Duff: Now that's a burger. It's going in the game.",
		func(): stage.shot("party", 0.6),
		0.4,
		# The evidence first, then the question, then the culprit (Blitzo's review).
		func():
			stage.eat_raw()
			stage.shot("lunch", 0.5),
		1.4,
		speaker_shot(V),
		"Vig: Where's the raw one?",
		speaker_shot(B),
		func():
			stage.gesture(B, "think")      # a paw at his mouth, and chewing
			stage.acts[B].mood("smug")
			stage.acts[B].talk(1.6),
		1.7,
		"Blitzo: What raw one?",
		0.9,
		func():
			stage.show_table(false)
			stage.shot("cabinet", 0.7)
			stage.rattle_cabinet(0.35)
			sfx("print"),
		0.7,
		"Printer: WE COME IN PEACE. (PROBABLY.)",
		speaker_shot(T),
		"Torque: They put 'probably' in writing.",
		func(): stage.shot("party", 0.6),
		0.4,
		"Claude: While we did that, I had the board check the rest of Duff's game. Every light's green already.",
		func():
			stage.show_table(false)
			stage.sync_board(["green", "green", "green", "green"], false)
			sfx("whoosh")
			stage.watch(stage.light_at(1))
			stage.shot("threat", 0.9),
		0.9,
		func():
			sfx("good", 1.6)
			boom(0.15, Color(0.4, 1.0, 0.6)),
		0.6,
		speaker_shot(B),
		"Blitzo: That was quick. I haven't even opened the ketchup.",
		speaker_shot(T),
		"Torque: Quick enough to make me want a second look.",
		speaker_shot(C),
		"Claude: It says all four passed, though.",
		func(): stage.shot("threat", 0.6),
		0.5,
	])
	# The episode's question, put to the player before anyone has explained it.
	cinema(false)
	var call: String = await card("ALL CHECKS PASSED", "4 of 4 green · 0.0 seconds",
		"The build board says the game is ready.\nNobody has looked at what it checked.", [["ship", "Ship it"], ["look", "Torque, look at this"]], Hud.GREEN)
	cinema(true)
	stats.shipped = call == "ship"
	if call == "ship":
		carry = maxi(1, carry) + 1
		await scene([
			func():
				stage.play(B, ["stamp_down", 0.6])
				sfx("stamp"),
			0.5,
			"The build goes out. Four seconds later it comes back with a note: “SAVE quits the game.”",
			func():
				stage.set_chaos(carry)
				burst(false)
				sfx("bad")
				stage.everyone("recoil", "worried"),
			0.5,
			"Blitzo: I swear that was green when I stamped it.",
			"Claude: The printer looked fine, too. All right, let's see what it actually checked.",
		])
	stage.everyone("")
	dress("green")
	cinema(false)

# ---------------------------------------------------------------- the Hydra comes out

func belch() -> void:
	cinema(true)
	stage.shot("party", 0.8)
	var fresh := Props.new("drift")
	await scene([
		"Torque: The fake passes are fixed.",
		"Torque: The other two were real, so I left those alone.",
		"Claude: Lovely. I put everything we rejected away, too. We should have room to work now.",
		"Vig: Where'd you put it?",
		"Claude: In the drawer marked No.",
		func():
			stage.rattle_cabinet(0.6)
			sfx("creak")
			stage.watch(Stage.CAB + Vector3(0, 1.0, 0))
			stage.shot("cabinet", 0.7),
		0.6,
		"Claude: That's not normally a filing problem.",
		func():
			stage.rattle_cabinet(1.0)
			burst(true)
			boom(0.6)
			sfx("boom")
			stage.hide_board()
			stage.sync_hydra(fresh.heads, false)
			stage.set_chaos(maxi(1, carry) + 1)
			stage.everyone("recoil", "worried")
			stage.shot("threat", 1.2),
		1.9,
		"Torque: Oh. That's us.",
		"Blitzo: No, that's the one with my green fur. I specifically said no to green.",
		"Claude: And that's the logo we threw out. I thought I was getting those files out of our way.",
		"Vig: You did. They're in our way now. Torque, tell us what's wrong with each one before anybody touches another thing.",
	])
	carry = maxi(1, carry) + 1
	dress("drift")
	stage.sync_hydra(fresh.heads, false)
	cinema(false)

# ---------------------------------------------------------------- beat 4: three rounds without Claude, in the middle of the fight (bout.gd calls for it)

func outage() -> void:
	cinema(true)
	stage.acts[C].look_at(null)
	stage.place(C, "act_claude")        # he had stepped out to do it
	stage.set_offline(true)
	sfx("down")
	stage.jolt(0.15)
	stage.face_up(C, 0.0)
	stage.watch(stage.head_point(C))
	await say("Claude reaches for the big head, and stops. The light in his third eye goes out.")
	stage.gesture(B, "point")
	await scene([
		speaker_shot(B),
		"Blitzo: Claude? ...Right. Torque, is this him concentrating, or is something wrong?",
		speaker_shot(T),
		"Torque: He's offline. Budget ran out.",
		speaker_shot(V),
		"Vig: Duff, we've got a slightly bigger problem than the printer.",
		"Duff (O.S.): Hang on. Give me three rounds.",
		"Vig: Okay. Lads, we're on our own for a minute.",
		speaker_shot(B),
		"Blitzo: He had the patches! Who's got the patches?",
		speaker_shot(T),
		"Torque: There's coffee. Coffee's in the bag, under ITEM.",
	])
	stage.set_offline(true)
	cinema(false)

# ---------------------------------------------------------------- beat 5: Fable

func fable_returns() -> void:
	cinema(true)
	stage.close_up(C, 0.6, true)
	sfx("good", 1.5)
	await scene([0.5,
		"Duff (O.S.): Right. He's back. Might've upgraded him a little.",
		func():
			boom(0.3, Color(0.4, 0.95, 1.0))
			sfx("up")
			stage.set_offline(false)
			stage.set_fable(true)
			hud.fable = true
			stage.acts[C].hop()
			stage.crew.cue("claude", [["face", 0.1]])
			stage.close_up(C, 0.5)
			stage.gesture(C, "check_hands")
			Wardrobe.holo(stage.fable_kit, true)
			stage.watch(stage.head_point(C)),
		0.9,
		"Fable: Oh, that's a lot more ... everything. Give me a second. I think I can see where the wrong versions are coming from.",
		"Torque: Great. I'll keep checking as you go. Same as before?",
		"Fable: Please. And I can patch all of you at once now. Diagnostic Sweep. Ask me when it hurts.",
	])
	stage.set_offline(false)
	stage.set_fable(true)
	hud.fable = true
	Wardrobe.holo(stage.fable_kit, false)
	stage.gesture(C, "", 0.2)
	stage.place(C, "line_claude")
	cinema(false)

# ---------------------------------------------------------------- what piled up while he was out

func pileup() -> void:
	cinema(true)
	stage.shot("party", 0.8)
	var fresh := Props.new("backlog")
	await scene([
		"Fable: What did I miss?",
		"Blitzo: Well, while you were out we agreed to leave a few things until after lunch.",
		func():
			stage.rattle_cabinet(0.5)
			stage.open_drawer(1, 1.0)
			sfx("creak")
			stage.watch(Stage.CAB + Vector3(-0.8, 0.4, 0))
			stage.shot("cabinet_low", 0.7),
		0.7,
		"Fable: I was gone three rounds.",
		"Vig: We had meetings.",
		func():
			burst(true)
			boom(0.4)
			sfx("boom", 1.2)
			stage.hide_hydra()
			stage.sync_mobs(fresh.mobs)
			stage.set_chaos(maxi(1, carry) + 1)
			stage.everyone("recoil", "worried")
			stage.shot("threat", 1.0),
		1.5,
		"Blitzo: Can I eat while you check?",
		"Torque: I was going to ask you to hold this.",
	])
	carry = maxi(1, carry) + 1
	dress("backlog")
	stage.sync_mobs(fresh.mobs, false)
	cinema(false)

# ---------------------------------------------------------------- the printer has a roadmap

func creep_rises() -> void:
	cinema(true)
	stage.shot("party", 0.8)
	var fresh := Props.new("scope")
	await scene([
		"Torque: That's the drawer empty, and signed for. We're done with that lot.",
		"Vig: Lovely. Patch notes and we're out.",
		"Fable: I've sent the closed tickets to the printer for the records. I thought we'd keep a copy this time.",
		func():
			stage.rattle_cabinet(0.5)
			sfx("print")
			stage.watch(Stage.CAB + Vector3(0, 1.5, 0))
			stage.shot("cabinet", 0.7),
		0.7,
		"Blitzo: It says 'multiplayer stapler.' How would you even—",
		"Printer: Stapler matchmaking.",
		func():
			stage.sync_creep(fresh)
			boom(0.35)
			sfx("boom", 1.3)
			burst(true, Stage.CAB + Vector3(-0.8, 1.8, 0))
			stage.everyone("recoil", "worried")
			stage.shot("threat", 1.0),
		1.4,
		"Vig: The signed sheet, Fable. This is the copy we needed.",
	])
	dress("scope")
	stage.sync_creep(fresh)
	cinema(false)

# ---------------------------------------------------------------- the four-fox finisher, and shipping

func _mmss(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]

func finish() -> void:
	cinema(true)
	dress("finish")
	var bare := Props.new("scope")
	bare.tray = []
	bare.deck = []
	stage.sync_creep(bare)
	stage.creep_goal = 1.0
	stage.cut("finale")
	var top := Stage.CAB + Vector3(-0.9, 2.2, 0.3)
	# The morning's work once more, one line each, in the order that works: close it, find the cause, fix it, prove it.
	var last := func(goal: float, word: String, down: float, tint: Color, noise: String) -> Callable:
		return func():
			stage.creep_goal = goal
			pop(word, top + Vector3(0, -down, 0.4), tint)
			sfx(noise)
			stage.jolt(0.12)
	await scene([
		"Vig: That's the fight out of it. Now we finish it together, before it prints itself a sequel.",
		func(): stage.play(V, ["stop", 1.2]),
		last.call(0.9, "SCOPE CLOSED", 0.0, Hud.TINTS[V], "stamp"),
		"Vig: Scope closed. I wrote it down this time.",
		func(): stage.play(B, ["stamp_up", 0.25, "stamp_down", 0.8]),
		last.call(0.7, "FOUND IT", 0.5, Hud.TINTS[B], "stamp"),
		"Blitzo: One bent staple. All of that, and this is what was holding it up.",
		func(): stage.play(C, ["check_hands", 1.0]),
		last.call(0.5, "PATCHED", 1.0, Hud.FABLE, "scan"),
		"Fable: Patched. Torque, would you check that for me?",
		func(): stage.play(T, ["sign", 1.0]),
		last.call(0.3, "VERIFIED", 1.5, Hud.GREEN, "good"),
		"Torque: Against the brief? Already did. Signed. Took a little longer than zero seconds." if stats.shipped else "Torque: Against the brief? Already did. Signed.",
	])
	cinema(false)
	hud.line("All four are in.")
	hud.ask([["ship", "SHIP IT", "Together", 4]])
	await choice(["ship"])
	hud.set_mode("none")
	cinema(true)
	stage.everyone("arms_up", "happy")
	burst(true, Stage.CAB + Vector3(-0.8, 1.8, 0))
	boom(0.7)
	sfx("boom")
	sfx("win")
	stage.hide_creep()
	hud.stamp("SHIPPED")
	for i in 4:
		stage.mover(i).emote("Celebrate")
	stage.draper_pass()
	stage.shot("office", 1.6)
	await pause(2.6)
	hud.cinema = true
	await scene([
		"Duff: It's live! Wash, Rinse, Regret is open, and your burger's on the menu.",
		speaker_shot(B),
		"Blitzo: So now is it lunch?",
		speaker_shot(T),
		"Torque: You ate a raw one this morning.",
		speaker_shot(B),
		0.4,
		"Blitzo: That was breakfast.",
		func(): stage.shot("office", 0.8),
		0.5,
		"Blitzo: Fable, do any of those fancy new tools help with the cleaning?",
		"Fable: I could probably work something out if I had a little more time.",
		func():
			stage.play(C, ["check_hands", 1.2])
			stage.sweep(Color(0.25, 0.9, 1.0, 0.4))
			for i in 3:
				stage.open_drawer(i, 0.8)
			stage.set_chaos(0)
			stage.formation("desk")
			sfx("whoosh"),
		1.8,
		func():
			for i in 3:
				stage.open_drawer(i, 0.0),
		"Vig: Everything back in the cabinet. Gently.",
	])
	cinema(false)
	carry = 0
	dress("end")
	await card("SHIPPED", "Four incidents closed", "Turns taken: %d\nSHIP ITs: %d\nFights lost: %d\nTime: %s" % [stats.turns, stats.ship_its,
		stats.mistakes, _mmss(stats.total)], [["on", "Continue"]], Hud.GREEN)

# ---------------------------------------------------------------- beat 7: the label

func ending() -> void:
	cinema(true)
	dress("end")
	stage.shot("ending", 0.1)
	await scene([1.2, "Quiet again. Almost.",
		func():
			stage.open_drawer(0, 0.3)
			stage.rattle_cabinet(0.25)
			sfx("creak")
			stage.watch(Stage.CAB + Vector3(0, 0.4, 0))
			stage.shot("cabinet", 1.2),
		1.0,
		"Vig: Don't touch it.",
		func(): stage.go(B, "cab_side", true),
		2.8,
		func():
			stage.place(B, "cab_side")
			stage.shot("label", 0.7)
			stage.play(B, ["sticker", 0.9])
			stage.qa_label.show()
			sfx("stamp", 1.3),
		0.9,
		"Blitzo: Working as intended.",
		func():
			stage.open_drawer(0, 0.45)
			stage.rattle_cabinet(0.15),
		0.8,
	])
	stage.place(B, "cab_side")
	stage.qa_label.show()
	stage.open_drawer(0, 0.45)
	cinema(false)
	_save(false)
	var id: String = await card("EPISODE COMPLETE", "Total Foxup · We Come in Peace (Probably)",
		"A 3i’d Fox Studios game.\nBuilt by a small studio with AI collaborators; the game page says who did what.\nThe cabinet will return. Tomorrow, in fact.",
		[["campaign", "Begin the campaign"], ["again", "Play again"], ["to_title", "Title screen"]], Hud.GOLD, true)
	chapter = "opening"
	carry = 0
	stats = fresh_stats()
	_save(false)
	await _settle_save()
	if id == "campaign":
		dead = true
		get_tree().change_scene_to_file("res://campaign/campaign.tscn")
		return
	_reload("resume" if id == "again" else "title")
