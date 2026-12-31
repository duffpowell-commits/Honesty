extends Control
## Everything the player reads and taps in the prologue's room: the line being spoken, the choices, the cards, the
## phone. (A fight has the campaign's own screen, campaign/battle_view.gd.) It is drawn
## again from its state whenever anything changes, so a rotated phone just draws the other layout:
## landscape lays the buttons over the bottom of the stage, portrait stacks them under it.

signal advanced              # the player tapped past a line
signal chose(id: String)     # a card, finisher or phone button
signal phone_closed          # its X, and only that: leaving for the title or a restart takes this scene away instead

const Kit = preload("res://episode/kit.gd")
const Voice = preload("res://voice.gd")
const Licenses = preload("res://licenses.gd")
const D = preload("res://campaign/data.gd")
const Plate = preload("res://skin/plate.gd")
const GOLD_LOGO := preload("res://title/logo.png")
const GAME := "TOTAL FOXUP"
const INK := Color("#141219")
const CHAR := Color("#211f29")
const GOLD := Color("#f2bf73")
const CREAM := Color("#f7f2df")
const DIM := Color("#b9a792")
const RED := Color("#ff6a5c")
const GREEN := Color("#8fe3b4")
const FABLE := Color("#3fe6ff")
const TINTS := [Color("#f0843c"), Color("#e0483c"), Color("#aab3c0"), Color("#d07a44"), Color("#c9a06a")]
const CHAPTERS := [["patty", "Duff’s Burger"], ["green", "False Green"], ["drift", "Drift Hydra"], ["backlog", "Backlog Wave"],
	["scope", "Scope Creep"]]

var box := Control.new()     # redrawn
var fx := Control.new()      # toasts, kept across redraws
var k := 1.0
var wide := true
var stage_rect := Rect2()
var mode := "none"           # none | choices
var speaker := ""
var words := ""
var waiting := false
var cinema := false
var card := {}               # {title, sub, body, buttons: [[id, label], ...], tone}
var options: Array = []      # choices mode: [[id, title, sub, tint index], ...]
var phone := false
var fable := false           # Claude has come back as Fable: his name and his colour
var tab := 0
var history: Array[String] = []
var prefs := {"reduce": false, "large": false, "sound": true}
var slow_to_keep := false    # a browser that won't take the quick copy of a save (web_save.gd): Progress says so
var unsaved := false         # the last switch could not be written down: Settings says so
var run_owed := false        # nor the last turn: Progress says so instead of promising
var progress := {"chapter": "", "done": []}
var logo: Texture2D
var wide_art: Array = []     # the sideways title's paintings: [[texture, keep (Rect2, fractions), table top (fraction)], ...]
var title_wide := false      # the sideways title is showing (it has its own Settings button instead of Menu)
var title_faded := false     # the sideways title has had its entrance fade
var armed := false           # Restart incident has been tapped once
var leaving := ""            # "title" or "restart": the way out that found nothing saved, and wants a second tap
var hold_until := 0          # the bar has just changed under the finger: its taps are ignored until then (msec)
const BUILD_STAMP := "res://build_stamp.txt"
const HOLD_MS := 350.0       # longer than a deliberate double tap (300 ms is the usual limit for one)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer in [box, fx]:
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	resized.connect(redraw)
	redraw()

# ---------------------------------------------------------------- what the episode tells it

## A second tap that lands just after the bar was rebuilt was aimed at the old bar. Drop it.
func _hold() -> void:
	hold_until = Time.get_ticks_msec() + int(HOLD_MS)     # real time: a thumb does not speed up

func _held() -> bool:
	return Time.get_ticks_msec() < hold_until

func set_mode(m: String) -> void:
	if m != mode and m != "none":
		_hold()
	mode = m
	redraw()

## A line in the strip. "Vig: ..." puts Vig's name on it. With `wait`, the caller awaits `advanced`.
func line(text: String, wait := false) -> void:
	var first := text.split("\n")[0]
	var who := first.find(":")
	speaker = first.substr(0, who) if who > 0 and who < 12 else ""
	words = text.substr(who + 2) if speaker != "" else text
	waiting = wait
	if text != "":
		history.append(text)
		if history.size() > 80:
			history.pop_front()
	redraw()

func clear_line() -> void:
	speaker = ""
	words = ""
	waiting = false
	redraw()

func show_card(data: Dictionary) -> void:
	card = data
	for c in fx.get_children():
		c.queue_free()
	redraw()

func hide_card() -> void:
	card = {}
	redraw()

func ask(list: Array) -> void:
	options = list
	_hold()
	mode = "choices"
	redraw()

