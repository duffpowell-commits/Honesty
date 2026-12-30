extends Node
## Total Foxup: the campaign. One long run after the prologue episode: pick a lead, give the crew
## their roles, and take the fight to five pairs of the Full Automation, one arc each, with three
## studio days between arcs. This script is the running order and the screens; the rules live in
## state.gd and battle_core.gd, the words in story.gd, the 3D in arena.gd, the fights in battle_view.gd.
##
## Saves after every step (user://campaign_v1.cfg). `autoplay` plays itself start to credits with
## the autoplayer (tests/campaign_autoplay.gd), on the same screens a player taps through.

const D = preload("res://campaign/data.gd")
const UI = preload("res://campaign/ui.gd")
const State = preload("res://campaign/state.gd")
const SaveFile = preload("res://save_file.gd")
const Opening = preload("res://episode/episode.gd")
const Story = preload("res://campaign/story.gd")
const Archive = preload("res://campaign/archive_events.gd")
const Arena = preload("res://campaign/arena.gd")
const Moods = preload("res://campaign/moods.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Auto = preload("res://campaign/autoplayer.gd")
const Acting = preload("res://episode/acting.gd")
const SOUNDS := ["tap", "good", "bad", "boom", "stamp", "whoosh", "down", "up", "print", "win", "lose", "scan", "creak"]
const MUSIC := {"theme": "res://episode/audio/theme.mp3", "field": "res://episode/audio/office_loop.ogg",
	"battle": "res://campaign/audio/battle_loop.ogg", "boss": "res://campaign/audio/boss_loop.ogg"}

signal tapped(id: String)
signal never                    # nothing emits this: a scene that has been replaced waits on it for good
signal shape_changed            # the phone was turned (or the window resized): screens redraw for it

## Sideways screens (wider than 1.15x their height, the episode HUD's rule) lay out on a short wide
## canvas, so a button and a line of text come out the same size on a sideways phone as on an upright
## one: 64 units is 50 px at 844x390 (Duff's floor is 48), and 46 px at 390x844 on the upright canvas.
const TALL_BASE := Vector2i(540, 960)
const WIDE_BASE := Vector2i(900, 500)

static var autoplay := false
static var auto_lead := "vig"
static var auto_speed := 8.0
static var progress: Array = []
static var demo_menus := false           # autoplay shows the command menu briefly (screenshots)
static var linger := 0.0                 # autoplay holds each screen this long (screenshots)
static var start_at := ""                # autoplay starts here: "field" (arc 1) or "days" (after arc 1)          # what autoplay has got through (the test reads it)
static var title_first := false          # autoplay goes through the title, difficulty and lead screens first
static var check_screen: Callable        # tests/campaign_layout.gd: called once each screen is drawn and settled

## The player's settings live in the opening's save file (episode/episode.gd), so a choice made there holds here.
static var prefs_path := "user://episode_v1.cfg"
static var old_prefs_path := "user://office_preferences.cfg"

var state: State
var arena: Arena
var layer := CanvasLayer.new()
var screen := Control.new()
var music := AudioStreamPlayer.new()
var music_key := ""
var players: Array = []
var streams := {}
var prefs := {"sound": true, "reduce": false}
var archive_choice_large := false  # Event 08 reads the opening's Larger Text preference without rewriting it.
var unsaved := false           # the last switch couldn't be written down
var skipping := false
var dialogue_skip_text := "SKIP"
var said := 0                  # lines said without a gesture of their own, so small ones take turns
var clock := 0.0
var redraw := Callable()        # draws the screen being shown again, for the screen's new shape
var say_label: Label            # the line being spoken (it is rebuilt if the phone turns mid-line)
var say_tween: Tween

func _ready() -> void:
	_apply_shape()
	get_window().size_changed.connect(_on_resize)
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
	else:
		_load_prefs()
	_apply_prefs()
	_main.call_deferred()

## What is read here is what a switch goes on from: in a browser it is written with a newer number than either copy had, and
## not at all if another tab has saved since, which could have changed the other switch.
func _load_prefs() -> void:
	var cfg := SaveFile.read(prefs_path, Opening.holds_run)
	if cfg == null:
		# As the opening does: with no save to read, "reduce motion" from the earlier build counts.
		var old := ConfigFile.new()
		if old.load(old_prefs_path) == OK and old.get_value("accessibility", "reduce_motion", false) is bool:
			prefs.reduce = old.get_value("accessibility", "reduce_motion", false)
		return
	var large = cfg.get_value("prefs", "large", false)
	archive_choice_large = large is bool and large
	for key in prefs:
		var v = cfg.get_value("prefs", key, prefs[key])
		if v is bool:          # a save is only a text file
			prefs[key] = v

func _apply_prefs() -> void:
	arena.set_reduced(prefs.reduce)
	UI.still = prefs.reduce
	music.volume_db = -10.0 if prefs.sound else -80.0

func _switch(key: String) -> void:
	prefs[key] = not prefs[key]
	_apply_prefs()
	unsaved = not _save_prefs()

## Puts both settings in the opening's save and leaves the rest of it as it is. That file is also the opening's
## progress, so one that is there but can't be read is never written over, and in a browser the newer of its two
## copies is the one that goes on. False if it wasn't saved.
func _save_prefs() -> bool:
	var cfg := SaveFile.read(prefs_path, Opening.holds_run, false)
	if cfg == null and FileAccess.file_exists(prefs_path):
		return false
	if cfg == null:
		cfg = ConfigFile.new()
	for key in prefs:
		cfg.set_value("prefs", key, prefs[key])
	return SaveFile.write(cfg, prefs_path)

func _settings_screen() -> void:
	while true:
		var words := "Reduce motion: the camera cuts instead of moving, the foxes hold still, and nothing bobs or shakes. Attacks still play."
		if unsaved:
			words += "\n\nThis couldn't be saved, so it lasts until you go back to the title."
		var id := await card("SETTINGS", words,
			[["reduce", "Reduce motion: %s" % ("on" if prefs.reduce else "off")], ["sound", "Sound: %s" % ("on" if prefs.sound else "off")], ["back", "Back"]], "back")
		if id == "back":
			return
		_switch(id)

func _process(delta: float) -> void:
	clock += delta
	if state != null:
		state.data.stats.play += delta / maxf(1.0, Engine.time_scale)

func _exit_tree() -> void:
	get_window().content_scale_size = TALL_BASE

func W() -> float:
	return screen.size.x

func H() -> float:
	return screen.size.y

## Laid out sideways: the screen is wider than 1.15x its height.
func wide() -> bool:
	return W() > H() * 1.15

func _apply_shape() -> void:
	var s := get_window().size
	get_window().content_scale_size = WIDE_BASE if s.x > s.y * 1.15 else TALL_BASE

## The phone turned: new canvas, then the camera's shot and the screen being shown are made again for it.
func _on_resize() -> void:
	_apply_shape()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	arena.reshoot()
	if redraw.is_valid():
		redraw.call()
	shape_changed.emit()

## Shows a screen that can be drawn again: `draw` builds it from scratch for the current shape.
func show_screen(draw: Callable) -> void:
	redraw = draw
	draw.call()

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
		await screen_ready("wait:" + ",".join(ids.slice(0, 3)))
		redraw = Callable()
		return auto_pick if auto_pick != "" else ids[0]
	while true:
		var id: String = await tapped
		if id in ids:
			sfx("tap")
			redraw = Callable()
			return id
	return ""

## Lets the layout check look at a settled screen (and turn the phone, then look again).
func screen_ready(what: String) -> void:
	if check_screen.is_valid():
		await check_screen.call(self, what)

func backdrop(alpha := 0.93) -> void:
	var wall := TextureRect.new()      # the studio's dark panelling
	wall.texture = UI.Plate.WALNUT
	wall.stretch_mode = TextureRect.STRETCH_TILE
	wall.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	wall.modulate = Color(0.15, 0.095, 0.07, alpha)
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(wall)

func tap_button(text: String, rect: Rect2, id: String, color := UI.GOLD, size := 28, enabled := true, skew := -0.18) -> Button:
	var b := UI.button(screen, text, rect, color, size, skew, enabled)
	b.pressed.connect(func(): tapped.emit(id))
	return b

## A card with a title, a body and buttons: [[id, label], ...]. Returns the id tapped.
func card(title: String, body: String, buttons: Array, auto_pick := "", tone := UI.GOLD, choice_font_size := 0) -> String:
	var ids := []
	for b in buttons:
		ids.append(b[0])
	_draw_card(title, body, buttons, tone, true, choice_font_size)
	redraw = func(): _draw_card(title, body, buttons, tone, false, choice_font_size)
	var id := await wait_for(ids, auto_pick)
	UI.clear(screen)
	return id

func _draw_card(title: String, body: String, buttons: Array, tone: Color, animate: bool, choice_font_size := 0) -> void:
	UI.clear(screen)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(dim)
	if choice_font_size > 0:
		_draw_archive_choice_card(title, buttons, tone, animate, choice_font_size)
		return
	if wide():
		_draw_card_wide(title, body, buttons, tone, animate)
		return
	# Many short lines are taller than their letters say: the CLEAR card's last ones went under the buttons.
	var h := maxf(200.0 + buttons.size() * 78.0 + body.length() * 0.35, 76.0 + _body_height(body, W() - 88) + 24.0 + buttons.size() * 78.0 + 14.0)
	var p := UI.panel(screen, Rect2(24, (H() - h) / 2, W() - 48, h), Color(0.07, 0.06, 0.09, 0.96), 0.0, tone)
	UI.label(p, title, Vector2(20, 18), 38, tone, UI.SLANT, W() - 88)
	UI.label(p, body, Vector2(20, 76), 21, UI.CREAM, UI.BODY, W() - 88)
	for k in buttons.size():
		var b: Array = buttons[k]
		var btn := _card_button(b, Rect2(44, (H() - h) / 2 + h - 24 - (buttons.size() - k) * 78, W() - 88, 64), tone if k == 0 else UI.DIM)
		if animate:
			UI.slide_in(btn, Vector2(0, 40), 0.22, k * 0.05)
	if animate:
		UI.pop_in(p, 0.22)

## Event 08 only: give both exact labels the full width of the card, wrap before sizing,
## and reserve enough height for the wrapped text at the selected text size.
func _draw_archive_choice_card(title: String, buttons: Array, tone: Color, animate: bool, font_size: int) -> void:
	var pw := minf(W() - 48.0, 650.0)
	var bw := pw - 48.0
	var title_h := UI.SLANT.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, bw, 38).y
	var bh := UI.MIN_TAP
	for b in buttons:
		bh = maxf(bh, UI.SLANT.get_multiline_string_size(b[1], HORIZONTAL_ALIGNMENT_CENTER, bw - 36.0, font_size).y + 24.0)
	var h := 24.0 + title_h + 20.0 + buttons.size() * (bh + 12.0) - 12.0 + 24.0
	var r := Rect2((W() - pw) / 2.0, (H() - h) / 2.0, pw, h)
	var p := UI.panel(screen, r, Color(0.07, 0.06, 0.09, 0.96), 0.0, tone)
	UI.label(p, title, Vector2(24, 24), 38, tone, UI.SLANT, bw)
	var y := r.position.y + 24.0 + title_h + 20.0
	for k in buttons.size():
		var b: Array = buttons[k]
		var rect := Rect2(r.position.x + 24.0, y, bw, bh)
		var btn := tap_button(b[1], rect, b[0], tone if k == 0 else UI.DIM, font_size)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.clip_text = false
		btn.size = rect.size
		y += bh + 12.0
		if animate:
			UI.slide_in(btn, Vector2(0, 40), 0.22, k * 0.05)
	if animate:
		UI.pop_in(p, 0.22)

