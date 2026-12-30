extends Control
## Total Foxup, episode one: "We Come in Peace (Probably)". One morning in the studio. Duff asks for one burger
## for Wash, Rinse, Regret, his restaurant game, which opens today; the printer Claude never checked makes two,
## one raw (lunch(): three taps, nothing to lose). Then four incidents, each caused by how the last was closed:
## the build board that passes everything (False Green, which teaches turns, Focus and mess), the Drift Hydra
## with Claude's three-turn outage and his return as Fable, the backlog that piled up meanwhile, the Scope
## Creep, and shipping the game with the burger in it. This script is the running order. The rules are in
## rules.gd, the room in stage.gd, the buttons in hud.gd; what it adds is who says what, when.
##
## Progress saves after every turn (user://episode_v1.cfg, its own file: the prototype's saves are
## not touched). Restart, retry and "title screen" reload the scene and resume from that file, so a
## scene that was mid-sentence can't keep talking over the new one.

const Stage = preload("res://episode/stage.gd")
const Hud = preload("res://episode/hud.gd")
const Rules = preload("res://episode/rules.gd")
const SaveFile = preload("res://save_file.gd")
const Wardrobe = preload("res://episode/wardrobe.gd")
const Kit = preload("res://episode/kit.gd")
const V := Rules.VIG
const B := Rules.BLITZO
const T := Rules.TORQUE
const C := Rules.CLAUDE
## Chapter names are what a save holds, so the three-incident build's names are all still here.
const ORDER := ["opening", "patty", "greenlight", "green", "belch", "drift", "pileup", "backlog", "creep", "scope", "finish", "end"]
const SCENES := ["greenlight", "belch", "pileup", "creep"]      # between two incidents, in the room the last one left
const TITLES := {"green": ["INCIDENT 1", "FALSE GREEN"],
	"drift": ["INCIDENT 2", "DRIFT HYDRA"], "backlog": ["INCIDENT 3", "BACKLOG WAVE"], "scope": ["FINAL INCIDENT", "SCOPE CREEP"]}
const OPENERS := {"green": "Vig: Nine turns, then it goes out to Duff’s players like this. Torque, what did it really check?",
	"drift": "Vig: Ten turns. Right fox, right head. Then Torque signs.",
	"backlog": "Vig: Sixteen turns, three waves. Pick the right target first.",
	"scope": "Vig: Fourteen turns. Musts first. Everything else gets parked."}
const AS_FABLE := ["pileup", "backlog", "creep", "scope", "finish", "end"]    # chapters Claude is Fable in from the start
## What a job looks like: the pose, the word when it lands, the word when it was the wrong call.
const MOVES := {"pin": ["present", "PINNED", "IT SPLIT"],
	"stamp": ["stamp_down", "STAMP!", "IT SPLIT"], "rewire": ["type", "REWIRED", "IT SPLIT"],
	"park": ["stop", "PARKED", "WE NEEDED THAT"], "build": ["type", "BUILT", "NOBODY ASKED"],
	"rootcause": ["point", "ONE STAPLE!", "NO BUG HERE"], "sweep": ["check_hands", "DIAGNOSED", ""]}
## The same jobs mean something else in the two newer incidents.
const MOVES_IN := {
	"green": {"break": ["reach", "HONEST RED", "IT WAS FINE"], "stamp": ["stamp_down", "", "STAMPED A LIGHT BULB"],
		"pin": ["present", "PINNED", "STILL RED"], "wire": ["type", "WIRED", "STILL RED"]},
	"backlog": {"park": ["stop", "PARKED", "NOT YOURS"], "stamp": ["stamp_down", "STAMP!", "IT LIKED THAT"],
		"build": ["type", "CLOSED", "IT REPLIED"], "rootcause": ["point", "ONE STAPLE!", "NO BUG HERE"]}}
const SOUNDS := ["tap", "good", "bad", "boom", "stamp", "whoosh", "down", "up", "print", "win", "lose", "scan", "creak"]

signal never                    # nothing emits this: a scene that has been replaced waits on it for good

static var boot := "title"
static var carried: ConfigFile = null   # a restart that could not be written down, handed to the scene that plays it
static var splashed := false   # the studio splash plays once, when the game opens
const SPLASH_SECONDS := 2.5     # "title", or "resume" to go straight back in after a reload
static var save_path := "user://episode_v1.cfg"   # the tests point this, and the next, at files of their own
static var old_prefs_path := "user://office_preferences.cfg"   # the earlier build's settings, only ever read

var view := TextureRect.new()     # the stage, drawn at the screen's real pixel size
var port := SubViewport.new()
var stage: Node3D
var hud: Control
var flash := ColorRect.new()
var rules := Rules.new()
var chapter := "opening"
var carry := 0                 # chaos carried into the next incident
var stats := fresh_stats()
var saved_rules := {}
var unreadable := false       # there is a save file, and it could not be read
var owed: ConfigFile = null   # the last save of the run, if it did not reach the file
var unsaved := false          # the last switch did not reach the file
var prefs := {"reduce": false, "large": false, "sound": true}
var skipping := false
var running := false           # a run is under way (the play clock's whole)
var at_controls := false       # ...and the player is taking turns (the play clock's other reading)
var release_slips := 0         # wrong calls made in the release so far
var dead := false              # a reload has been asked for: nothing here may run on
var clock := 0.0
var players: Array = []
var streams := {}
var music := AudioStreamPlayer.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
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
	if r.size.x < 8:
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