func toast(text: String, color := GOLD) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Kit.TITLE_FONT)
	l.add_theme_font_size_override("font_size", int(22 * k))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", int(8 * k))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(l)
	var y := stage_rect.size.y * (0.2 if wide else 0.12) + fx.get_child_count() * 26.0 * k
	l.position = Vector2(0, y)
	l.size = Vector2(size.x, 30 * k)
	var tw := l.create_tween()
	tw.tween_interval(1.3)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

## One huge word stamped across the picture: SHIPPED.
func stamp(text: String, color := GOLD) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Kit.TITLE_FONT)
	l.add_theme_font_size_override("font_size", int((76 if wide else 58) * k))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", int(16 * k))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("stamp", text)
	fx.add_child(l)
	l.size = Vector2(size.x, 110 * k)
	l.position = Vector2(0, stage_rect.size.y * 0.3 - 55 * k)
	l.pivot_offset = l.size / 2.0
	l.rotation = -0.06
	var tw := l.create_tween()
	if not prefs.reduce:
		l.scale = Vector2.ONE * 2.4
		tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

# ---------------------------------------------------------------- drawing

func redraw() -> void:
	for c in box.get_children():
		c.queue_free()
	var s := size
	if s.x < 16 or s.y < 16:
		return
	wide = s.x > s.y * 1.15
	k = s.y / 390.0 if wide else s.x / 390.0
	stage_rect = Rect2(Vector2.ZERO, s) if wide else Rect2(0, 0, s.x, roundf(s.x * 0.8))
	if waiting and card.is_empty() and not phone:
		var catcher := Button.new()
		catcher.flat = true
		catcher.focus_mode = Control.FOCUS_NONE
		catcher.position = Vector2.ZERO
		catcher.size = s
		catcher.set_meta("label", "continue")
		catcher.pressed.connect(_advance)
		for state in ["normal", "hover", "pressed", "focus"]:
			catcher.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		box.add_child(catcher)
	if wide:
		_wide(s)
	else:
		_tall(s)
	title_wide = false
	if not card.is_empty():
		_card(s)
	if not (title_wide and not phone):
		_corner(s, 8.0 * k)
	if phone:
		_phone(s)

func _wide(s: Vector2) -> void:
	var pad := 8.0 * k
	var bar_h := 0.0
	var rows := 1
	var list := _bar_items()
	if not list.is_empty():
		rows = 2 if list.size() > 5 else 1
		bar_h = rows * 56.0 * k + (rows - 1) * 5.0 * k
	var bar := Rect2(pad, s.y - pad - bar_h, s.x - 2 * pad, bar_h)
	if mode == "choices" and list.size() == 1:      # one thing to do is one button, not a strip across the screen
		bar = Rect2((s.x - 340 * k) / 2.0, bar.position.y, 340 * k, bar_h)
	_spots()
	_bar(list, bar, int(ceil(list.size() / float(rows))))
	if words != "":
		var gap := 6.0 * k if bar_h > 0 else 0.0
		var w := minf(s.x - 2 * pad, 640.0 * k)
		var h := _talk_height(w)
		_talk(Rect2((s.x - w) / 2.0, bar.position.y - gap - h, w, h))

func _tall(s: Vector2) -> void:
	var pad := 8.0 * k
	var list := _bar_items()
	var rows := int(ceil(list.size() / 2.0))
	var bar_h := rows * 54.0 * k + maxi(0, rows - 1) * 5.0 * k
	var bar := Rect2(pad, s.y - pad - bar_h, s.x - 2 * pad, bar_h)
	var y := stage_rect.size.y
	var wall := TextureRect.new()          # the studio's dark panelling, under the scene
	wall.texture = Plate.WALNUT
	wall.stretch_mode = TextureRect.STRETCH_TILE
	wall.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	wall.modulate = Color(0.15, 0.095, 0.07)
	wall.position = Vector2(0, y)
	wall.size = Vector2(s.x, s.y - y)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(wall)
	y += 6 * k
	var talk_h := maxf(_talk_height(bar.size.x), 70 * k) if words != "" else 0.0
	if words != "":
		_talk(Rect2(pad, y, bar.size.x, talk_h))
	_spots()
	_bar(list, bar, 2)

## The menu button (always, and above any card), and Skip while a scene is playing.
func _corner(s: Vector2, pad: float) -> void:
	var at := Vector2(s.x - pad - 62 * k, pad)
	_button(Rect2(at, Vector2(62, 50 if wide else 44) * k), "Menu", "", 4, true, open_phone, "menu")
	if cinema and card.is_empty():
		# Landscape: under Menu. Portrait (round 1, Gate 2): under the picture, at the foot of the
		# screen, so it never covers what the scene shows (the patty cards sit at the top right).
		var at_y := pad + 56 * k if wide else s.y - pad - 44 * k
		_button(Rect2(s.x - pad - 96 * k, at_y, 96 * k, 44 * k), "Skip »", "", 4, true,
			func(): chose.emit("skip"), "skip")