## How tall a card's words come out: a Label puts 3 between its lines, which the font's own measure leaves out.
func _body_height(body: String, width: float) -> float:
	if body == "":
		return 0.0
	var tall := UI.BODY.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, width, 21).y
	return tall + 3.0 * maxf(0.0, roundf(tall / UI.BODY.get_height(21)) - 1.0)

## How wide a card's button has to be for its words to stay on one line, full size.
func _answer_width(words: String) -> float:
	return UI.SLANT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 36.0

func _two_lines(words: String, width: float) -> bool:
	return "\n" in words or words.length() > 30 or _answer_width(words) > width

func _card_button(b: Array, rect: Rect2, color: Color) -> Button:
	var two_lines := _two_lines(b[1], rect.size.x)
	var btn := tap_button(b[1], rect, b[0], color, 18 if two_lines else 26)
	if two_lines:
		btn.clip_text = false
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return btn

## Sideways, a card is two columns: the title and words on the left, the buttons stacked on the right
## (in two stacks when there are more than fit one above the other).
func _draw_card_wide(title: String, body: String, buttons: Array, tone: Color, animate: bool) -> void:
	var n := buttons.size()
	# Two-line labels (the studio upgrades) get wider buttons, and every row is as tall as its tallest
	# wrapped label, so a wrapped button can't grow into the one under it. A long answer on one line widens
	# them all just enough to be read whole ("Change the lineup, then retry"); where there's no room it wraps.
	var bw := 300.0
	for b in buttons:
		bw = maxf(bw, 380.0 if _two_lines(b[1], 410.0) else _answer_width(b[1]))
	var cols := 1
	var bh := 64.0
	var step := 74.0
	for attempt in 3:
		bh = 64.0
		for b in buttons:
			var two := _two_lines(b[1], bw)
			bh = maxf(bh, UI.SLANT.get_multiline_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, bw - 36.0, 18 if two else 26).y + 20.0)
		step = bh + 10.0
		cols = maxi(1, ceili(n / float(maxi(1, int((H() - 50.0) / step)))))
		# Keep at least 280 for the title and words; narrow the buttons (then measure again) if needed.
		var room := (W() - 48.0 - 280.0 - 52.0) / cols - 12.0
		if room >= bw:
			break
		bw = maxf(220.0, room)
	var rows := ceili(n / float(cols))
	var pw := minf(W() - 48.0, 420.0 + cols * (bw + 12.0) + 52.0)
	var tw := pw - cols * (bw + 12.0) - 52.0
	var title_h := UI.SLANT.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, tw, 38).y
	var body_h := _body_height(body, tw)
	var btn_h := rows * step - 10.0
	var h := clampf(maxf(18.0 + title_h + 14.0 + body_h + 24.0, btn_h + 40.0), 150.0, H() - 20.0)
	var r := Rect2((W() - pw) / 2.0, (H() - h) / 2.0, pw, h)
	var p := UI.panel(screen, r, Color(0.07, 0.06, 0.09, 0.96), 0.0, tone)
	UI.label(p, title, Vector2(22, 18), 38, tone, UI.SLANT, tw)
	UI.label(p, body, Vector2(22, 18 + title_h + 14), 21, UI.CREAM, UI.BODY, tw)
	var bx := r.position.x + 30.0 + tw
	var by := r.position.y + (h - btn_h) / 2.0
	for k in n:
		var c := k / rows
		var row := k % rows
		var btn := _card_button(buttons[k], Rect2(bx + c * (bw + 12.0), by + row * step, bw, bh), tone if k == 0 else UI.DIM)
		if animate:
			UI.slide_in(btn, Vector2(40, 0), 0.22, k * 0.05)
	if animate:
		UI.pop_in(p, 0.22)

# ---------------------------------------------------------------- the running order

func _main() -> void:
	play_music("theme")
	arena.go_studio()
	var loaded := State.load_run()
	if autoplay and title_first:
		State.erase()
		loaded = {}
		while state == null:
			await _title(loaded)
		state.data.lead = auto_lead
	elif autoplay:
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
				await roles_screen("Each job has its own moves. The Harness stays back and keeps watch. Not sure? This line-up works.")
				state.data.step = "tutorial"
			"tutorial":
				if state.won_here().is_empty():
					await story(Story.TUTORIAL_PRE)
				state.data.field = {"hooks": {"lint": true, "guard": true, "budget": true}}
				if not await fight([["tick", 1], ["flaky", 1]], 11, false, "battle", true):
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
				arena.go_studio(state.data.arc + 1)      # every outro is told back at the studio
				await story(Story.ARC[state.data.arc].outro)
				if state.data.arc < D.ARCS.size() - 1:
					state.start_days()
					state.data.step = "days"
				else:
					state.data.step = "finale"
			"days":
				if not await days():
					return
				state.start_arc(state.data.arc + 1)
				state.data.step = "arc_intro"
			"finale":
				arena.go_studio(_arcs_won())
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
				if await _leave():
					return