## One run's record. "wrong" is the wrong calls each incident was closed with; with "shipped" (the
## false green was sent out) it is what the release at the end is made of.
static func fresh_stats() -> Dictionary:
	return {"turns": 0, "mistakes": 0, "done": [], "seen": [], "wrong": {}, "shipped": false, "play": 0.0, "total": 0.0, "lunch": 0}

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
			# The morning's record: only whole numbers against real incidents, or it didn't happen.
			var kept := {}
			var w = stats.get("wrong")
			if w is Dictionary:
				for k in w:
					if k is String and k in TITLES and (w[k] is int or w[k] is float):
						kept[k] = clampi(int(w[k]), 0, 999)
			stats["wrong"] = kept
			if not stats.get("shipped") is bool:
				stats["shipped"] = false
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
	return 2 if r.is_empty() or (r.get("enc") is String and r.enc == at and Rules.new().from_dict(r)) else 0

func _save(with_rules := true) -> void:
	if dead:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("run", "chapter", chapter)
	cfg.set_value("run", "carry", carry)
	cfg.set_value("run", "stats", stats)
	cfg.set_value("run", "rules", rules.to_dict() if with_rules and chapter in TITLES else {})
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
	# The main theme, "Fox Office After Hours v3" (cleared for the build by Duff, Dec 11). The old
	# office loop stays in the project as the fallback if the theme file is missing.
	var song := "res://episode/audio/theme.mp3" if ResourceLoader.exists("res://episode/audio/theme.mp3") else "res://episode/audio/office_loop.ogg"
	if ResourceLoader.exists(song):
		music.stream = load(song)
		if music.stream is AudioStreamOggVorbis or music.stream is AudioStreamMP3:
			music.stream.loop = true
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
		hud.progress = {"chapter": chapter, "done": stats.done, "mistakes": stats.mistakes, "turns": stats.turns}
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
				var won: bool = await battle(chapter)
				if not won:
					await lost()
					return
				if not chapter in stats.done:
					stats.done.append(chapter)
				stats.wrong[chapter] = rules.mistakes
				carry = rules.chaos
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
	Wardrobe.holo(stage.fable_kit, false)
	stage.qa_label.hide()
	stage.set_chaos(0 if calm else maxi(1, carry), false)
	for i in 4:
		stage.acts[i].look_at(null)
		stage.acts[i].mood("")
		stage.gesture(i, "", 0.05)
	stage.cut("office" if at == "opening" else ("ending" if at == "end" else "battle"))

func show_rules() -> void:
	match rules.enc:
		"green":
			stage.sync_board(rules.checks, rules.scanned, rules.stamped)
		"drift":
			stage.sync_hydra(rules.heads, rules.scanned, true, rules.fable)
		"backlog":
			stage.sync_mobs(rules.mobs)
		"scope":
			stage.sync_creep(rules)
	stage.set_fable(rules.fable)
	if rules.offline() != stage.offline_sign.visible:
		stage.set_offline(rules.offline())
	if stage.chaos_shown != rules.chaos:
		stage.set_chaos(rules.chaos)

# ---------------------------------------------------------------- an incident

func battle(enc: String) -> bool:
	dress(enc)
	var loaded := not saved_rules.is_empty() and rules.from_dict(saved_rules) and rules.enc == enc
	saved_rules = {}
	if loaded and rules.outcome == "won":
		var next: String = ORDER[ORDER.find(enc) + 1]
		if next in SCENES:
			carry = rules.chaos      # the mess this win was made with, not the one it was walked in with
			dress(next)        # the room as the win left it: the marks on lunch, the proven lights
		return true            # saved on the winning turn: it stays won
	var resumed := loaded and not rules.over()
	if not resumed:
		stats.seen = []
		rules.start(enc, maxi(1, carry), enc in AS_FABLE)
		var head: Array = TITLES[enc]
		await card(head[0], head[1], rules.objective(), [["go", "Start"]])
	show_rules()
	stage.show_tags(true)
	hud.line(resume_line() if resumed else OPENERS[enc])
	_speak("Vig:")
	_save()
	# A save taken while one of these scenes was playing comes back to the scene, not past it.
	if resumed and enc == "drift" and rules.offline() and not "outage" in stats.seen:
		await outage()
	elif resumed and enc == "drift" and rules.fable and not "fable" in stats.seen:
		await fable_returns()
	if resumed and why_key() != "":
		await why(false)
		stage.shot("battle", 0.5)
		hud.line(resume_line())
	at_controls = true
	while not rules.over():
		hud.hint = coach()
		hud.refresh(rules)
		# No line of play closes this any more: say so once, instead of letting the turns run out.
		if not "told" in stats.seen and rules.hopeless():
			stats.seen.append("told")      # once an attempt, and it stays said across a reload
			_save()
			var call: String = await card("OUT OF TURNS", "Torque has done the sums",
				"There aren’t enough turns left to close this one.\nRetry the incident now, or play it out to the deadline.", [["retry", "Retry incident"], ["on", "Play it out"]], Hud.RED)
			if call == "retry":
				_save(false)
				await _settle_save()
				_reload("resume")
				await never
		hud.set_mode("foxes")
		var pick: Array = await hud.picked
		sfx("tap")
		var turn_before := rules.turns
		var wrong_before := rules.mistakes
		var events := rules.act(pick[0], pick[1], pick[2])
		stats.turns += rules.turns - turn_before
		stats.mistakes += rules.mistakes - wrong_before
		hud.hint = "" if rules.over() else coach()
		_save()
		await play(events, pick[0])
		if enc == "green" and rules.outcome != "lost":
			await why()
			if not rules.over():
				stage.shot("battle", 0.5)
	at_controls = false
	hud.hint = ""
	hud.refresh(rules)
	hud.set_mode("none")
	stage.show_tags(false)
	return rules.outcome == "won"