func open_phone() -> void:
	phone = true
	armed = false
	leaving = ""
	redraw()

func _talk_px() -> int:
	return 14

func _who() -> int:
	return Voice.NAMES.find("Claude" if speaker == "Fable" else speaker)

## The font a line is drawn in: the speaker's own, so its height has to be measured in it too.
func _face() -> Font:
	var who := _who()
	return Voice.FACES[who] if who >= 0 and who < 4 else Kit.UI_FONT

func _talk_height(w: float) -> float:
	var n := _lines(words, w - 28 * k, _talk_px(), _face())
	return n * _px(_talk_px()) * 1.4 + (32 if speaker != "" else 18) * k + (_px(18) if waiting else 0.0)

func _talk(r: Rect2) -> void:
	var who := _who()
	var tint: Color = FABLE if speaker == "Fable" else (TINTS[who] if who >= 0 and who < 4 else GOLD)
	var p := _panel(r, Color(CHAR, 0.94), tint)
	p.set_meta("talk", words)
	var y := 6.0 * k
	if speaker != "":
		_text(speaker.to_upper(), Rect2(r.position + Vector2(14 * k, 5 * k), Vector2(r.size.x, 16 * k)), 11, tint, Kit.MONO_FONT)
		y = 21 * k
	_text(words, Rect2(r.position + Vector2(14 * k, y), Vector2(r.size.x - 28 * k, r.size.y - y - 4 * k - (_px(18) if waiting else 0.0))), _talk_px(), CREAM, _face())
	if waiting:
		_text("Tap dialogue to continue", Rect2(r.position + Vector2(12 * k, r.size.y - _px(20)), Vector2(r.size.x - 24 * k, _px(18))), 12, GOLD,
			Kit.MONO_FONT, HORIZONTAL_ALIGNMENT_RIGHT)

## What the bar holds right now: [title, sub, tint, enabled, callback, key].
func _bar_items() -> Array:
	var out: Array = []
	if not card.is_empty() or phone:
		return out
	match mode:
		"choices":
			for o in options:
				if o.size() > 6:
					continue          # tapped where it stands in the picture (_spots)
				out.append([o[1], o[2], o[3], o.size() < 5 or o[4], _choose_bar.bind(o[0]), "choice:" + o[0], o[5] if o.size() > 5 else []])
	return out

## Choices that are things in the picture (Duff's burger): a gold ring to tap round each. The option's last
## item says where it is now, as fractions of the picture: [middle, size].
func _spots() -> void:
	if mode != "choices" or not card.is_empty() or phone:
		return
	for o in options:
		if o.size() < 7:
			continue
		var at: Array = o[6].call()
		var sz: Vector2 = (at[1] * stage_rect.size).max(Vector2(76, 60) * k)
		var b := Button.new()
		b.size = sz
		b.position = stage_rect.position + at[0] * stage_rect.size - sz / 2.0
		b.focus_mode = Control.FOCUS_NONE
		for m in [["label", o[1]], ["key", "choice:" + o[0]], ["sub", o[2]], ["cue", []]]:
			b.set_meta(m[0], m[1])
		for state in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(GOLD, 0.34 if state == "pressed" else 0.06)       # see-through: the lines have to show
			sb.border_color = Color("#ffd98a")
			sb.set_border_width_all(maxi(3, roundi(4 * k)))
			sb.set_corner_radius_all(int(sz.y / 2.0))
			b.add_theme_stylebox_override(state, sb)
		b.pressed.connect(_choose_bar.bind(o[0]))
		box.add_child(b)

func _bar(list: Array, r: Rect2, columns: int) -> void:
	if list.is_empty():
		return
	var gap := 5.0 * k
	var rows := int(ceil(list.size() / float(columns)))
	var h := (r.size.y - (rows - 1) * gap) / rows
	var rects: Array = []
	for i in list.size():
		var row := i / columns
		var in_row := mini(columns, list.size() - row * columns)
		var w := (r.size.x - (in_row - 1) * gap) / in_row
		rects.append(Rect2(r.position + Vector2((i % columns) * (w + gap), row * (h + gap)), Vector2(w, h)))
	for i in list.size():
		var item: Array = list[i]
		_button(rects[i], item[0], item[1], item[2], item[3], item[4], item[5], item[6])

func _choose(id: String) -> void:
	chose.emit(id)

func _choose_bar(id: String) -> void:
	if not _held():
		chose.emit(id)

func _advance() -> void:
	if waiting:
		waiting = false
		redraw()
		advanced.emit()