## The title is up and nothing is being played: the only place the updater may speak.
var titled := false
func on_title() -> bool:
	return titled

func _title(loaded: Dictionary) -> void:
	UI.clear(screen)
	arena.hide_foxes()
	_title_crew()
	var ids := ["new", "prologue"]
	if not loaded.is_empty():
		ids.append("continue")
	show_screen(func(): _draw_title(not loaded.is_empty()))
	titled = not autoplay
	var id := await wait_for(ids)
	titled = false
	match id:
		"continue":
			state = State.new(loaded)
		"prologue":
			get_tree().change_scene_to_file("res://episode/episode.tscn")
			await never          # this scene has left the tree: nothing here may run on (a web build crashes on it)
		"new":
			if not loaded.is_empty():
				if await card("START OVER?", "This erases the campaign save.", [["yes", "Erase and start"], ["no", "Keep it"]], "", UI.RED) != "yes":
					return
			var diff := await card("DIFFICULTY", "Safe Mode: for the story.\nNormal: read the weakness chart and it rewards you.\nCrunch: every wasted turn hurts.\nYou can drop to Safe Mode after any loss.",
				[["normal", "Normal"], ["safe", "Safe Mode"], ["hard", "Crunch"]])
			var lead := await lead_screen()
			state = State.new(State.fresh(lead, diff))

## The crew's picture on the title. Sideways they stand in a row; upright a row that wide has no room for its ends, so
## they stand closer, three behind and two in front.
func _title_crew() -> void:
	var spots := [Vector3(-2.4, 0, 0.6), Vector3(-1.2, 0, 0.85), Vector3(0, 0, 0.95), Vector3(1.2, 0, 0.85), Vector3(2.4, 0, 0.6)]
	if not wide():
		spots = [Vector3(-1.3, 0, 0.3), Vector3(-0.68, 0, 1.6), Vector3(0, 0, 0.1), Vector3(0.68, 0, 1.6), Vector3(1.3, 0, 0.3)]
	for k in D.FOXES.size():
		arena.add_fox(D.FOXES[k], spots[k], 0.0)
		arena.pose(D.FOXES[k], ["cross", "hero", "scan", "think", "steeple"][k])
	if wide():
		arena.frame(Vector3(0, 1.6, 6.5), Vector3(0, 1.05, 0), 0.0, 64)
	else:
		arena.frame(Vector3(0, 3.3, 7.6), Vector3(0, 0.75, 0.6), 0.0, 30)
	arena.last_shot = _title_crew         # the phone turned: stand them the other way