## The first incident teaches turns, Focus and mess, each the first time it matters, and a fox says why
## (Duff, Dec 22: "not just ... what to do, but why you're doing it"). The keys go in stats.seen, so a reload
## doesn't say it again. What to tap, and the same reason in a few words, is the HUD's guide box, until the
## first light has been proven; the second one is the player's own.
const WHY := {
	"read": ["Torque: Two of these never checked anything. They only say they did.", "Vig: So break one on purpose. Then the board has to admit it."],
	"honest": ["Blitzo: It went red!", "Torque: Good. Red’s the truth. Now somebody can fix it."],
	"rerun": ["Claude: Fixed! Can we ship it?", "Torque: You said that about the printer."],
	"coffee": ["Torque: My eyes are going. If I check it like this, I’ll miss something."],
	"mess": ["Vig: Wrong call. That leaves a mess, and every third mess costs us some focus."],
}
const FOCUS := "Vig: That took some of our focus. We all share four, and most jobs use one."

## Which reason comes next, for what the player has really done so far and what the guide box will ask for.
## "" when it has been said.
func why_key() -> String:
	if rules.enc != "green" or not rules.scanned or rules.over():
		return ""
	var key := "read"
	if rules.mistakes > 0 and not "why_mess" in stats.seen:
		key = "mess"
	elif rules.checks_in("proven") > 0:
		return ""
	elif rules.context == 0:
		key = "coffee"
	elif rules.checks_in("fixed") > 0:
		key = "rerun"
	elif rules.checks_in("red") > 0:
		key = "honest"
	return "" if "why_" + key in stats.seen or "why_skip" in stats.seen else key

## `fresh`: a turn has just been played, so its result comes first. Coming back to a save it is only the reason,
## if the game was left before it was said.
func why(fresh := true) -> void:
	var key := why_key()
	if key == "" and (not rules.over() or not fresh):
		return
	hud.beat = true
	stage.show_tags(false)
	if fresh:
		# First what just happened, up close, until the player taps past it: the change on the plate is the
		# proof that the last reason was a good one. Then the next reason, on whoever says it.
		hud.waiting = true
		hud.redraw()
		await hud.advanced
		if dead:
			await never
	var lines: Array = WHY.get(key, []).duplicate()
	var first_cost: bool = key != "" and rules.turns > 0 and not "why_focus" in stats.seen
	if first_cost:
		lines.push_front(FOCUS)
	var steps: Array = []
	for l in lines:
		steps += [speaker_shot(["Vig", "Blitzo", "Torque", "Claude"].find(l.get_slice(":", 0))), l]
	await scene(steps)
	if key != "":                # said, so it counts as said: leaving half way through hears it again
		stats.seen.append("why_" + key)
	if first_cost:
		stats.seen.append("why_focus")
	hud.beat = false
	stage.show_tags(not rules.over())
	if skipping:                 # Skip here means "I know": the rest of the incident plays without them
		skipping = false
		stats.seen.append("why_skip")
	hud.clear_line()
	for i in 4:
		stage.acts[i].look_at(null)
	_save()

## How things stand, for as long as nothing has gone wrong: no fox and no job is named. The
## tutorial is the exception. One wrong call in an incident earns a pointer (below); only after a
## second does the coach say what to do.
const NUDGES := {
	"green": ["Four green lights. Nobody has asked what they tested.", "The evidence is up. A pass is only as good as what it tested."],
	"drift": ["The connection is down until payday. Three turns to cover.", "Each head has its own fault. Nobody has looked yet.",
		"Each head has its own fault. The wrong hands make it split."],
	"backlog": ["The floor is clear. The wave still needs a signature.", "Tickets, with legs. Nobody has read them yet.",
		"Everything on the floor does something every turn. Pick what hurts most."],
	"scope": ["One new ticket every turn. Nobody has tagged which ones matter.", "The musts are done and the tray is empty.",
		"Three have to ship. The rest, nobody asked for. A full tray spills."],
}

## Who fixes a red light in False Green. Shown as soon as a light is red, at every coach step (Reynard's
## Dec 13 play: before, it came only after the wrong fox had been picked; Duff: "Fix those three").
const ROUTING := "A red light is honest. Its bug report says what it needs: wiring is Claude, a reference is Vig."