func _card(s: Vector2) -> void:
	title_wide = wide and card.get("title_art", false) and not wide_art.is_empty()
	if title_wide:
		_wide_title(s)
		return
	var shade := _panel(Rect2(Vector2.ZERO, s), Color(INK, 0.62), INK, 0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var w := minf(s.x - 24 * k, 470 * k)
	var body: String = card.get("body", "")
	var body_h := _lines(body, w - 40 * k, 13) * _px(13) * 1.4 if body != "" else 0.0
	var art := 96 * k if card.get("logo", false) else 0.0
	var buttons: Array = card.get("buttons", [])
	var sub_h := _lines(card.get("sub", ""), w - 32 * k, 13, Kit.MONO_FONT) * _px(13) * 1.4 + 6 * k if card.get("sub", "") != "" else 0.0
	var tone: Color = card.get("tone", GOLD)
	var panel := _panel(Rect2(), CHAR, tone, 16)
	# Measure the wrapped heading at the same inset as the subtitle before centering the card.
	var title := _text(card.get("title", ""), Rect2(0, 0, w - 32 * k, 36 * k), 26, tone, Kit.TITLE_FONT, HORIZONTAL_ALIGNMENT_CENTER)
	var title_h := maxf(36 * k, title.get_minimum_size().y)
	var name_w := minf(w - 60 * k, 300 * k)
	if title.text == GAME:                 # the game's name is the gold logo, here as on the sideways title
		title_h = name_w * GOLD_LOGO.get_height() / GOLD_LOGO.get_width()
		title.self_modulate.a = 0.0
	title.size.y = title_h
	title.set_meta("box", title_h)
	var h := 26 * k + art + title_h + 4 * k + sub_h + body_h + (64 * k if not buttons.is_empty() else 12 * k)
	var r := Rect2((s.x - w) / 2.0, maxf(6 * k, (s.y - h) / 2.0), w, h)
	panel.position = r.position
	panel.size = r.size
	var y := r.position.y + 16 * k
	if art > 0.0 and logo != null:
		var pic := TextureRect.new()
		pic.texture = logo
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2(r.position.x, y)
		pic.size = Vector2(w, art - 6 * k)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pic)
		y += art
	title.position = Vector2(r.position.x + 16 * k, y)
	if title.text == GAME:
		var gold := TextureRect.new()
		gold.texture = GOLD_LOGO
		gold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gold.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gold.position = Vector2(r.get_center().x - name_w / 2.0, y)
		gold.size = Vector2(name_w, title_h)
		gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gold)
	y += title_h + 2 * k
	if card.get("sub", "") != "":
		_text(card.sub, Rect2(r.position.x + 16 * k, y, w - 32 * k, sub_h - 4 * k), 13, CREAM, Kit.MONO_FONT, HORIZONTAL_ALIGNMENT_CENTER)
		y += sub_h
	if body != "":
		_text(body, Rect2(r.position.x + 20 * k, y, w - 40 * k, body_h), 13, CREAM, Kit.UI_FONT, HORIZONTAL_ALIGNMENT_CENTER)
		y += body_h
	var bw := (w - 32 * k - (buttons.size() - 1) * 8 * k) / maxf(1, buttons.size())
	for i in buttons.size():
		var b: Array = buttons[i]
		_button(Rect2(r.position.x + 16 * k + i * (bw + 8 * k), r.end.y - 62 * k, bw, 48 * k), b[1], "", 4, true,
			_choose.bind(b[0]), "card:" + b[0])