func _draw_title(has_save: bool) -> void:
	UI.clear(screen)
	if not wide():
		UI.logo(screen, W() / 2.0, 24, minf(W() - 40.0, 420.0))
		UI.panel(screen, Rect2(W() / 2.0 - 200.0, 156, 400, 78), UI.INK, -0.12)
		UI.label(screen, "THE FULL AUTOMATION", Vector2(0, 165), 30, UI.CREAM, UI.SLANT, W(), HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(screen, "A campaign in five arcs", Vector2(0, 202), 18, UI.GOLD, UI.BODY, W(), HORIZONTAL_ALIGNMENT_CENTER)
		var y := H() - 330
		if has_save:
			tap_button("CONTINUE", Rect2(60, y, W() - 120, 64), "continue", UI.GOLD, 30)
			y += 78
		tap_button("NEW CAMPAIGN", Rect2(60, y, W() - 120, 64), "new", UI.CREAM if has_save else UI.GOLD, 30)
		tap_button("PROLOGUE: THE MORNING", Rect2(60, y + 78, W() - 120, 64), "prologue", UI.DIM, 24)
		return
	# Sideways: the name across the top, the crew in the middle, the buttons in a row along the bottom.
	UI.logo(screen, W() / 2.0, 2, 268)
	# On one line: under it, the second one ran across Torque's head.
	var name_w := UI.SLANT.get_string_size("THE FULL AUTOMATION", HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var line_w := name_w + 22.0 + UI.BODY.get_string_size("A campaign in five arcs", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	UI.panel(screen, Rect2((W() - line_w) / 2.0 - 20.0, 95, line_w + 40.0, 38), UI.INK, -0.12)
	UI.label(screen, "THE FULL AUTOMATION", Vector2((W() - line_w) / 2.0, 100), 26, UI.CREAM, UI.SLANT)
	UI.label(screen, "A campaign in five arcs", Vector2((W() - line_w) / 2.0 + name_w + 22.0, 104), 18, UI.GOLD, UI.BODY)
	var row := [["new", "NEW CAMPAIGN", UI.CREAM if has_save else UI.GOLD, 28], ["prologue", "PROLOGUE: THE MORNING", UI.DIM, 20]]
	if has_save:
		row.push_front(["continue", "CONTINUE", UI.GOLD, 28])
	var bw := minf(320.0, (W() - 48.0 - (row.size() - 1) * 16.0) / row.size())
	var x := (W() - row.size() * bw - (row.size() - 1) * 16.0) / 2.0
	for b in row:
		var px: int = b[3]            # three buttons on a 16:9 screen are narrower: the words shrink to fit
		while px > 14 and UI.SLANT.get_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > bw - 30.0:
			px -= 1
		tap_button(b[1], Rect2(x, H() - 76, bw, 64), b[0], b[2], px)
		x += bw + 16.0

func lead_screen() -> String:
	_draw_lead(true)
	redraw = func(): _draw_lead(false)
	var id := await wait_for(D.FOXES, auto_lead)
	return id

func _draw_lead(animate: bool) -> void:
	UI.clear(screen)
	backdrop()
	var tall := not wide()
	UI.label(screen, "WHO LEADS?", Vector2(24, 24 if tall else 14), 46 if tall else 40, UI.GOLD, UI.SLANT)
	var note := "Every fox can lead. The lead is always on the front line and says the lines that matter."
	UI.label(screen, note, Vector2(24, 84 if tall else 64), 19 if tall else 17, UI.CREAM, UI.BODY, W() - 48)
	var note_h := UI.BODY.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, W() - 48, 17).y
	var h := (H() - 170) / 5.0
	var top := 64.0 + note_h + 12.0
	var cw := (W() - 32.0) / 5.0
	var lead_card_skew := -0.06
	for k in D.FOXES.size():
		var id: String = D.FOXES[k]
		var f: Dictionary = D.FOX[id]
		var b: Button
		var ink: Color = UI.style(Color(f.color, 0.95)).ink()
		if tall:
			var y := 150 + k * h
			b = tap_button("", Rect2(16, y, W() - 32, h - 10), id, Color(f.color, 0.95), 20, true)
			UI.portrait(b, id, Rect2(10, 8, h - 26, h - 26))
			UI.label(b, f.name + " · " + f.title, Vector2(h, 6), 26, ink, UI.SLANT, W() - h - 60)
			# Strong and weak on their own lines: on one line the mono text wrapped under the blurb
			# and the two overlapped on a phone (Duff, Dec 18).
			UI.label(b, "Strong: %s\nWeak to: %s" % [D.TYPE_NAMES[f.native], D.TYPE_NAMES[f.weak]], Vector2(h, 40), 16, ink, UI.MONO, W() - h - 60)
			UI.label(b, f.blurb, Vector2(h, 86), 15, ink, UI.BODY, W() - h - 60)
		else:
			# Sideways: five tall cards side by side, portrait on top.
			var ch := H() - top - 12.0
			var card_width := cw - 10.0
			# Text stays inside both slanted edges, including the wrapped lines below the portrait.
			var inset := ceilf(absf(lead_card_skew) * ch / 2.0) + 10.0
			var inner := card_width - 2.0 * inset
			var pic := minf(inner, ch * 0.32)
			b = tap_button("", Rect2(16 + k * cw, top, card_width, ch), id, Color(f.color, 0.95), 20, true, lead_card_skew)
			UI.portrait(b, id, Rect2((card_width - pic) / 2.0, 8, pic, pic))
			var copy := VBoxContainer.new()
			copy.position = Vector2(inset, pic + 14.0)
			copy.size.x = inner
			copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
			copy.add_theme_constant_override("separation", 5)
			b.add_child(copy)
			var details := [[f.name, 24, UI.SLANT], [f.title, 15, UI.SLANT],
				["Strong: %s\nWeak to: %s" % [D.TYPE_NAMES[f.native], D.TYPE_NAMES[f.weak]], 14, UI.MONO],
				[f.blurb, 14, UI.BODY]]
			for detail in details:
				UI.label(copy, detail[0], Vector2.ZERO, detail[1], ink, detail[2], inner)
		# Dark text on a light card: no dark outline on any of it, or the small lines smear (Duff, Dec 18).
		for label in b.find_children("*", "Label", true, false):
			label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
		if animate:
			UI.slide_in(b, Vector2(W(), 0) if tall else Vector2(0, H()), 0.25, k * 0.05)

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
	arena.go_arc(D.ARCS[state.data.arc])

## Arcs beaten so far, for the trophies on the studio's shelf. The days after an arc still count as
## that arc in the save, so it is won by then.
func _arcs_won() -> int:
	if state.data.step in ["finale", "done"]:
		return D.ARCS.size()
	return state.data.arc + (1 if state.data.step == "days" else 0)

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
		return ["ask", "think"][w.length() % 2]
	if w.ends_with("!"):
		return ["point", "hero"][w.length() % 2]
	if w.begins_with("\"") or "letter" in w.to_lower():
		return "hold_out"
	# The rest are said with the arms down, or with a small turn of the paw every other line.
	said += 1
	return Acting.for_line(w, said)

func _mood_for(words: String) -> String:
	return Moods.of(words)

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
			# A line said with the paws is seen with the paws; a plain one stays close on the face.
			var gesture := _gesture_for(words)
			if gesture == "":
				arena.shot_face(key, 0.45)
			else:
				arena.shot_speaker(key, func(): return UI.say_layout(words, W(), H(), wide()).box.position.y / H(), 0.45)
			arena.talk(key, clampf(words.length() * 0.05, 0.8, 3.5), words)
			arena.pose(key, gesture, _mood_for(words))
		else:
			arena.shot_enemy(key, 0.45)
			arena.hop(key)
	_draw_say(who, words, true)
	var again := func(): _draw_say(who, words, false)
	redraw = again
	if autoplay:
		await get_tree().create_timer(maxf(0.05, linger * Engine.time_scale)).timeout
		await screen_ready("say:" + who)
		_reset_line_faces()
		redraw = Callable()
		return
	var id := await wait_for(["next", "skip"])
	if id == "next" and is_instance_valid(say_label) and say_label.visible_ratio < 1.0:
		if say_tween != null:
			say_tween.kill()
		say_label.visible_ratio = 1.0
		redraw = again
		id = await wait_for(["next", "skip"])
	_reset_line_faces()
	if id == "skip":
		skipping = true

func _reset_line_faces() -> void:
	for actor in arena.actors.values():
		if actor.get("act") != null:
			actor.act.reset_hand_face()

## The dialogue box for one line. `animate` types the words out; a redraw (the phone turned) shows
## them whole.
func _draw_say(who: String, words: String, animate: bool) -> void:
	UI.clear(screen)
	var lay: Dictionary = UI.say_layout(words, W(), H(), wide())
	var box: Rect2 = lay.box
	var p := UI.panel(screen, box, Color(0.06, 0.05, 0.08, 0.94), 0.0, UI.color_of(who) if who != "" else UI.DIM)
	if who != "" and who != "crew":
		UI.portrait(p, who, Rect2(14, -64, 110, 110), _mood_for(words))
		UI.nameplate(p, UI.name_of(who), Vector2(142, -42), 28, UI.color_of(who))
	elif who == "crew":
		UI.nameplate(p, "Everyone", Vector2(26, -42), 28, UI.GOLD)
	var text: Rect2 = lay.text
	var l := UI.label(p, words, text.position - box.position, UI.SAY_SIZE, UI.CREAM if who != "" else UI.GOLD, UI.BODY, text.size.x)
	say_label = l
	if animate and not prefs.reduce:
		l.visible_ratio = 0.0
		say_tween = l.create_tween()
		say_tween.tween_property(l, "visible_ratio", 1.0, minf(1.4, words.length() * 0.018))
	var skip_rect: Rect2 = lay.skip
	# Tap anywhere but SKIP for the next line. Upright it stops above SKIP's row; sideways SKIP sits
	# beside the words, so it covers the screen and stays under SKIP.
	var catch := Rect2(0, 0, W(), skip_rect.position.y - 4) if not wide() else Rect2(0, 0, W(), H())
	var next := tap_button("", catch, "next", Color(0, 0, 0, 0.0), 10)
	next.set_meta("label", "next line")
	next.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	next.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	next.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	next.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	next.z_index = -1
	tap_button(dialogue_skip_text, skip_rect, "skip", UI.DIM, 18 if dialogue_skip_text == "TO CHOICE" else 22)
	if animate:
		UI.slide_in(p, Vector2(0, 40), 0.18)

# ---------------------------------------------------------------- roles

func roles_screen(note: String) -> void:
	while true:
		var ids := ["done"]
		for r in D.ROLES:
			ids.append("role:" + r)
		show_screen(func(): _draw_roles(note))
		var id := await wait_for(ids, "done")
		if id == "done":
			return
		var r := id.trim_prefix("role:")
		var who := await _pick_fox("Who takes %s?" % D.ROLE[r].name, D.FOXES, state.data.roles[r])
		if not state.assign(r, who):
			await card("THE LEAD FIGHTS", "%s is leading this run and stays on the front line." % D.FOX[state.data.lead].name, [["ok", "OK"]])
			continue
		state.save()

## One role row (upright) or grid cell (sideways). Upright: five rows and DONE under them. Sideways:
## two columns of three, DONE in the last cell.
func _draw_roles(note: String) -> void:
	UI.clear(screen)
	backdrop()
	var tall := not wide()
	UI.label(screen, "ROLES", Vector2(24, 20 if tall else 12), 46 if tall else 40, UI.GOLD, UI.SLANT)
	UI.label(screen, note, Vector2(24, 80 if tall else 60), 18 if tall else 17, UI.CREAM, UI.BODY, W() - 48)
	var top := 150.0
	var h := (H() - 300) / 5.0
	var cw := W() - 32.0
	if not tall:
		top = 60.0 + UI.BODY.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, W() - 48, 17).y + 10.0
		h = (H() - top - 8.0) / 3.0
		cw = (W() - 32.0) / 2.0
	for k in D.ROLES.size():
		var r: String = D.ROLES[k]
		var role: Dictionary = D.ROLE[r]
		var who: String = state.data.roles[r]
		var cell := Rect2(16, top + k * h, cw, h - 10) if tall else Rect2(16 + (k / 3) * cw, top + (k % 3) * h, cw - 10, h - 10)
		var tw := cell.size.x - h - 18
		var b := tap_button("", cell, "role:" + r, role.color.darkened(0.62), 18)
		UI.portrait(b, who, Rect2(10, 8, h - 28, h - 28))
		UI.label(b, role.name.to_upper() + " · " + D.FOX[who].name + " Lv %d" % state.data.foxes[who].lv, Vector2(h, 11), 19, role.color, UI.SLANT, tw)
		UI.label(b, role.text, Vector2(h, 39), 14, UI.CREAM, UI.BODY, tw)
		var kit := []
		for s in state.kit(who, r):
			kit.append(D.SKILL[s].name)
		# "Lead" sits with the skills: in the header it pushed "Lv" onto a second line (Duff, Dec 18).
		UI.label(b, ("LEAD · " if who == state.data.lead else "") + ", ".join(kit), Vector2(h, h - 40), 13, UI.GOLD if who == state.data.lead else UI.DIM, UI.BODY, tw)
	if tall:
		tap_button("DONE", Rect2(60, H() - 100, W() - 120, 70), "done", UI.GOLD, 30)
	else:
		tap_button("DONE", Rect2(16 + cw + 30, top + 2 * h + (h - 10 - 70) / 2.0, cw - 70, 70), "done", UI.GOLD, 30)

func _pick_fox(title: String, pool: Array, auto_pick: String) -> String:
	_draw_pick(title, pool, true)
	redraw = func(): _draw_pick(title, pool, false)
	return await wait_for(pool.duplicate(), auto_pick)

func _draw_pick(title: String, pool: Array, animate: bool) -> void:
	UI.clear(screen)
	backdrop()
	var tall := not wide()
	UI.label(screen, title, Vector2(24, 30 if tall else 14), 34 if tall else 30, UI.GOLD, UI.SLANT, W() - 48)
	var rows := pool.size() if tall else ceili(pool.size() / 2.0)
	var top := 110.0 if tall else 66.0
	var h := minf(140.0, (H() - 200) / pool.size()) if tall else minf(140.0, (H() - top - 8.0) / rows)
	var cw := W() - 32.0 if tall else (W() - 32.0) / 2.0
	for k in pool.size():
		var id: String = pool[k]
		var cell := Rect2(16, top + k * h, cw, h - 10) if tall else Rect2(16 + (k / rows) * cw, top + (k % rows) * h, cw - 10, h - 10)
		var b := tap_button("", cell, id, Color(D.FOX[id].color, 0.95), 20)
		var ink: Color = UI.style(Color(D.FOX[id].color, 0.95)).ink()
		UI.portrait(b, id, Rect2(8, 6, h - 22, h - 22))
		UI.label(b, "%s  Lv %d  ·  %s" % [D.FOX[id].name, state.data.foxes[id].lv, D.ROLE.get(state.role_of(id), {"name": "-"}).name], Vector2(h, 18), 24, ink, UI.SLANT, cell.size.x - h - 18)
		UI.label(b, "HP %d/%d  SP %d/%d" % [state.hp_of(id), state.stats_of(id).mhp, state.sp_of(id), state.stats_of(id).msp], Vector2(h, 54), 16, ink, UI.MONO)
		if animate:
			UI.slide_in(b, Vector2(W(), 0), 0.2, k * 0.04)

# ---------------------------------------------------------------- fights

func _foundry_notice() -> void:
	if state.foundry_scan_room():
		await card("FOUNDRY · FLOOR 4", "Use the Reviewer’s Scan in this fight to act first on floor 5. Without a Scan, the enemies act first.",
			[["go", "Fight"]])
		return
	match state.foundry_opening():
		"crew_first":
			await card("FOUNDRY · FLOOR 5", "You used Scan in the last fight. One fox acts first, then normal turn order resumes.", [["go", "Fight"]])
		"enemies_first":
			await card("FOUNDRY · FLOOR 5", "You won the last fight without Scan. The enemies act first this round.", [["go", "Fight"]])

## Plays a fight in the studio, wherever the crew was, and goes back there after. On a loss: retry, drop to Safe Mode, or change the lineup. Returns
## false only if the player quits to the title. A fight that is already won here goes straight to its CLEAR card.
func fight(foes: Array, seed: int, ambush: bool, kind: String, teach := false, opening := "") -> bool:
	var snap := state.snapshot()
	var tries := 0
	var from := arena.place_now
	arena.go_studio(_arcs_won(), D.ARCS[state.data.arc].accent if from != "studio" else Color(0, 0, 0, 0))
	var already := state.won_here()
	if not already.is_empty():
		UI.clear(screen)
		arena.hide_foxes()
		for k in 4:
			arena.add_fox(state.data.roles[D.FRONT[k]], Arena.PARTY_SPOTS[k] + Vector3(0, 0, -2.0), 0.0)
		arena.frame(Vector3(0, 2.2, 4.4), Vector3(0, 1.0, 0.2), 0.0, 52)
		await _won(already, from)
		return true
	while true:
		if kind == "battle" and state.data.arc == 4:
			await _foundry_notice()
		play_music("boss" if kind in ["mid", "boss"] else "battle")
		UI.clear(screen)
		var b := state.new_battle(foes, seed + tries * 31, ambush, teach, opening, kind)
		var view := BattleView.new()
		view.core = b
		view.arena = arena
		view.game = self
		view.auto = autoplay
		view.show_menus = demo_menus
		view.lead = state.data.lead
		view.legend = state.data.arc == 0
		view.dashboard_large_text = archive_choice_large
		screen.add_child(view)
		var won: bool = await view.run()
		view.queue_free()
		if won:
			var res := state.finish_battle(b)
			state.mark_won(res)
			state.save()
			await _won(res, from)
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
				if await _leave():
					return false
	return false

func _won(res: Dictionary, from: String) -> void:
	await results(res)
	arena.clear_enemies()
	if from != "studio":
		_dress_arc()
	play_music("field")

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
	var seen := state.read_here()       # more than -1 when the game was closed somewhere after the card
	if autoplay:
		await get_tree().process_frame
	elif seen < 0:
		while await card("CLEAR", "\n".join(lines + _kept()), [["ok", "Continue"]] + ([["again", "Try to save again"]] if State.unsaved else [])) == "again":
			state.save()
	seen = maxi(seen, 0)
	var ranked: Array = res.get("rank_up", [])
	state.mark_read(seen)
	state.save()
	for k in range(seen, ranked.size()):
		await bond_scene(ranked[k][0], ranked[k][1], ranked[k][2])
		state.mark_read(k + 1)
		state.save()

## What the CLEAR card adds when the win isn't safely down: a line, or none.
func _kept() -> Array:
	if State.unsaved and state.win_is_kept():
		return ["NOT SAVED: the save file can’t be written. This win is kept, but what you do next may not be."]
	if State.unsaved:
		return ["NOT SAVED: the save file can’t be written. Close the game now and you fight this one again."]
	if State.slow_to_keep():
		return ["This browser is slow to keep a save. Wait a few seconds before you close the tab."]
	return []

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
	var preview_scene := key == "blitzo|torque" and rank == 1
	if preview_scene:
		skipping = false
		dialogue_skip_text = "TO CHOICE"
	for line in lines[rank - 1]:
		if preview_scene and skipping:
			break
		var sp := _speaker(line)
		await _say(sp[0], sp[1])
	if preview_scene:
		dialogue_skip_text = "SKIP"
		skipping = false
		var choice := await card("ONE MORE LOOK", "The ticket says ready. Who takes the next pass?",
			[["read", "Read it together"], ["try", "Try it together"]], "read")
		for line in Story.BLITZO_TORQUE_FIRST_REPLY[choice]:
			if skipping:
				break
			var sp := _speaker(line)
			await _say(sp[0], sp[1])
	if not dual.is_empty() and rank == dual.rank:
		await card("DUAL TECH UNLOCKED", "%s\n%s and %s can fight together when both are on the front line.\n\"%s\"" % [dual.name, D.FOX[a].name, D.FOX[b].name, dual.line], [["ok", "Nice"]])
	elif not dual.is_empty() and rank == D.BOND_MAX:
		await card("DUAL TECH MAXED", "%s now hits 40%% harder." % dual.name, [["ok", "Nice"]])

# ---------------------------------------------------------------- the field

func _history_notebook() -> void:
	var picks := []
	var facts := state.history_facts()
	var page := 0
	while true:
		if picks.size() == 3:
			var lines := []
			for key in picks:
				lines.append(("Floor hint · " if facts[key].hint else "") + facts[key].label)
			var answer := await card("KEEP THESE NOTES?", "\n".join(lines) +
				"\nRetries start with these three. New discoveries last one attempt.",
				[["keep", "Keep notes"], ["reset", "Choose again"]])
			if answer == "reset":
				picks.clear()
				continue
			state.data.field.history_notes = picks.duplicate()
			if not state.save():
				await card("NOT SAVED", "Your notes are in memory. Continue will use your last successful save.",
					[["ok", "Continue"]])
			return
		var options := state.history_choices(picks)
		var keys := options.keys()
		var buttons := []
		for key in keys.slice(page, page + 3):
			buttons.append([key, options[key].label.replace(" · ", "\n")])
		if keys.size() > 3:
			buttons.append(["more", "More notes"])
		var hint: bool = options[keys[0]].hint
		var body := "Floor hint · You haven't learned this yet." if hint else "Choose a fact you've learned."
		body += "\nOnly these three notes carry into the next fight."
		var pick := await card("HISTORY · NOTE %d/3" % (picks.size() + 1), body, buttons)
		if pick == "more":
			page = page + 3 if page + 3 < keys.size() else 0
		else:
			picks.append(pick)
			page = 0

func field() -> bool:
	_dress_arc()
	while true:
		await _resume_pipeline_bond()
		await _resume_archive_event()
		var f: Dictionary = state.data.field
		var n := state.here()
		if state.history_room() and (n.kind == "start" or n.id not in f.get("done", [])) \
				and state.won_here().is_empty() and state.history_notes().is_empty():
			await _history_notebook()
		if not n.id in f.get("done", []):
			var ok := await resolve(n)
			if not ok:
				return false
			if n.kind == "boss":
				return true
			state.mark_room_done(n.id)
			if n.kind in ["stairs", "mid"]:
				if n.kind == "stairs" and not (state.data.arc in [2, 3, 4] and f.floor == State.FLOORS.size() - 1):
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
			if state.pipeline_false_green(n):
				var opening := ""
				if state.won_here().is_empty():
					var door := await card("GREEN LIGHT", "The sign says clear. Torque can check the room before the crew goes in.",
						[["check", "Check the light"], ["enter", "Go straight in"]], "check", UI.GREEN)
					opening = "crew_first" if door == "check" else "enemies_first"
					if door == "check":
						await story(["Torque: The lamp is green. The room isn't clear. We can move first."])
				return await fight(state.node_foes(n), n.seed, false, "battle", false, opening)
			if state.won_here().is_empty():
				await _archive_cross_check(n)
			return await fight(state.node_foes(n), n.seed + state.data.arc * 1000, n.seed % 3 == 0, "battle")
		"hook":
			var h := state.hook_at_floor()
			if state.won_here().is_empty():
				await card(D.HOOKS[h].name.to_upper(), "The cut end of the %s. Something's guarding it.\n%s" % [D.HOOKS[h].name, D.HOOKS[h].text], [["go", "Fight for it"]])
			if not await fight(state.node_foes(n), n.seed + state.data.arc * 1000, false, "battle"):
				return false
			state.restore_hook(h)
			sfx("up")
			await story([Story.ARC[state.data.arc].hook])
			await card("HOOK RESTORED", "%s is live again for the rest of this arc, while someone is on the Harness." % D.HOOKS[h].name, [["ok", "Good"]], "", UI.CYAN)
		"mid", "boss":
			if state.won_here().is_empty():
				await _before_boss(n)
			if not await fight(state.node_foes(n), n.seed + state.data.arc * 1000 + 7, false, n.kind):
				return false
			var post: Array = Story.ARC[state.data.arc]["mid_post" if n.kind == "mid" else "boss_post"]
			await story(post)
		"rest":
			state.rest()
			sfx("up")
			await card("SAFE ROOM", "The crew gets their breath back. HP and SP restored. " + ("NOT SAVED: the save file can’t be written." if State.unsaved else "Progress saved."), [["ok", "Move on"], ["roles", "Change the lineup"]])
			if autoplay:
				pass
		"cache":
			var r := state.cache_reward(n)
			sfx("good")
			await card("SUPPLY CACHE", "+%d budget and a %s." % [r.cash, D.ITEM[r.item].name], [["ok", "Take it"]])
		"event":
			var index := state.pipeline_event_index(n)
			if index >= 0:
				await _pipeline_event(n, index)
				return true
			var archive_id := state.archive_event_id(n)
			if archive_id != "":
				return await _archive_event(n, archive_id)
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

func _archive_cross_check(room: Dictionary) -> void:
	var report := state.archive_report(room)
	if report.is_empty():
		return
	var reader: String = D.FOX[state.data.roles.harness].name
	var checker: String = D.FOX[state.data.roles.reviewer].name
	var foe: String = D.ENEMY[report.id].name
	var disputed: String = D.TYPE_NAMES[report.disputed]
	var weakness: String = D.TYPE_NAMES[report.weakness]
	var choice := await card("THE SHELF REPORT", "%s reads: %s is weak to %s. The shelf marks its answer certain." % [reader, foe, disputed],
		[["check", "Ask %s to check" % checker], ["enter", "Go in"]], "check")
	if choice != "check":
		return
	var kept := state.verify_archive_report(room.id, report)
	var result := "%s checked a second source. %s isn't weak to %s. Use %s." % [checker, foe, disputed, weakness]
	if not kept:
		result += "\nNOT SAVED: the save file can’t be written."
	await card("CROSS-CHECKED", result, [["go", "Go in"]])

func _pipeline_event(n: Dictionary, index: int) -> void:
	if n.id in state.data.field.get("done", []):
		return
	var event: Dictionary = Story.PIPELINE_EVENTS[index]
	var options: Array = event.options
	var choice := await card(event.title, event.body,
		[["first", options[0][0]], ["second", options[1][0]]], "first")
	var selected: Array = options[0] if choice == "first" else options[1]
	var pair: Array = selected[1]
	var reward := state.keep_pipeline_event(n, pair[0], pair[1])
	var bond_text := "+1 bond." if reward.gained else "Bond already maxed."
	var result := "%s\n%s and %s: %s" % [selected[2], D.FOX[pair[0]].name, D.FOX[pair[1]].name, bond_text]
	if State.unsaved:
		result += "\nNOT SAVED: the save file can’t be written."
	await card(event.title, result, [["ok", "Keep going"]])
	await _resume_pipeline_bond()

func _archive_event(n: Dictionary, id: String) -> bool:
	if n.id in state.data.field.get("done", []):
		return true
	var event: Dictionary = Archive.EVENTS[id]
	await _archive_dialogue(event.intro)
	var choice_font_size := (30 if archive_choice_large else 26) if id == "ARCH_EVT_08" else 0
	var choice := await card(event.title, "", [["first", event.options.first.label],
		["second", event.options.second.label]], "first", UI.GOLD, choice_font_size)
	if not state.keep_archive_event(n, choice):
		return false
	await _resume_archive_event()
	return true

func _archive_dialogue(lines: Array) -> void:
	var cast := []
	for line in lines:
		var speaker: String = _speaker(line)[0]
		if speaker in D.FOXES and speaker not in cast:
			cast.append(speaker)
	await story([{"cast": cast}] + lines)

func _resume_archive_event() -> void:
	var pending := state.pending_archive_event()
	if pending.is_empty():
		return
	var event: Dictionary = Archive.EVENTS[pending.id]
	var branch: Dictionary = event.options[pending.choice]
	var pair: Array = branch.pair
	if pending.stage == "reward":
		var reward := "+1 bond." if pending.gained else "Bond already maxed."
		var result := "%s and %s: %s" % [D.FOX[pair[0]].name, D.FOX[pair[1]].name, reward]
		if State.unsaved:
			result += "\nNOT SAVED: the save file can’t be written."
		await card(event.title, result, [["ok", "Keep going"]], "ok")
		state.archive_event_stage("reply")
	if pending.stage == "reply":
		await _archive_dialogue(branch.reply)
		state.archive_event_stage("bond")
	if pending.rank > 0:
		await bond_scene(pair[0], pair[1], pending.rank)
	state.complete_archive_event()

func _resume_pipeline_bond() -> void:
	var pending := state.pending_pipeline_bond()
	if pending.is_empty():
		return
	await bond_scene(pending.first, pending.second, pending.rank)
	state.complete_pipeline_bond()

## The words before a big fight, and the last chance to change the lineup for it.
func _before_boss(n: Dictionary) -> void:
	if n.kind == "boss" and state.data.arc == 0 and state.data.field.floor == State.FLOORS.size():
		await card("THE FINAL CHECK", "%s leads the crew to the last gate." % D.FOX[state.data.lead].name,
			[["ok", "Continue"]])
		await story(Story.PIPELINE_LEAD[state.data.lead])
	var pre: Array = Story.ARC[state.data.arc]["mid_pre" if n.kind == "mid" else "boss_pre"]
	await story([{"cast": ["lead", state.data.roles.orchestrator, state.data.roles.reviewer, state.data.roles.builder]}] + pre)
	var bench := state.suggest_bench(state.node_foes(n))
	var choice := await card("BEFORE THE FIGHT", "%s\nTorque's read: %s would be safest on the Harness for this one." % [_threat_note(state.node_foes(n)), D.FOX[bench].name],
		[["go", "Go"], ["lineup", "Change the lineup"], ["suggest", "Bench %s and go" % D.FOX[bench].name]], "suggest")
	if choice == "lineup":
		await roles_screen("Line up for the fight.")
	elif choice == "suggest" and bench != state.data.lead:
		state.bench(bench)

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
	var nexts: Array = state.next_nodes()
	var ids := ["menu"]
	for n in map.nodes:
		if n.id in nexts:
			ids.append("n%d" % n.id)
	show_screen(_draw_map)
	var auto_pick := "n%d" % _auto_next()
	var id := await wait_for(ids, auto_pick)
	if id == "menu":
		var m := await card("MENU", "Field: %s\nLv %d crew · Budget %d\nPlay time %s%s" % [arc.field, state.data.foxes[state.data.lead].lv, state.data.cash, state.play_time_label(),
				"\nNOT SAVED: the save file can’t be written." if State.unsaved
					else "\nThis browser is slow to keep a save. Wait a few seconds before you close the tab." if State.slow_to_keep() else ""],
			[["back", "Back to the map"], ["roles", "Roles and lineup"], ["items", "Items"], ["settings", "Settings"], ["title", "Save and quit to title"]])
		match m:
			"roles":
				await roles_screen("Change the lineup. Changes stick until you change them back.")
			"items":
				await _items_screen()
			"settings":
				await _settings_screen()
			"title":
				if await _leave():
					return -1
		return await map_screen()
	return int(id.trim_prefix("n"))

## Save and quit to title. If it can't be saved, the player decides whether to go anyway. True when leaving.
func _leave() -> bool:
	if not state.save() and await card("NOT SAVED", "The save file can’t be written. The phone may be full.\nIf you quit now, you go back to your last save.",
			[["stay", "Keep playing"], ["quit", "Quit anyway"]], "", UI.RED) != "quit":
		return false
	get_tree().reload_current_scene()
	return true

## The map, drawn for the screen's shape. Upright: the crew across the top and the floor climbing from
## the bottom (start) to the top (stairs). Sideways: the crew down the left, the floor running from
## left (start) to right (stairs).
func _draw_map() -> void:
	UI.clear(screen)
	var f: Dictionary = state.data.field
	var map: Dictionary = f.map
	var arc: Dictionary = D.ARCS[state.data.arc]
	var tall := not wide()
	var shade := ColorRect.new()
	shade.color = Color(arc.tint.darkened(0.5), 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)
	var side := 280.0          # sideways: the crew panel's width
	var hooks := []
	for h in f.hooks:
		hooks.append(D.HOOKS[h].name + (" on" if f.hooks[h] else " CUT"))
	if tall:
		UI.label(screen, "%s · FLOOR %d/%d" % [arc.title.to_upper(), f.floor + 1, state.field_floor_count()], Vector2(16, 12), 24, arc.accent, UI.SLANT, W() - 32)
		UI.label(screen, "   ".join(hooks), Vector2(16, 48), 15, UI.CYAN, UI.BODY, W() - 32)
		var cy := 74.0
		for k in 4:
			var id: String = state.data.roles[D.FRONT[k]]
			var x := 16 + k * (W() - 32) / 4.0
			UI.label(screen, D.FOX[id].name, Vector2(x, cy), 14, D.FOX[id].color, UI.MONO)
			UI.bar(screen, Rect2(x, cy + 20, (W() - 32) / 4.0 - 10, 6), float(state.hp_of(id)) / state.stats_of(id).mhp, UI.GREEN)
			UI.bar(screen, Rect2(x, cy + 28, (W() - 32) / 4.0 - 10, 4), float(state.sp_of(id)) / state.stats_of(id).msp, Color("#5fb3ff"))
		UI.label(screen, "Budget %d" % state.data.cash, Vector2(16, cy + 36), 15, UI.GOLD, UI.MONO)
	else:
		UI.panel(screen, Rect2(0, 0, side, H()), Color(0.05, 0.04, 0.07, 0.55))
		var y := 12.0
		var head := "%s · FLOOR %d/%d" % [arc.title.to_upper(), f.floor + 1, state.field_floor_count()]
		UI.label(screen, head, Vector2(16, y), 22, arc.accent, UI.SLANT, side - 28)
		y += UI.SLANT.get_multiline_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, side - 28, 22).y + 8
		var hk := "   ".join(hooks)
		UI.label(screen, hk, Vector2(16, y), 15, UI.CYAN, UI.BODY, side - 28)
		y += UI.BODY.get_multiline_string_size(hk, HORIZONTAL_ALIGNMENT_LEFT, side - 28, 15).y + 10
		for k in 4:
			var id: String = state.data.roles[D.FRONT[k]]
			UI.label(screen, D.FOX[id].name, Vector2(16, y), 14, D.FOX[id].color, UI.MONO)
			UI.bar(screen, Rect2(104, y + 4, side - 120, 7), float(state.hp_of(id)) / state.stats_of(id).mhp, UI.GREEN)
			UI.bar(screen, Rect2(104, y + 13, side - 120, 4), float(state.sp_of(id)) / state.stats_of(id).msp, Color("#5fb3ff"))
			y += 26
		UI.label(screen, "Budget %d" % state.data.cash, Vector2(16, y + 2), 15, UI.GOLD, UI.MONO)
	var rows: int = map.rows
	var pos := {}
	if tall:
		# The map: rows from the bottom (start) to the top (stairs, the mid-boss, the pair).
		var top_y := 150.0
		var bottom_y := H() - 120.0
		for n in map.nodes:
			var px: float = 70 + n.x * (W() - 140)
			var py: float = bottom_y - n.row * (bottom_y - top_y) / maxf(1, rows - 1)
			pos[n.id] = Vector2(px, py)
	else:
		# Rows from the left (start) to the right (stairs); a row's choices spread top to bottom.
		var left := side + 60.0
		var right := W() - 60.0
		if right - left > 820.0:
			left = side + 60.0 + (right - left - 820.0) / 2.0
			right = left + 820.0
		var top_y := 56.0
		var bottom_y := H() - 70.0
		for n in map.nodes:
			pos[n.id] = Vector2(left + n.row * (right - left) / maxf(1, rows - 1), top_y + n.x * (bottom_y - top_y))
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
	for n in map.nodes:
		var p: Vector2 = pos[n.id]
		var icon: String = n.kind
		var col: Color = {"battle": UI.CREAM, "hook": UI.CYAN, "rest": UI.GREEN, "cache": UI.GOLD, "event": Color("#c58cff"), "stairs": UI.DIM, "mid": UI.RED, "boss": UI.RED, "start": UI.DIM}[n.kind]
		var false_green := state.pipeline_false_green(n)
		if false_green:
			icon = "light"
			col = UI.GREEN
		var can: bool = n.id in nexts
		var here: bool = n.id == f.at
		var sz := 74.0 if n.kind in ["mid", "boss"] else (62.0 if tall else 66.0)
		if can:
			var b := tap_button("", Rect2(p - Vector2(sz, sz) / 2, Vector2(sz, sz)), "n%d" % n.id, col, 30, true)
			b.set_meta("label", n.kind.capitalize())
			for look in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(look, _medallion(col, sz, true, look == "pressed"))
			_map_icon(b, icon, sz)
			UI.pop_in(b, 0.25)
			if not prefs.reduce:
				var t := b.create_tween().set_loops()
				t.tween_property(b, "scale", Vector2(1.08, 1.08), 0.5).set_trans(Tween.TRANS_SINE)
				t.tween_property(b, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
			UI.label(screen, "Green light" if false_green else ("Mid-boss" if n.kind == "mid" else n.kind.capitalize()), p + Vector2(-60, sz / 2), 14, col, UI.BODY, 120, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			var small := sz / 1.3
			var dot := UI.panel(screen, Rect2(p - Vector2(small, small) / 2, Vector2(small, small)), UI.INK)
			dot.add_theme_stylebox_override("panel", _medallion(UI.GOLD if here else col, small, here))
			_map_icon(dot, icon, small)
			# Not yet, or been there (duller still): (Dimmed, not see-through: the lines run under it.)
			dot.modulate = Color.WHITE if here else (Color(0.52, 0.48, 0.46) if n.id in visited else Color(0.70, 0.66, 0.64))
	tap_button("MENU", Rect2(16, H() - 84, 150, 64), "menu", UI.DIM, 24)
	if tall:
		UI.label(screen, "Tap a glowing node", Vector2(180, H() - 64), 18, UI.DIM, UI.BODY)
	else:
		UI.label(screen, "Tap a glowing node", Vector2(16, H() - 112), 18, UI.DIM, UI.BODY, side - 28)

## A room on the floor's map: a round walnut medallion with a brass rim and the room's own colour let into it.
func _medallion(col: Color, size: float, lit: bool, held := false) -> StyleBox:
	var m := UI.style(Color(0.10, 0.07, 0.05, 1.0), 0.0, col, int(size / 2.0))
	m.color = Color("#4a2f20").lerp(col, 0.16)
	m.inlay = col if lit else col.darkened(0.25)
	m.trim = 3.5
	m.sunk = held
	return m

func _map_icon(on: Control, name: String, size: float) -> void:
	var t := TextureRect.new()
	t.texture = load("res://skin/icons/%s.png" % name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.size = Vector2(size, size) * 0.68
	t.position = Vector2(size, size) * 0.16
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(t)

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

## False only if the player quits to the title (after losing a practice fight).
func days() -> bool:
	arena.go_studio(_arcs_won())
	play_music("theme")
	if not state.won_here().is_empty() and not await _spar():      # closed on a practice fight's CLEAR card
		return false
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
			if not await _spar():
				return false
		elif not res.lines.is_empty():
			sfx("good")
			if act in ["lunch", "arcade", "review_session"]:
				await _hangout(args.a, args.b, act)
			await card(a.name.to_upper(), "\n".join(res.lines), [["ok", "OK"]])
		for r in res.rank_up:
			await bond_scene(r[0], r[1], r[2])
		state.save()
	return true

## Tonight's practice fight. False only if the player quits to the title.
func _spar() -> bool:
	if not await fight(state.spar_foes(), 900 + state.data.arc * 10 + state.data.day, false, "battle"):
		return false
	arena.go_studio(_arcs_won())
	play_music("theme")
	state.finish_spar()
	state.save()
	return true

func _day_menu() -> String:
	UI.clear(screen)
	arena.hide_foxes()
	for k in D.FOXES.size():
		arena.add_fox(D.FOXES[k], Vector3(-2.4 + k * 1.2, 0, -2.6 + absf(k - 2) * 0.3), 0.0)
		arena.pose(D.FOXES[k], ["type", "shrug", "scan", "think", "steeple"][(k + state.data.day + state.data.slot) % 5])
	arena.frame(Vector3(0, 2.0, 3.6), Vector3(0, 1.0, -2.6), 0.7, 55)
	var ids := []
	for act in DAY_ACTS:
		if state.can_do(act):
			ids.append(act)
	show_screen(_draw_day_menu)
	return await wait_for(ids, _auto_day())

const DAY_ACTS := ["lunch", "review_session", "arcade", "train", "build_base", "shop", "spar", "crunch", "rest"]

## Upright: the nine activities stacked. Sideways: a three-by-three grid under the day's header.
func _draw_day_menu() -> void:
	UI.clear(screen)
	var tall := not wide()
	var day: int = state.data.day + 1
	backdrop(0.5)
	UI.panel(screen, Rect2(-10, 10 if tall else 6, W() + 20, 120 if tall else 96), Color(0.06, 0.05, 0.08, 0.9), -0.15)
	UI.label(screen, "STUDIO DAY %d of %d · %s" % [day, D.DAYS_BETWEEN, D.SLOTS[state.data.slot].to_upper()], Vector2(20, 18 if tall else 12), 28 if tall else 26, UI.GOLD, UI.SLANT, W() - 40)
	UI.label(screen, "Budget %d · %d slots left before %s%s" % [state.data.cash, state.days_left(), D.ARCS[state.data.arc + 1].title, "\nThe crew is TIRED (-20% HP next arc). Rest clears it." if state.data.tired else ""], Vector2(20, 60 if tall else 48), 17 if tall else 16, UI.CREAM, UI.BODY, W() - 40)
	var y := 150.0
	var h := minf(100.0, (H() - 170) / DAY_ACTS.size())
	var top := 112.0
	var cw := (W() - 32.0) / 3.0
	var ch := minf(120.0, (H() - top - 8.0) / 3.0)
	for k in DAY_ACTS.size():
		var act: String = DAY_ACTS[k]
		var a: Dictionary = D.ACTIVITY[act]
		var ok := state.can_do(act)
		var cell := Rect2(16, y, W() - 32, h - 8) if tall else Rect2(16 + (k % 3) * cw, top + (k / 3) * ch, cw - 10, ch - 10)
		var b := tap_button("", cell, act, UI.GOLD if ok else UI.DIM, 20, ok)
		UI.label(b, a.name.to_upper() + ("  (free)" if a.get("free", false) else ""), Vector2(16, 9 if tall else 7), 24 if tall else 22, UI.INK if ok else UI.DIM, UI.SLANT, 0.0 if tall else cell.size.x - 24)
		UI.label(b, a.text, Vector2(16, 40 if tall else 35), 17 if tall else 15, UI.INK if ok else UI.DIM, UI.BODY, W() - 70 if tall else cell.size.x - 28)
		y += h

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
	if prefs.reduce:
		await _still_credits()
		return
	UI.clear(screen)
	var y := H()
	var holder := Control.new()
	holder.size = Vector2(W(), 1600)
	screen.add_child(holder)
	var cw := W() - 60.0 if not wide() else minf(W() - 60.0, 760.0)
	for k in Story.CREDITS.size():
		UI.label(holder, Story.CREDITS[k], Vector2((W() - cw) / 2.0, k * 90), 30 if k == 0 else 22, UI.GOLD if k == 0 else UI.CREAM, UI.SLANT if k == 0 else UI.BODY, cw, HORIZONTAL_ALIGNMENT_CENTER)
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

## Reduced motion: the credits stand still, a page at a time, for as long as the reader likes.
func _still_credits() -> void:
	var from := 0
	while from < Story.CREDITS.size():
		var next := [from]
		show_screen(func(): next[0] = _draw_credits(from))
		if await wait_for(["more", "skip"]) == "skip":
			return
		from = next[0]

## Draws as many credits as fit from line `from`; returns the first one that didn't.
func _draw_credits(from: int) -> int:
	UI.clear(screen)
	backdrop(0.72)      # standing still, the words need something quieter behind them than the crew
	var cw := W() - 60.0 if not wide() else minf(W() - 60.0, 760.0)
	var y := 28.0
	var k := from
	while k < Story.CREDITS.size():
		var font: Font = UI.SLANT if k == 0 else UI.BODY
		var px := 30 if k == 0 else 22
		var h := font.get_multiline_string_size(Story.CREDITS[k], HORIZONTAL_ALIGNMENT_CENTER, cw, px).y
		if k > from and y + h > H() - 104.0:
			break
		UI.label(screen, Story.CREDITS[k], Vector2((W() - cw) / 2.0, y), px, UI.GOLD if k == 0 else UI.CREAM, font, cw, HORIZONTAL_ALIGNMENT_CENTER)
		y += h + 18.0
		k += 1
	var last := k >= Story.CREDITS.size()
	tap_button("DONE" if last else "NEXT", Rect2(W() / 2.0 - 110, H() - 84, 220, 64), "more", UI.GOLD, 26)
	if not last:
		tap_button("SKIP", Rect2(W() - 150, H() - 84, 136, 64), "skip", UI.DIM, 22)
	return k
