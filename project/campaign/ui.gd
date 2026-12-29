extends RefCounted
## Small builders for the campaign's screens: slanted panels, buttons sized for a thumb, bars,
## portraits, and the tweens that slide them in. Everything is built in code (no .tscn), like the
## episode's HUD, so the layout follows the screen's real size.

const D = preload("res://campaign/data.gd")
const Plate = preload("res://skin/plate.gd")
const TITLE := preload("res://fonts/DejaVuSerif-Bold.ttf")
const BODY := preload("res://fonts/Lato-Bold.ttf")
const MONO := preload("res://fonts/DejaVuSansMono-Bold.ttf")
const SLANT := preload("res://fonts/FreeSansBoldOblique.ttf")
const INK := Color("#141219")
const CHAR := Color("#221f2b")
const GOLD := Color("#f2bf73")
const CREAM := Color("#f7f2df")
const DIM := Color("#b9a792")
const RED := Color("#ff5a4a")
const GREEN := Color("#8fe3b4")
const CYAN := Color("#3fe6ff")
const PORTRAITS := {"vig": preload("res://portraits/vig.png"), "blitzo": preload("res://portraits/blitzo.png"),
	"torque": preload("res://portraits/torque.png"), "claude": preload("res://portraits/claude.png"),
	"draper": preload("res://portraits/draper.png")}
const DOOR := preload("res://skin/duff.png")      # Duff talks through his office door
const LOGO := preload("res://title/logo.png")
const MIN_TAP := 64.0

## A board of walnut, a brass plate or an enamel one, from the colour asked for (skin/plate.gd).
static func style(color: Color, skew := 0.0, border := Color(0, 0, 0, 0), radius := 6) -> StyleBox:
	return Plate.make(color, skew, border, radius)

static func panel(parent: Node, rect: Rect2, color := Color(0.08, 0.07, 0.1, 0.92), skew := 0.0, border := Color(0, 0, 0, 0)) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	var board := style(color, skew, border)
	board.studs = border.a > 0.0 and skew == 0.0
	p.add_theme_stylebox_override("panel", board)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

static func label(parent: Node, text: String, at: Vector2, size: int, color := CREAM, font: Font = BODY, width := 0.0,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(4, size / 6) if color.get_luminance() > 0.1 else 0)      # dark letters on a light plate need none
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if width > 0:
		# Wrap first, then size: a Label that doesn't wrap yet won't shrink below its one-line
		# width, so setting the size first left long lines running off the screen (Duff, Dec 18).
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size.x = width
	parent.add_child(l)
	if width > 0:
		# Once more in the tree: a deferred minimum-size update from before the wrap was switched
		# on can still widen it to the one-line width.
		l.size = Vector2(width, 0)
		l.set_deferred("size", Vector2(width, 0))
	return l