## The sideways title (Duff approved GPT's widescreen title art, Dec 19): the painting is the whole
## backdrop, full-bleed and standing still, with the menu over the calm table along the bottom
## (Drive: Slop-Wars-Option4-Landscape-Title-Treatment-844x390.png). There are two paintings of the same
## scene, 16:9 and ultrawide; the one nearer the screen's shape is used. It covers the screen, but the
## lettering and the five foxes (each painting's `keep` box) are never cut: if covering would cut them
## the painting is moved, and if moving can't save them it is shrunk until they fit (espresso shows at
## the edges). Upright, the title is the card it always was.
const ESPRESSO := Color("#1c130e")
func _wide_title(s: Vector2) -> void:
	var back := _panel(Rect2(Vector2.ZERO, s), ESPRESSO, ESPRESSO, 0)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	# Room the buttons need under the foxes (the row and its bottom margin). The episode line may sit
	# over the foxes' feet, as it does in the approved mockup.
	var menu_h := 48.0 * k + 6.0 * k
	var pick := pick_backdrop(wide_art, s, menu_h)
	var tex: Texture2D = pick[0]
	var keep: Rect2 = pick[1]
	var r: Rect2 = pick[2]
	var holder := Control.new()
	holder.size = s
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(holder)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.position = r.position
	pic.size = r.size
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_meta("title_backdrop", true)
	pic.set_meta("keep", Rect2(r.position + keep.position * r.size, keep.size * r.size))
	pic.set_meta("keep_frac", keep)     # the test measures the box from where the picture really is
	holder.add_child(pic)
	# The menu along the bottom, over the table: the episode line, then the buttons in one row.
	var buttons: Array = card.get("buttons", []).duplicate()
	buttons.append(["settings", "Settings"])
	var pad := 6.0 * k
	var bh := 48.0 * k
	var gap := 10.0 * k
	var bw := minf(180.0 * k, (s.x * 0.92 - (buttons.size() - 1) * gap) / buttons.size())
	var row_w := buttons.size() * bw + (buttons.size() - 1) * gap
	var y := s.y - pad - bh
	var sub: String = card.get("sub", "")
	if sub != "":
		var sub_h := _px(13) * 1.35
		var l := _text(sub, Rect2(0, y - sub_h - 2.0 * k, s.x, sub_h), 13, CREAM, Kit.TITLE_FONT, HORIZONTAL_ALIGNMENT_CENTER)
		l.add_theme_color_override("font_outline_color", Color(ESPRESSO, 0.85))
		l.add_theme_constant_override("outline_size", maxi(4, int(3 * k)))
	var x := (s.x - row_w) / 2.0
	var first := true
	for b in buttons:
		var action: Callable = _choose.bind(b[0]) if b[0] != "settings" else func():
			tab = 3                    # it says Settings, so that's what it opens
			phone = true
			armed = false
			leaving = ""
			redraw()
		var btn := _button(Rect2(x, y, bw, bh), b[1], "", 4, true, action, "card:" + b[0] if b[0] != "settings" else "menu")
		btn.add_theme_stylebox_override("normal", _title_style(first))
		btn.add_theme_stylebox_override("hover", _title_style(true))
		btn.add_theme_stylebox_override("pressed", _title_style(true, true))
		# The approved mockup letters the buttons in the title's serif, larger than the HUD's.
		for c in box.get_children():
			if c is Label and c.get_meta("button_title", "") == btn.get_meta("key", "") and c.text == b[1]:
				c.add_theme_font_override("font", Kit.TITLE_FONT)
				c.add_theme_font_size_override("font_size", int(_px(17 if first else 16)))
				c.add_theme_color_override("font_color", Color("#f7e6c4"))
		if first and not prefs.get("reduce", false):
			# The one movement on the title: a slow brass glow on the first button (opacity only).
			var glow := Panel.new()
			glow.add_theme_stylebox_override("panel", _title_glow())
			glow.size = btn.size
			glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(glow)
			var t := glow.create_tween().set_loops()
			t.tween_property(glow, "modulate:a", 0.15, 4.0).set_trans(Tween.TRANS_SINE)
			t.tween_property(glow, "modulate:a", 0.8, 4.0).set_trans(Tween.TRANS_SINE)
		first = false
		x += bw + gap
	if not title_faded:
		# A gentle entrance after the studio splash: the composed screen fades in; nothing moves.
		title_faded = true
		if not prefs.get("reduce", false):
			for c in [holder] + box.get_children().filter(func(n): return n is Button or n is Label):
				c.modulate.a = 0.0
				c.create_tween().tween_property(c, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)

## Which painting to use, and where: [texture, keep, rect]. The one nearest the screen's shape goes
## first, but a painting that can cover the whole screen with its keep box safe beats one that would
## have to shrink (at 768x400, 1.92:1, the 16:9 painting can't cover it safely; the ultrawide can).
static func pick_backdrop(arts: Array, s: Vector2, reserve: float) -> Array:
	var order := arts.duplicate()
	order.sort_custom(func(a, b):
		var ra: float = a[0].get_size().x / a[0].get_size().y
		var rb: float = b[0].get_size().x / b[0].get_size().y
		return absf(log(ra / (s.x / s.y))) < absf(log(rb / (s.x / s.y))))
	for a in order:
		var r := backdrop_rect(a[0].get_size(), a[1], s, reserve)
		if r.grow(0.5).encloses(Rect2(Vector2.ZERO, s)):
			return [a[0], a[1], r]
	return [order[0][0], order[0][1], backdrop_rect(order[0][0].get_size(), order[0][1], s, reserve)]

## Where the painting goes on a `s`-sized screen: covering it, centred, unless that would cut the
## `keep` box (fractions of the painting) or leave less than `reserve` px under it for the menu; then
## moved, and if need be shrunk, until `keep` is whole with the menu's room below it.
static func backdrop_rect(ts: Vector2, keep: Rect2, s: Vector2, reserve := 0.0) -> Rect2:
	var room := Vector2(s.x, s.y - reserve)     # where the keep box has to fit
	var sc := maxf(s.x / ts.x, s.y / ts.y)
	var size := ts * sc
	var pos := (s - size) / 2.0
	for axis in 2:
		var lo: float = pos[axis] + keep.position[axis] * size[axis]
		var hi: float = pos[axis] + keep.end[axis] * size[axis]
		if lo < 0.0:
			pos[axis] = minf(0.0, pos[axis] - lo)
		elif hi > room[axis]:
			pos[axis] = maxf(s[axis] - size[axis], pos[axis] - (hi - room[axis]))
	var k0 := Rect2(pos + keep.position * size, keep.size * size)
	if k0.position.x >= -0.5 and k0.position.y >= -0.5 and k0.end.x <= room.x + 0.5 and k0.end.y <= room.y + 0.5:
		return Rect2(pos, size)
	# Covering can't do it: fit the keep box (with a little air) into the room above the menu, centred.
	sc = minf(room.x / (keep.size.x * ts.x), room.y / (keep.size.y * ts.y)) * 0.98
	size = ts * sc
	var keep_c := (keep.position + keep.size / 2.0) * size
	pos = room / 2.0 - keep_c
	return Rect2(pos, size)