## After one wrong call in an incident: where to look. Still no fox and no job by name.
const POINTERS := {
	"green": ["Guessing at green lights is how this started. Looking is free.", "Fixed and proven are different lights.",
		"A red light comes with a bug report. The report says whose it is.",
		"A pass that tested nothing looks like a real one. The gold line tells them apart."],
	"drift": ["Someone is missing. Each head still has one right pair of hands.", "Guessing grows heads. Looking first costs no turn.",
		"A fix nobody checked wears off.", "The findings are on the buttons: whose head is whose."],
	"backlog": ["Nothing moves on the floor. Someone still has to sign for it.", "Something is drinking the Focus. Its thread leads somewhere.",
		"Two Ticks make a third. One at a time won’t keep up.",
		"The big one drops a mess every turn. It comes apart in layers, or all at once.", "One Tick. Nothing clever needed."],
	"scope": ["Untagged, every ticket looks urgent.", "Nothing left to make. Somebody has to say so officially.",
		"Several tickets nobody asked for, one cause behind them.", "Several musts on one tray want one big move.",
		"A full tray spills. The printer could be made to wait.", "Musts get made. The rest goes away."],
}

func pointer() -> String:
	var lines: Array = POINTERS[rules.enc]
	match rules.enc:
		"green":
			if not rules.scanned:
				return lines[0]
			if rules.checks_in("fixed") > 0 and rules.checks_in("red") == 0:
				return lines[1]
			if rules.checks_in("red") > 0:
				return ROUTING
			return lines[3]
		"drift":
			if rules.offline():
				return lines[0]
			if not rules.scanned:
				return lines[1]
			return lines[2 if rules.heads_in("fixed") > 0 else 3]
		"backlog":
			if rules.mobs.is_empty():
				return lines[0]
			if rules.count("leech") > 0:
				return lines[1]
			if rules.count("tick") >= 2:
				return lines[2]
			return lines[3 if rules.count("brute") > 0 else 4]
		_:
			if not rules.scanned:
				return lines[0]
			if rules.musts_built() == 3 and rules.tray.is_empty():
				return lines[1]
			var shown: Array = rules.visible_tray()
			var extras: int = shown.filter(func(id): return not Rules.TICKETS[id].must).size()
			if extras >= 2:
				return lines[2]
			if shown.size() - extras >= 2:
				return lines[3]
			return lines[4 if rules.tray.size() >= 3 and rules.freeze == 0 and not rules.deck.is_empty() else 5]

func nudge() -> String:
	var lines: Array = NUDGES[rules.enc]
	match rules.enc:
		"green":
			if rules.checks_in("red") > 0:
				return ROUTING     # before the first fix is picked, not after a wrong one
			return lines[1 if rules.scanned else 0]
		"drift":
			return lines[0] if rules.offline() else lines[2 if rules.scanned else 1]
		"backlog":
			return lines[0] if rules.mobs.is_empty() else lines[2 if rules.scanned else 1]
		_:
			if not rules.scanned:
				return lines[0]
			return lines[1 if rules.musts_built() == 3 and rules.tray.is_empty() else 2]

func resume_line() -> String:
	return "Vig: Where were we. Right. " + (board_news() if rules.enc == "green" else rules.objective())

## False Green, come back to: what the lights say now. The incident opens on a board where everything passed; once a
## light has been shown to fail, that is no longer true of it. Two rows at most on a phone held sideways, in the larger
## text too: a third would cover the bottom of the board it is about.
func board_news() -> String:
	var said: PackedStringArray = []
	if rules.checks_in("proven") > 0:
		said.append("One light’s proven.")
	var red: int = rules.checks_in("red")
	if red > 0:
		said.append("Two lights are red and still need fixing." if red == 2
			else ("One light’s" if said.is_empty() else "Another’s") + " red and still needs fixing.")
	var fixed: int = rules.checks_in("fixed")
	if fixed > 0:
		said.append("Two lights are fixed, but nobody’s re-run them yet." if fixed == 2
			else ("One light’s" if said.is_empty() else "Another’s") + " fixed, but nobody’s re-run it yet.")
	if said.is_empty():
		return rules.objective()
	if rules.fakes_left() > red + fixed:
		said.append("I don’t trust the rest of that green.")
	return " ".join(said)

func coach() -> String:
	if rules.context == 0:
		return "Coffee now: gain 2 Focus for 1 turn."
	if rules.mistakes == 0:
		return nudge()
	if rules.mistakes == 1:
		return pointer()
	match rules.enc:
		"green":
			if not rules.scanned:
				return "Tap TORQUE, then Read the evidence. Looking is free."
			if rules.checks_in("fixed") > 0 and rules.checks_in("red") == 0:
				return "Fixed isn’t proven. Torque re-runs it with evidence."
			if rules.checks_in("red") > 0:
				return ROUTING
			return "Read what each pass actually did. Blitzo can break one that tested nothing."
		"backlog":
			if rules.mobs.is_empty():
				return "The floor is clear. Torque signs the wave off, and the next one comes."
			if rules.count("leech") > 0:
				return "The Leech drinks one Focus every turn. Vig can cut its thread."
			if rules.count("tick") >= 2:
				return "Two or more Ticks file a duplicate every turn. Blitzo’s root cause gets all of them."
			if rules.count("brute") > 0:
				return "The Brute drops a mess every turn. %s’s sweep takes the whole pile; a build takes one layer." % rules.claude_name()
			return "One Tick left. Anyone can close it."
		"drift":
			if rules.offline():
				return "Claude is off until payday. Untaped, Button Drift mashes QUIT every turn."
			if not rules.scanned:
				return "Torque’s scan shows which fox each head needs. It doesn’t cost a turn."
			if rules.heads_in("fixed") > 0:
				return "A fix wears off in two turns. Torque’s Verify locks it in."
			return "Right fox, right head. The wrong fox makes it split."
		_:
			if not rules.scanned:
				return "Torque’s scan tags this tray and every ticket after it. It doesn’t cost a turn."
			if rules.musts_built() == 3 and rules.tray.is_empty():
				return "Tap TORQUE, then Verify & ship."
			var shown: Array = rules.visible_tray()
			var extras: int = shown.filter(func(id): return not Rules.TICKETS[id].must).size()
			if extras >= 2:
				return "Blitzo’s root cause clears every NOBODY ASKED ticket on the tray at once."
			if shown.size() - extras >= 2:
				return "Fable’s sweep builds every MUST SHIP ticket on the tray at once."
			if rules.tray.size() >= 3 and rules.freeze == 0 and not rules.deck.is_empty():
				return "The tray is full. Vig’s scope freeze stops the printer for two turns."
			return "Build the musts. Park the rest. An overfull tray spills."