static func button(parent: Node, text: String, rect: Rect2, color := GOLD, size := 26, skew := -0.18, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = Vector2(rect.size.x, maxf(rect.size.y, MIN_TAP))
	b.add_theme_font_override("font", SLANT)
	b.add_theme_font_size_override("font_size", size)
	var plate := style(color, skew)
	if rect.size.x < 90.0:      # INFO, upright: the words need the room more than the margins do
		plate.content_margin_left = 6
		plate.content_margin_right = 6
	var ink: Color = plate.ink()
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", Color(CREAM, 0.4))
	b.add_theme_stylebox_override("normal", plate)
	b.add_theme_stylebox_override("hover", plate)
	var held := style(color.darkened(0.12), skew, CREAM)
	held.material = plate.material
	held.color = plate.color.darkened(0.12)
	held.inlay = Color(0, 0, 0, 0)
	held.sunk = true
	b.add_theme_stylebox_override("pressed", held)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var off := style(Color(0.16, 0.12, 0.10, 0.85), skew)
	off.edge = Color(off.edge, 0.35)
	b.add_theme_stylebox_override("disabled", off)
	b.disabled = not enabled
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	return b

static func bar(parent: Node, rect: Rect2, frac: float, color: Color, back := Color(0, 0, 0, 0.55)) -> ColorRect:
	var bg := ColorRect.new()
	bg.position = rect.position
	bg.size = rect.size
	bg.color = back
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	var fg := ColorRect.new()
	fg.size = Vector2(rect.size.x * clampf(frac, 0.0, 1.0), rect.size.y)
	fg.color = color
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fg.name = "fill"
	bg.add_child(fg)
	return bg

static func set_bar(bg: ColorRect, frac: float, time := 0.35) -> void:
	var fg: ColorRect = bg.get_node("fill")
	var to := Vector2(bg.size.x * clampf(frac, 0.0, 1.0), bg.size.y)
	if time <= 0.0 or still:
		fg.size = to
		return
	bg.create_tween().tween_property(fg, "size", to, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

static func name_of(id: String) -> String:
	if D.FOX.has(id):
		return D.FOX[id].name
	if D.ENEMY.has(id):
		return D.ENEMY[id].name
	return {"duff": "Duff", "crew": "Everyone", "narrator": ""}.get(id, id.capitalize())

static func color_of(id: String) -> Color:
	if D.FOX.has(id):
		return D.FOX[id].color
	if D.FOE_COLOR.has(id):
		return D.FOE_COLOR[id]
	return {"duff": Color("#8fb0ff")}.get(id, GOLD)

## Expression portraits (Duff, Dec 18: "Both" = painted faces now, 3D face rigging later): a fox's
## painting for a mood lives at portraits/<id>_<mood>.png. A mood with no painting yet falls back to
## the fox's neutral one, so faces can be added one file at a time with no code change.
const MOODS := ["angry", "worried", "smug", "happy"]

static func portrait_texture(id: String, mood := "") -> Texture2D:
	if mood in MOODS:
		var path := "res://portraits/%s_%s.png" % [id, mood]
		if ResourceLoader.exists(path):
			return load(path)
	if id == "duff":
		return DOOR
	if PORTRAITS.has(id):
		return PORTRAITS[id]
	var foe := "res://foes/portraits/%s.webp" % id      # the enemies who talk: pictures of their own models
	return load(foe) if D.ENEMY.has(id) and ResourceLoader.exists(foe) else null

## A square portrait: the painting for the five foxes, the enemies' own faces, a
## placeholder card for anyone else.
static func portrait(parent: Node, id: String, rect: Rect2, mood := "") -> Control:
	var holder := Control.new()
	holder.position = rect.position
	holder.size = rect.size
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var back := ColorRect.new()
	back.size = rect.size
	back.color = color_of(id).darkened(0.35)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(back)
	if portrait_texture(id, mood) != null:
		var t := TextureRect.new()
		t.texture = portrait_texture(id, mood)
		# Expand mode first, then size: with the default mode the rect can't shrink below the
		# 627 px painting, so the 110 px frame showed only its top-left corner, an ear (Duff, Dec 18).
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.size = rect.size
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(t)
	else:      # nobody left without a picture of his own; a brass plate with an initial, if there ever is
		back.color = color_of(id).darkened(0.45)
		var initial := label(holder, name_of(id).substr(0, 1), Vector2.ZERO, int(rect.size.y * 0.62), GOLD, TITLE, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		initial.position.y = rect.size.y * 0.08
	# A brass frame round it, inside the picture's own space.
	var frame := Panel.new()
	frame.size = rect.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = Plate.EDGE
	rim.set_border_width_all(3 if rect.size.y > 80 else 2)
	rim.border_width_bottom -= 1
	rim.shadow_color = Color(0.05, 0.02, 0.01, 0.0)
	frame.add_theme_stylebox_override("panel", rim)
	holder.add_child(frame)
	return holder

## The game's own name, in the gold Duff picked, as wide as `w` and centred on `mid`.
static func logo(parent: Node, mid: float, y: float, w: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = LOGO
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(w, w * LOGO.get_height() / LOGO.get_width())
	t.position = Vector2(mid - w / 2.0, y)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

## A name on a small walnut plate of its own, so it reads over whatever is behind it.
static func nameplate(parent: Node, text: String, at: Vector2, size: int, color: Color) -> void:
	var w := SLANT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var tall := SLANT.get_height(size)
	panel(parent, Rect2(at - Vector2(12, 2), Vector2(w + 24, tall + 3)), Color(0.07, 0.05, 0.09, 0.95), -0.12)
	label(parent, text, at, size, color.lightened(0.18) if color.get_luminance() < 0.5 else color, SLANT)

## The dialogue box, laid out so the words and SKIP never share space (Codex review of PR #22:
## SKIP covered the third wrapped line). The box grows to fit the wrapped text, and SKIP sits in its
## own footer row under it. Rects are in screen space for a w x h screen.
const SAY_SIZE := 26
const SAY_TOP := 54.0      # text starts under the portrait, which hangs 64 px above the box
const SKIP_SIZE := Vector2(136, 64)
static func say_layout(words: String, w: float, h: float, wide := false) -> Dictionary:
	if wide:
		return say_layout_wide(words, w, h)
	var text_w := w - 60.0
	var text_h := BODY.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, text_w, SAY_SIZE).y + 8.0
	var box_h := maxf(210.0, SAY_TOP + text_h + 12.0 + SKIP_SIZE.y + 12.0)
	var box := Rect2(10, h - box_h - 14, w - 20, box_h)
	return {
		"box": box,
		"text": Rect2(box.position + Vector2(20, SAY_TOP), Vector2(text_w, text_h)),
		"skip": Rect2(Vector2(w - 24 - SKIP_SIZE.x, box.end.y - 12 - SKIP_SIZE.y), SKIP_SIZE),
	}

## Sideways the box is a centred band at most 980 wide along the bottom, and SKIP sits at its right end
## beside the words instead of in a row under them, so the box stays short and the speaker shows above it.
const SAY_WIDE_MAX := 980.0
static func say_layout_wide(words: String, w: float, h: float) -> Dictionary:
	var bw := minf(w - 40.0, SAY_WIDE_MAX)
	var text_w := bw - 40.0 - SKIP_SIZE.x - 16.0
	var text_h := BODY.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, text_w, SAY_SIZE).y + 8.0
	var box_h := maxf(124.0, SAY_TOP + text_h + 14.0)
	var box := Rect2((w - bw) / 2.0, h - box_h - 12.0, bw, box_h)
	return {
		"box": box,
		"text": Rect2(box.position + Vector2(20, SAY_TOP), Vector2(text_w, text_h)),
		"skip": Rect2(Vector2(box.end.x - 14 - SKIP_SIZE.x, box.end.y - 14 - SKIP_SIZE.y), SKIP_SIZE),
	}

## Reduced motion: nothing slides or pops in, it only fades (campaign.gd sets it).
static var still := false

static func slide_in(node: Control, from: Vector2, time := 0.28, delay := 0.0) -> Tween:
	var to := node.position
	node.position = to if still else to + from
	node.modulate.a = 0.0
	var t := node.create_tween().set_parallel(true)
	t.tween_property(node, "position", to, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	t.tween_property(node, "modulate:a", 1.0, time * 0.6).set_delay(delay)
	return t

static func pop_in(node: Control, time := 0.25, delay := 0.0) -> Tween:
	node.pivot_offset = node.size / 2
	node.scale = Vector2.ONE if still else Vector2(0.6, 0.6)
	node.modulate.a = 0.0
	var t := node.create_tween().set_parallel(true)
	t.tween_property(node, "scale", Vector2.ONE, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	t.tween_property(node, "modulate:a", 1.0, time * 0.5).set_delay(delay)
	return t

static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