func _title_style(lit: bool, pressed := false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#2a1a12", 0.92) if not pressed else Color("#3a2416", 0.95)
	st.border_color = Color(GOLD, 0.95 if lit else 0.55)
	st.set_border_width_all(maxi(2, int(1.5 * k)))
	st.set_corner_radius_all(int(6 * k))
	return st

func _title_glow() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(GOLD, 0.0)
	st.border_color = Color("#ffd896")
	st.set_border_width_all(maxi(3, int(2.5 * k)))
	st.set_corner_radius_all(int(6 * k))
	st.shadow_color = Color("#ffbf5a", 0.35)
	st.shadow_size = int(6 * k)
	return st

func _phone(s: Vector2) -> void:
	var shade := _panel(Rect2(Vector2.ZERO, s), Color(INK, 0.7), INK, 0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var w := minf(s.x - 16 * k, 520 * k)
	var h := minf(s.y - 16 * k, 520 * k)
	var r := Rect2((s.x - w) / 2.0, (s.y - h) / 2.0, w, h)
	_panel(r, CHAR, GOLD, 18)
	var tabs := ["Messages", "Team", "Progress", "Settings"]
	var tw := (w - 20 * k - 50 * k) / tabs.size()
	for i in tabs.size():
		_button(Rect2(r.position + Vector2(10 * k + i * tw, 10 * k), Vector2(tw - 4 * k, 44 * k)), tabs[i], "", 3 if i == tab else 4, true,
			func():
				tab = i
				redraw(), "tab:" + tabs[i])
	_button(Rect2(r.position + Vector2(w - 54 * k, 10 * k), Vector2(44, 44) * k), "X", "", 1, true, func():
		phone = false
		if card.get("title_art", false):
			tab = 0                    # in the game the phone opens on Messages the first time, whatever was read on the title
		redraw()
		phone_closed.emit(), "close")
	var inner := Rect2(r.position + Vector2(16, 64) * k, r.size - Vector2(32, 76) * k)
	match tab:
		0:
			var px := 12
			var y := inner.end.y
			for i in range(history.size() - 1, -1, -1):
				var lh := _lines(history[i], inner.size.x, px) * _px(px) * 1.36 + 6 * k
				y -= lh
				if y < inner.position.y:
					break
				_text(history[i], Rect2(inner.position.x, y, inner.size.x, lh), px, CREAM if i == history.size() - 1 else DIM)
			if history.is_empty():
				_text("Nothing yet. It’s a quiet morning.", inner, 13, DIM)
		1:
			var row := minf(64 * k, inner.size.y / 5.0)
			for n in D.FOXES.size():
				var f: Dictionary = D.FOX[D.FOXES[n]]
				var at := inner.position + Vector2(0, n * row)
				_panel(Rect2(at, Vector2(6 * k, row - 8 * k)), f.color, f.color, 3)
				_text(("Fable" if fable and D.FOXES[n] == "claude" else f.name) + " · " + f.title, Rect2(at + Vector2(14 * k, 0), Vector2(inner.size.x, 20 * k)), 15, f.color, Kit.TITLE_FONT)
				_text(f.blurb, Rect2(at + Vector2(14 * k, 21 * k), Vector2(inner.size.x - 14 * k, row - 24 * k)), 12, CREAM)
		2:
			var y := inner.position.y
			for c in CHAPTERS:
				var state := "—"
				if c[0] in progress.done:
					state = "closed"
				elif c[0] == progress.chapter:
					state = "in progress"
				_text(c[1], Rect2(inner.position.x, y, inner.size.x, 22 * k), 16, CREAM, Kit.TITLE_FONT)
				_text(state.to_upper(), Rect2(inner.position.x, y, inner.size.x, 22 * k), 11, GREEN if state == "closed" else GOLD, Kit.MONO_FONT,
					HORIZONTAL_ALIGNMENT_RIGHT)
				y += 30 * k
			_text("%s" % [
				"NOT SAVED: the save file can’t be written." if run_owed
					else "Saved, but this browser is slow to keep it. Wait a few seconds before you close the tab." if slow_to_keep
					else "Saved automatically after every scene and every wave of a fight."],
				Rect2(inner.position.x, y + 8 * k, inner.size.x, 80 * k), 12, DIM, Kit.MONO_FONT)
		3:
			var names := [["reduce", "Reduce motion"], ["large", "Larger text"], ["sound", "Sound"]]
			var bh := minf(46 * k, (inner.size.y - 16 * k) / 5.0)
			for i in names.size():
				var key: String = names[i][0]
				_button(Rect2(inner.position + Vector2(0, i * (bh + 5 * k)), Vector2(inner.size.x, bh)),
					"%s: %s" % [names[i][1], "ON" if prefs[key] else "OFF"], "", 3 if prefs[key] else 4, true,
					_choose.bind("set:" + key), "set:" + key)
			_button(Rect2(inner.position + Vector2(0, 3 * (bh + 5 * k)), Vector2(inner.size.x / 2.0 - 3 * k, bh)),
				"Not saved. Tap again to restart" if leaving == "restart" else "Tap again to restart" if armed else "Restart incident", "", 1, progress.chapter in CHAPTERS.map(func(c): return c[0]), func():
					if armed:
						chose.emit("restart")
					else:
						armed = true
						redraw(), "restart")
			_button(Rect2(inner.position + Vector2(inner.size.x / 2.0 + 3 * k, 3 * (bh + 5 * k)), Vector2(inner.size.x / 2.0 - 3 * k, bh)),
				"Not saved. Tap again to quit" if leaving == "title" else "Title screen", "", 1, true, _choose.bind("title"), "title")
			# Which build this is, so a review can name the exact commit it played. Beside it, the licenses, and in a phone
			# build from the download page a look for a newer one (the player asks here; on its own it only speaks on
			# the title screen).
			var up := get_node_or_null("/root/Updater")
			var keys := [["Licenses", "licenses", func(): add_child(Licenses.new())]]
			if up != null and up.on:
				keys.push_front(["Check for updates", "update", func():
					up.look(true)
					redraw()
					await up.checked
					if is_inside_tree() and phone:
						redraw()])
			var y5 := inner.position.y + 4 * (bh + 5 * k)
			var kw := inner.size.x / 2.0 - 3 * k if keys.size() == 1 else inner.size.x * 0.31
			var kx := inner.end.x - keys.size() * kw - (keys.size() - 1) * 5 * k
			_text("Not saved. It won’t be kept next time." if unsaved else "Build " + build_id() + ("" if up == null or up.said == "" else "\n" + up.said), Rect2(inner.position.x, y5 + 2 * k, kx - inner.position.x - 6 * k, bh * 1.6),
				11 if keys.size() == 1 else 10, DIM, Kit.MONO_FONT).set_meta("build", build_id())
			for i in keys.size():
				_button(Rect2(kx + i * (kw + 5 * k), y5, kw, bh), keys[i][0], "", 4, true, keys[i][2], keys[i][1])

## The build stamp: `res://build_stamp.txt`, written from the commit by tools/stamp_build.sh just
## before an export (never committed). A build made without it says so.
static func build_id() -> String:
	if not FileAccess.file_exists(BUILD_STAMP):
		return "unstamped (dev)"
	return FileAccess.get_file_as_string(BUILD_STAMP).strip_edges()

# ---------------------------------------------------------------- parts

func _panel(r: Rect2, fill := Color(CHAR, 0.92), edge := Color(GOLD, 0.55), radius := 10.0) -> Panel:
	var p := Panel.new()
	if radius > 0 and fill.v > 0.3:         # a lit Focus pip, a fox's colour beside his line
		var pip := Plate.make(fill, 0.0, Color(0, 0, 0, 0), radius * k * 0.7)
		pip.trim = maxf(1.0, 0.9 * k)
		p.add_theme_stylebox_override("panel", pip)
	elif radius > 0:
		p.add_theme_stylebox_override("panel", _board(fill.a, edge, radius))
	else:                                   # the shade behind a card, not a thing
		var shade := StyleBoxFlat.new()
		shade.bg_color = Color(0.07, 0.045, 0.03, fill.a) if fill.v < 0.12 else fill
		p.add_theme_stylebox_override("panel", shade)
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(p)
	return p

## A walnut board with a brass edge; `edge` in any other colour is let in beside the brass (whose line it is).
func _board(alpha: float, edge: Color, radius: float) -> StyleBox:
	var b := Plate.make(Color(0.07, 0.05, 0.09, alpha), 0.0, Color(edge, 1.0), radius * k * 0.7)
	b.color = Color(Plate.BOARD, maxf(alpha, 0.94))
	b.edge = Color(Plate.EDGE, clampf(edge.a + 0.35, 0.0, 1.0))
	b.trim = maxf(1.5, 1.6 * k)
	return b

## Font size on screen: the layout's scale, and the player's "larger text" on everything.
func _px(px: int) -> float:
	return px * k * (1.14 if prefs.large else 1.0)

func _text(text: String, r: Rect2, px: int, color: Color, font: Font = Kit.UI_FONT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", maxi(6, int(_px(px))))
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", int(px * 0.12 * k))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = align
	l.clip_text = false
	l.position = r.position
	l.size = r.size
	l.set_meta("box", r.size.y)      # a wrapping label grows past this by itself; the tests compare
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return l

## `cue` is what the scan says about this job, [words, right call]: a third line, green or red,
## or gold when it is evidence to weigh rather than a verdict (right call is null).
## The biggest size (at most 15) at which `title` fits its button's title space, on one line or wrapped.
func _title_px(r: Rect2, title: String, sub: String, cue: Array) -> int:
	var area := _title_area(r, sub, cue)
	var px := 15
	while px > 8 and (_lines(title, area.x, px) * _px(px) * 1.25 > area.y or _broken(title, area.x, px)):
		px -= 1
	return px

## Is a word of it too long for the line? It would lose its last letter to the next one ("Message / s", upright).
func _broken(title: String, w: float, px: int) -> bool:
	return Array(title.replace("\n", " ").split(" ")).any(func(word): return Kit.UI_FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(6, int(_px(px)))).x > w)

func _title_area(r: Rect2, sub: String, cue: Array) -> Vector2:
	var two := sub != ""
	var three := two and not cue.is_empty()
	return Vector2(r.size.x - (18 if two else 12) * k, r.size.y * (0.46 if three else (0.6 if two else 1.0)) - 3 * k)

func _button(r: Rect2, title: String, sub: String, tint_i: int, enabled: bool, action: Callable, key := "", cue: Array = []) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.disabled = not enabled
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("label", title)
	b.set_meta("key", key)
	b.set_meta("sub", sub)
	b.set_meta("cue", cue)
	var tint: Color = TINTS[tint_i]
	if tint_i == 3 and fable:
		tint = FABLE
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := _board(1.0, GOLD, 9.0)
		sb.color = {"normal": Color("#5c3a24"), "hover": Color("#5c3a24"), "pressed": Color("#4a2e1c"), "disabled": Color("#2a1c15")}[state]
		sb.sunk = state == "pressed"
		sb.tab = tint if enabled else Color(tint.darkened(0.55), 1.0)
		sb.edge = Color(Plate.EDGE, 1.0 if enabled else 0.35)
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect(action)
	box.add_child(b)
	var two := sub != ""
	var three := two and not cue.is_empty()
	var area := _title_area(r, sub, cue)
	var px := _title_px(r, title, sub, cue)
	var t := _text(title, Rect2(r.position + Vector2((12 if two else 8) * k, 3 * k), area), px, CREAM if enabled else DIM, Kit.UI_FONT)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.set_meta("fits", _lines(title, area.x, px) * _px(px) * 1.25 <= area.y)
	t.set_meta("button_title", key)
	if not two:
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		_text(sub, Rect2(r.position + Vector2(12 * k, r.size.y * (0.46 if three else 0.62)), Vector2(r.size.x - 16 * k, r.size.y * (0.26 if three else 0.36))), 10,
			(GOLD if enabled else RED), Kit.MONO_FONT).clip_text = true
		if three:
			_text(cue[0], Rect2(r.position + Vector2(12 * k, r.size.y - 18 * k), Vector2(r.size.x - 16 * k, 15 * k)), 10,
				(GOLD if cue[1] == null else (GREEN if cue[1] else RED)), Kit.MONO_FONT).clip_text = true
	return b

## How many lines `text` takes at `px` in a column `w` wide, measured in the font it is drawn in.
## Words wrap whole, so a line's leftover space is counted too.
func _lines(text: String, w: float, px: int, font: Font = Kit.UI_FONT) -> int:
	var n := 0
	var size_px := maxi(6, int(_px(px)))
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	for part in text.split("\n"):
		var x := 0.0
		var lines := 1
		for word in part.split(" "):
			var ww := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
			if x > 0.0 and x + space + ww > w:
				lines += 1
				x = ww
			else:
				x += (space if x > 0.0 else 0.0) + ww
		n += lines
	return n

## Every button on screen, for the touch tests: [{key, label, sub, rect, disabled}].
func buttons() -> Array:
	var out: Array = []
	for c in box.get_children():
		if c is Button and not c.is_queued_for_deletion():
			out.append({"key": c.get_meta("key", ""), "label": c.get_meta("label", ""), "sub": c.get_meta("sub", ""),
				"rect": c.get_global_rect(), "disabled": c.disabled, "cue": c.get_meta("cue", [])})
	return out