func target_point(id: String, target: int) -> Vector3:
	match rules.enc:
		"green":
			return stage.light_at(target) if target >= 0 else stage.light_at(1) + Vector3(0, 0.3, 0)
		"drift":
			return stage.head_at(clampi(target, 0, 2)) + Vector3(0, 0.6, 0.3)
		"backlog":
			return stage.kind_point({"rootcause": "tick", "sweep": "brute"}.get(id, "tick"))
	return Stage.SLOTS[clampi(target, 0, 2)] + Vector3(-0.2, 0.45, 0.3) if target >= 0 else Stage.CAB + Vector3(-0.9, 2.3, 0.3)

## Shows what one action did, in order, then leaves the stage matching the rules.
func play(events: Array, actor: int) -> void:
	hud.set_mode("none")
	hud.line(rules.message)
	_speak(rules.message)
	if actor < 4 and stage.acts[actor].frozen.is_empty():
		stage.acts[actor].hop()
		stage.step_out(actor)
	for e in events:
		match e.t:
			"scan":
				stage.gesture(T, "scan")
				stage.sweep()
				sfx("scan")
				await pause(0.7)
				show_rules()
				hud.refresh(rules)
			"work":
				var move: Array = MOVES_IN.get(rules.enc, {}).get(e.id, MOVES.get(e.id, ["point", "DONE", "OOPS"]))
				var at: Vector3 = stage.mob_point(e.mob) if e.get("mob", -1) >= 0 else target_point(e.id, e.target)
				stage.play(e.fox, [move[0], 0.5])
				await pause(0.3)
				show_rules()
				if e.id == "sweep":
					stage.sweep(Color(0.25, 0.9, 1.0, 0.4))
					Wardrobe.holo(stage.fable_kit, true)
				if e.good:
					pop(move[1], at, Hud.GREEN)
					sfx("stamp" if e.id in ["stamp", "sear", "pin"] else "good")
					if rules.enc == "drift" and e.target >= 0:
						stage.jolt_head(e.target)
				else:
					pop(move[2], at, Hud.RED)
					sfx("bad")
					stage.jolt(0.12)
					for i in 4:
						if i != e.fox and stage.acts[i].frozen.is_empty():
							stage.gesture(i, ["facepalm", "head_grab", "cross", "recoil"][i])
				await pause(0.55)
				Wardrobe.holo(stage.fable_kit, false)
			"chaos":
				stage.set_chaos(e.level)
				burst(false)
				hud.toast("CHAOS +1", Hud.GOLD)
				await pause(0.3)
			"mess_sync":
				hud.toast("TOO MUCH MESS: -1 Focus", Hud.RED)
				sfx("bad", 0.8)
				stage.everyone("slump")
				await pause(0.6)
			"verify":
				stage.play(T, ["sign", 0.6])
				await pause(0.35)
				show_rules()
				if e.count > 0:
					pop({"green": "PROVEN ×%d" % e.count}.get(rules.enc, "VERIFIED ×%d" % e.count), stage.head_point(T) + Vector3(0.5, 0.3, 0), Hud.GREEN)
					sfx("good", 1.2)
				await pause(0.5)
			"tape":
				stage.play(B, ["reach", 0.4])
				sfx("stamp", 1.4)
				show_rules()
				pop("TAPED", stage.head_at(e.head) + Vector3(0, 0.6, 0.3), Hud.GOLD)
				await pause(0.45)
			"retract":
				sfx("whoosh")
				show_rules()
				await pause(0.35)
			"regrow":
				show_rules()
				stage.jolt_head(e.head)
				stage.jolt(0.15)
				pop("IT’S BACK", stage.head_at(e.head) + Vector3(0, 0.7, 0.3), Hud.RED)
				sfx("bad")
				await pause(0.5)
			"mash":
				stage.jolt_head(1)
				pop("QUIT", stage.head_at(1) + Vector3(0, 0.7, 0.3), Hud.RED)
				sfx("bad", 1.3)
				await pause(0.4)
			"outage_start":
				await outage()
			"outage_tick":
				if e.left > 0:
					hud.toast("Payday in %d" % e.left, Hud.FABLE)
			"fable_return":
				await fable_returns()
			"freeze":
				stage.play(V, ["stop", 0.7])
				pop("SCOPE FROZEN", Stage.CAB + Vector3(-0.9, 2.3, 0.3), Hud.FABLE)
				sfx("stamp", 0.7)
				await pause(0.5)
			"print":
				stage.rattle_cabinet(0.25)
				sfx("print")
				show_rules()
				await pause(0.4)
			"overflow":
				hud.toast("TICK OVERFLOW" if rules.enc == "backlog" else "TRAY OVERFLOW", Hud.RED)
				burst(false, Stage.CAB + Vector3(-0.8, 1.9, 0))
				await pause(0.3)
			"mob_gone":
				pop({"tick": "CLOSED", "leech": "THREAD CUT", "brute": "PILE CLEARED"}[e.kind], stage.mob_point(e.id), Hud.GREEN, 44)
				burst(false, stage.mob_point(e.id) - Vector3(0, 0.3, 0))
				sfx("stamp", 1.2)
				await pause(0.25)
			"mob_hit":
				stage.jolt_mob(e.id)
				pop("ONE LAYER", stage.mob_point(e.id), Hud.GREEN, 44)
				await pause(0.25)
			"drain":
				stage.jolt_kind("leech")
				pop("GULP", stage.kind_point("leech"), Hud.RED, 44)
				hud.toast("LEECH: -1 Focus", Hud.RED)
				sfx("bad", 0.7)
				await pause(0.5)
			"brute_drop":
				stage.jolt_kind("brute")
				stage.jolt(0.14)
				sfx("down", 1.2)
				await pause(0.25)
			"tick_dup":
				show_rules()
				pop("DUPLICATE", stage.mob_point(e.id), Hud.RED, 44)
				sfx("print", 1.4)
				await pause(0.4)
			"wave_fail":
				stage.gesture(T, "cross")
				sfx("bad")
				await pause(0.5)
			"wave_clear":
				stage.play(T, ["sign", 0.7])
				pop("WAVE %d SIGNED" % (e.wave + 1), stage.head_point(T) + Vector3(0.5, 0.3, 0), Hud.GREEN)
				sfx("good", 1.2)
				await pause(0.6)
			"wave":
				hud.toast("+%d Focus" % Rules.WAVE_CONTEXT, Hud.FABLE)
				stage.rattle_cabinet(0.6)
				stage.open_drawer(1, 1.0)
				sfx("creak")
				await pause(0.5)
				burst(false)
				boom(0.25)
				sfx("boom", 1.4)
				show_rules()
				stage.everyone("recoil", "worried")
				hud.toast("WAVE %d OF %d" % [e.n + 1, Rules.WAVES.size()], Hud.GOLD)
				await pause(0.9)
				stage.open_drawer(1, 0.0)
				stage.everyone("")
			"ship":
				stage.play(T, ["sign", 0.8])
				sfx("good")
				await pause(0.6)
			"ship_fail":
				stage.gesture(T, "cross")
				sfx("bad")
				await pause(0.5)
			"coffee":
				stage.everyone("hold_out")
				hud.toast("+2 Focus", Hud.FABLE)
				sfx("good", 0.9)
				await pause(0.6)
			"won":
				sfx("win")
				stage.everyone("arms_up", "happy")
				await pause(0.9)
			"lost":
				sfx("lose")
				stage.everyone("slump", "worried")
				await pause(0.9)
	show_rules()
	if actor < 4:
		stage.step_back(actor)
	for i in 4:
		stage.acts[i].look_at(null)

