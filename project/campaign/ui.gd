extends RefCounted
## Small builders for the campaign's screens: slanted panels, buttons sized for a thumb, bars,
## portraits, and the tweens that slide them in. Everything is built in code (no .tscn), like the
## episode's HUD, so the layout follows the screen's real size.

const D = preload("res://campaign/data.gd")
const TITLE := preload("res://fonts/DejaVuSerif-Bold.ttf")
const BODY := preload("res://fonts/Lato-Bold.ttf")
const MONO := preload("res://fonts/DejaVuSansMono-Bold.ttf")
const SLANT := preload("res://fonts/FreeSansBoldOblique.ttf")
const INK := Color("#141219")
const CHAR := Color("#221f2b")
const GOLD := Color("#f2bf73")
const CREAM := Color("#f7f2df")
const DIM := Color("#a79fb3")
const RED := Color("#ff5a4a")
const GREEN := Color("#8fe3b4")
const CYAN := Color("#3fe6ff")
const PORTRAITS := {"vig": preload("res://portraits/vig.png"), "blitzo": preload("res://portraits/blitzo.png"),
	"torque": preload("res://portraits/torque.png"), "claude": preload("res://portraits/claude.png")}
const MIN_TAP := 64.0

static func style(color: Color, skew := 0.0, border := Color(0, 0, 0, 0), radius := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.skew = Vector2(skew, 0)
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	if border.a > 0:
		s.border_color = border
		s.set_border_width_all(3)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func panel(parent: Node, rect: Rect2, color := Color(0.08, 0.07, 0.1, 0.92), skew := 0.0, border := Color(0, 0, 0, 0)) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", style(color, skew, border))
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
	l.add_theme_constant_override("outline_size", maxi(4, size / 6))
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
	var ink := INK if color.get_luminance() > 0.45 else CREAM
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.45))
	b.add_theme_stylebox_override("normal", style(color, skew))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.12), skew))
	b.add_theme_stylebox_override("pressed", style(color.darkened(0.18), skew, CREAM))
	b.add_theme_stylebox_override("focus", style(color, skew, CREAM))
	b.add_theme_stylebox_override("disabled", style(Color(color.darkened(0.55), 0.8), skew))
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
	if time <= 0.0:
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
	if D.GREY.has(D.ENEMY.get(id, {}).get("model", "").trim_prefix("grey:")):
		return D.GREY[D.ENEMY[id].model.trim_prefix("grey:")][1]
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
	return PORTRAITS.get(id)

## A square portrait: the delivered painting for the four rigged foxes, a placeholder card for the rest.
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
	if PORTRAITS.has(id):
		var t := TextureRect.new()
		t.texture = portrait_texture(id, mood)
		# Expand mode first, then size: with the default mode the rect can't shrink below the
		# 627 px painting, so the 110 px frame showed only its top-left corner, an ear (Duff, Dec 18).
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.size = rect.size
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(t)
	else:
		var stripe := ColorRect.new()
		stripe.size = Vector2(rect.size.x * 1.6, rect.size.y * 0.22)
		stripe.position = Vector2(-rect.size.x * 0.3, rect.size.y * 0.62)
		stripe.rotation = -0.35
		stripe.color = color_of(id)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(stripe)
		var initial := label(holder, name_of(id).substr(0, 1), Vector2.ZERO, int(rect.size.y * 0.62), CREAM, SLANT, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		initial.position.y = rect.size.y * 0.08
		if D.ENEMY.has(id):
			# Villains get a visor line across the letter: they are not foxes.
			var visor := ColorRect.new()
			visor.size = Vector2(rect.size.x * 0.7, rect.size.y * 0.07)
			visor.position = Vector2(rect.size.x * 0.15, rect.size.y * 0.42)
			visor.color = D.GREY.get(D.ENEMY[id].model.trim_prefix("grey:"), [0, 0, CYAN])[2]
			visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(visor)
	return holder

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

static func slide_in(node: Control, from: Vector2, time := 0.28, delay := 0.0) -> Tween:
	var to := node.position
	node.position = to + from
	node.modulate.a = 0.0
	var t := node.create_tween().set_parallel(true)
	t.tween_property(node, "position", to, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	t.tween_property(node, "modulate:a", 1.0, time * 0.6).set_delay(delay)
	return t

static func pop_in(node: Control, time := 0.25, delay := 0.0) -> Tween:
	node.pivot_offset = node.size / 2
	node.scale = Vector2(0.6, 0.6)
	node.modulate.a = 0.0
	var t := node.create_tween().set_parallel(true)
	t.tween_property(node, "scale", Vector2.ONE, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	t.tween_property(node, "modulate:a", 1.0, time * 0.5).set_delay(delay)
	return t

static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