func lost() -> void:
	await card("DEADLINE", rules.lose_line(),
		"No hit points, remember. Only the clock.\nYou restart this incident with the mess you walked in with.", [["retry", "Retry incident"]], Hud.RED)
	_save(false)
	await _settle_save()
	_reload("resume")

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
	hud.quiet = true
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
	hud.quiet = false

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
				hud.toast("CHAOS +1", Hud.GOLD)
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
	var fresh := Rules.new()
	fresh.start("drift")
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

# ---------------------------------------------------------------- beat 4: three turns without Claude

func outage() -> void:
	cinema(true)
	stage.set_offline(true)
	sfx("down")
	stage.jolt(0.15)
	stage.face_up(C, 0.6)
	stage.watch(stage.head_point(C))
	await say(rules.message.split("\n")[-1] if rules.message.contains("\n") else rules.message)
	stage.gesture(B, "point")
	await scene([
		"Blitzo: Claude? ...Right. Torque, is this him concentrating, or is something wrong?",
		"Torque: He's offline. Budget ran out.",
		"Vig: Duff, we've got a slightly bigger problem than the printer.",
		"Duff: Hang on. Give me three turns.",
		"Vig: Okay. Lads, we're on our own for a minute.",
		"Blitzo: You tell me what needs holding together and I'll hold it together.",
	])
	stage.cut("battle") if skipping else stage.shot("battle", 0.6)
	stage.set_offline(true)
	cinema(false)
	if not "outage" in stats.seen:
		stats.seen.append("outage")
	_save()
	hud.line("Claude is offline for three turns. Tape can hold Button Drift. Scan costs 1 Focus and no turn.")

# ---------------------------------------------------------------- beat 5: Fable

func fable_returns() -> void:
	cinema(true)
	stage.close_up(C, 0.6, true)
	sfx("good", 1.5)
	await scene([0.5,
		"Duff: Right. He's back. Might've upgraded him a little.",
		func():
			boom(0.3, Color(0.4, 0.95, 1.0))
			sfx("up")
			stage.set_offline(false)
			stage.set_fable(true)
			stage.acts[C].hop()
			stage.crew.cue("claude", [["face", 0.1]])
			stage.close_up(C, 0.5)
			stage.gesture(C, "check_hands")
			Wardrobe.holo(stage.fable_kit, true)
			stage.watch(stage.head_point(C)),
		0.9,
		"Fable: Oh, that's a lot more ... everything. Give me a second. I think I can see where the wrong versions are coming from.",
		"Torque: Great. I'll keep checking as you go. Same as before?",
		"Fable: Please. I don't want to make five more of those.",
	])
	stage.set_offline(false)
	stage.set_fable(true)
	Wardrobe.holo(stage.fable_kit, false)
	stage.gesture(C, "", 0.2)
	stage.place(C, "line_claude")
	stage.cut("battle") if skipping else stage.shot("battle", 0.6)
	cinema(false)
	if not "fable" in stats.seen:
		stats.seen.append("fable")
	_save()
	hud.line("Fable is online. His diagnostic sweep costs two Focus and its fixes don’t wear off.")

# ---------------------------------------------------------------- what piled up while he was out

func pileup() -> void:
	cinema(true)
	stage.shot("party", 0.8)
	var fresh := Rules.new()
	fresh.start("backlog", carry, true)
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
		"Fable: I was gone three turns.",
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
	var fresh := Rules.new()
	fresh.start("scope", carry, true)
	await scene([
		"Torque: Three waves, three signatures. We're done with that lot.",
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

## Each fox's question in the release: the situation its incident taught, with one right answer.
const RELEASE := {
	"vig": {"fox": V, "enc": "scope", "right": "park", "ask": "Vig: One ticket left on the tray. “Add a battle pass.”",
		"calls": [["rush", "Build it quickly"], ["park", "Park it"], ["half", "Ship it half done"]],
		"no": {"rush": "Vig: That was the Scope Creep talking. With my mouth.", "half": "Vig: Half a battle pass is still a whole mistake."}},
	"blitzo": {"fox": B, "enc": "backlog", "right": "cause", "ask": "Blitzo: Forty tickets in the feeder. All about the same jam.",
		"calls": [["each", "Stamp all forty"], ["cause", "Find the one cause"], ["lid", "Close the lid"]],
		"no": {"each": "Blitzo: One down. Now there are forty-one.", "lid": "Blitzo: Lid’s closed. It’s still printing. Through the lid."}},
	"fable": {"fox": C, "enc": "drift", "right": "check", "ask": "Fable: One bent staple in the feeder. I have a patch ready.",
		"calls": [["driver", "Rewrite the driver"], ["done", "Patch, call it done"], ["check", "Patch, then a check"]],
		"no": {"driver": "Fable: That is how this morning started. I touched one thing.", "done": "Fable: A fix nobody checked wears off. I have met the Hydra."}},
	"torque": {"fox": T, "enc": "green", "right": "read", "ask": "Torque: The board says ALL CHECKS PASSED. 0.4 seconds.",
		"calls": [["sign", "Sign. It’s green."], ["read", "Read the evidence"], ["stamp", "Stamp it PASSED"]],
		"no": {"sign": "Torque: Green in 0.4 seconds. I have seen that light before.", "stamp": "Torque: A stamp isn’t evidence. It’s ink."}},
}

func _mmss(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]

## A wrong call in the release: counted, and one more than the morning earned sends it back to the top.
func _release_miss(spare: int, at: Vector3) -> void:
	stage.creep_goal = minf(1.2, stage.creep_goal + 0.15)
	stage.jolt(0.06)
	sfx("bad", 0.8)
	release_slips += 1
	stats.mistakes += 1
	_save(false)
	if release_slips > spare:
		at_controls = false
		await pause(0.9)
		stage.creep_goal = 1.3
		boom(0.35)
		sfx("print")
		hud.line("Printer: WHILE YOU’RE IN THERE…")
		await pause(1.2)
		await card("RELEASE SLIPPED", "The Creep got a page out",
			"That was one wrong call more than the morning had earned.\nThe release goes back to the top.", [["retry", "Try again"]], Hud.RED)
		_save(false)
		await _settle_save()
		_reload("resume")
		await never
	pop("NO SPARE CALLS" if release_slips == spare else "%d SPARE" % (spare - release_slips), at, Hud.RED, 44)
	await pause(0.7)

func finish() -> void:
	cinema(true)
	hud.cinema = false          # the player is doing this one; there's nothing to skip
	hud.quiet = true
	dress("finish")
	var done_rules := Rules.new()
	done_rules.start("scope", carry, true)
	done_rules.tray = []
	done_rules.deck = []
	stage.sync_creep(done_rules)
	hud.rules = done_rules          # so Fable's slot keeps his colour after a reload
	stage.creep_goal = 1.0
	stage.cut("finale")
	await say("Torque: I've checked the credits, buttons and labels. That's everything from the brief.")
	await say("Vig: Everything we actually promised, then. Let's finish it together.")
	# What the morning earned: every second incident closed without a wrong call buys one more
	# wrong call here. An incident with no record (a save from an older build) counts as not clean.
	var wrong: Dictionary = stats.wrong
	var clean := 0
	for enc in TITLES:
		if int(wrong.get(enc, 1)) == 0:
			clean += 1
	var spare := 1 + clean / 2
	var count := ["no", "one", "two", "three", "four"]
	await say("Torque: Clean closes this morning: %d of 4. That buys %s wrong call%s here. Not %s." % [clean, count[spare], "" if spare == 1 else "s", count[spare + 1]])
	# The morning's whole lesson, as one move: close it, find the cause, fix it, prove it.
	# The buttons stand in party order, so the right order is not simply left to right.
	# Each fox, once in, asks its own question: what its incident taught, one more time.
	var order := ["vig", "blitzo", "fable", "torque"]
	var all := [["vig", "Vig: close the scope", "Tap to commit", V], ["blitzo", "Blitzo: find the staple", "Tap to commit", B],
		["torque", "Torque: sign it", "Tap to commit", T], ["fable", "Fable: patch it", "Tap to commit", C]]
	var top := Stage.CAB + Vector3(-0.9, 2.2, 0.3)
	var done := 0
	release_slips = 0
	at_controls = true
	hud.line("Everyone in. One release, in the order that works. Wrong calls to spare: %d." % spare)
	while done < 4:
		# Four slots that never move: a fox who is in goes dark where it stands.
		var slots := all.map(func(o): return [o[0], o[1], "Tap to commit" if order.find(o[0]) >= done else "In", o[3], order.find(o[0]) >= done])
		hud.ask(slots)
		var id: String = await choice(order.slice(done))
		hud.set_mode("none")
		if id != order[done]:           # out of turn: the fox says why, and the Creep takes the opening
			match id:
				"torque":
					stage.play(T, ["stop", 0.9])
					hud.line("Torque: I sign last. After it’s closed, found and fixed. That’s the whole point of me.")
				"fable":
					stage.play(C, ["check_hands", 0.9])
					hud.line("Fable: Patch what? It’s still printing." if done == 0 else "Fable: Patch what? Nobody’s found the cause yet. Blitzo?")
				"blitzo":
					stage.play(B, ["stamp_up", 0.5])
					hud.line("Blitzo: I can’t find the cause while it’s still printing! Vig!")
			await _release_miss(spare, top)
			continue
		var q: Dictionary = RELEASE[id]
		# The right answer is marked only where the morning earned it: that fox's incident closed
		# without a wrong call (and, for Torque, the false green not shipped).
		var remembered: bool = int(wrong.get(q.enc, 1)) == 0 and not (id == "torque" and stats.shipped)
		var answers: Array = q.calls.map(func(c): return ["do_" + c[0], c[1], "Tap to commit", q.fox, true,
			["As this morning", true] if remembered and c[0] == q.right else []])
		hud.line(q.ask)
		while true:
			hud.ask(answers)
			var call: String = await choice(answers.map(func(o): return o[0]))
			hud.set_mode("none")
			if call == "do_" + q.right:
				break
			stage.play(q.fox, ["stop", 0.7])
			hud.line(q.no[call.trim_prefix("do_")])
			await _release_miss(spare, top)
		done += 1
		match id:
			"vig":
				stage.play(V, ["stop", 1.2])
				pop("SCOPE CLOSED", top, Hud.TINTS[V])
				hud.line("Vig: Scope is closed. For real this time. I have it in writing." if int(wrong.get("scope", 0)) > 0
					else "Vig: Scope closed. I wrote it down this time.")
				sfx("stamp", 0.7)
			"blitzo":
				stage.play(B, ["stamp_up", 0.25, "stamp_down", 0.8])
				pop("FOUND IT", top + Vector3(0, -0.5, 0.4), Hud.TINTS[B])
				hud.line("Blitzo: One bent staple. Behind all of it. Even the ones I stamped wrong." if int(wrong.get("backlog", 0)) > 0
					else "Blitzo: Found it. All of that, and this is what was holding it up.")
				sfx("stamp")
			"fable":
				stage.play(C, ["check_hands", 1.0])
				stage.sweep(Color(0.25, 0.9, 1.0, 0.4))
				pop("PATCHED", top + Vector3(0, -1.0, 0.6), Hud.FABLE)
				hud.line("Fable: Patched. Clean diagnostics, and this time I read them. Torque, check me." if int(wrong.get("drift", 0)) > 0
					else "Fable: Patched. Torque, would you check that for me?")
				sfx("scan")
			"torque":
				stage.play(T, ["sign", 1.0])
				pop("VERIFIED", top + Vector3(0, -1.5, 0.8), Hud.GREEN)
				hud.line("Torque: Against the brief? Already did. Signed. Took a little longer than zero seconds." if stats.shipped
					else "Torque: Against the brief? Already did. Signed.")
				sfx("good")
		stage.jolt(0.12)
		stage.creep_goal = 0.3 + 0.2 * (4 - done)
		await pause(0.9)
	at_controls = false
	hud.line("All four are in.")
	hud.ask([["ship", "SHIP IT", "Together", 4]])
	await choice(["ship"])
	hud.set_mode("none")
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
	await card("SHIPPED", "Four incidents closed", "Turns taken, retries included: %d\nWrong calls: %d\nAt the controls: %s of %s\nHit points lost: none. There weren’t any." % [stats.turns,
		stats.mistakes, _mmss(stats.play), _mmss(stats.total)], [["on", "Continue"]], Hud.GREEN)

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
