extends StyleBox
## What every box and button in the game is made of: a board of walnut, a plate of brass or a plate of enamel, with a
## worn brass edge. The same materials as the studio (sets/README.md) and the title's buttons. It keeps to the rect
## and the slant it is given, so a screen's layout doesn't know the difference.
##
## Plate.make(color, slant, edge, radius) picks the material from the colour asked for:
##   dark or quiet colours -> walnut · the studio's gold -> brass · anything else -> enamel in that colour

const WALNUT := preload("res://skin/walnut.png")
const BRASS := preload("res://skin/brass.png")
const ENAMEL := preload("res://skin/enamel.png")
const TILE := 512.0
const GOLD := Color("#f2bf73")
const EDGE := Color("#c48d3c")
const LIT := Color("#ffe6ad")
const BOARD := Color("#3a2418")        # a panel
const PLANK := Color("#7a4e30")        # a quiet button

@export var material := "walnut"       # walnut | brass | enamel
@export var color := BOARD
@export var skew := Vector2.ZERO
@export var edge := EDGE               # the metal round it; its alpha 0 is none
@export var inlay := Color(0, 0, 0, 0) # a thin line of colour let in beside the metal: whose board it is
@export var trim := 2.5                # how wide the metal is
@export var radius := 6.0
@export var studs := false             # four brass pins, on a board big enough for them
@export var sunk := false              # a button held down: lit from below
@export var tab := Color(0, 0, 0, 0)   # an enamel tab down the left side (the prologue's fox buttons)
@export var shadow := 0.4
var bg_color: Color:                   # what it reads as, for whoever puts words on it
	get: return color

## A colour asked for by the old flat screens, as a material.
static func make(asked: Color, slant := 0.0, border := Color(0, 0, 0, 0), corner := 6.0) -> StyleBox:
	var p = load("res://skin/plate.gd").new()
	p.skew = Vector2(slant, 0)
	p.radius = corner
	var quiet := asked.s < 0.35 and asked.v < 0.75         # the lilac and the near-black ones
	if asked.v < 0.45 or quiet:
		p.material = "walnut"
		p.color = Color(PLANK if quiet and asked.v > 0.3 else BOARD, asked.a)
		if asked.v < 0.45 and asked.s > 0.4 and asked.v > 0.12:      # a dark colour: the wood is stained with it
			p.color = Color(BOARD.lerp(asked, 0.6), asked.a)
	elif absf(asked.h - GOLD.h) < 0.03 and asked.s < 0.7 and asked.s > 0.3:
		p.material = "brass"
		p.color = Color(asked.lerp(Color("#eca53c"), 0.55), asked.a)
	else:
		p.material = "enamel"
		p.color = asked
	if border.a > 0.0:
		p.edge = Color(EDGE, border.a)
		if not (absf(border.h - GOLD.h) < 0.04 and border.s < 0.7):
			p.inlay = border
	elif p.material == "walnut" and asked.a < 0.7:
		p.edge = Color(EDGE, asked.a * 0.6)
	p.shadow = 0.4 * clampf(asked.a, 0.0, 1.0)
	p.content_margin_left = 14
	p.content_margin_right = 14
	p.content_margin_top = 8
	p.content_margin_bottom = 8
	return p

## Letters that read on it.
func ink() -> Color:
	return Color("#1d120b") if material != "walnut" and color.get_luminance() > 0.45 else Color("#f7f2df")

func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(6.0).grow_individual(absf(skew.x) * rect.size.y / 2.0, 0, absf(skew.x) * rect.size.y / 2.0, 0)

func _draw(ci: RID, rect: Rect2) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	RenderingServer.canvas_item_set_default_texture_repeat(ci, RenderingServer.CANVAS_ITEM_TEXTURE_REPEAT_ENABLED)
	var mid := rect.get_center().y
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	if shadow > 0.0 and color.a > 0.8:
		var under := Rect2(rect.position + Vector2(1.5, 3.5), rect.size)
		_fill(ci, _shape(under, r + 1.0, mid), Color(0.03, 0.015, 0.01, shadow), Color(0.03, 0.015, 0.01, shadow), null, under)
	var inner := rect
	if edge.a > 0.0 and trim > 0.0:
		var hi := Color(edge.lerp(LIT, 0.55), edge.a)
		var lo := Color(edge.darkened(0.5), edge.a)
		_fill(ci, _shape(rect, r, mid), lo if sunk else hi, hi if sunk else lo, BRASS, rect)
		inner = rect.grow(-trim)
		r = maxf(r - trim * 0.6, 0.0)
		_fill(ci, _shape(inner, r, mid), Color(0.06, 0.03, 0.02, color.a), Color(0.06, 0.03, 0.02, color.a), null, inner)
		inner = inner.grow(-1.0)
	if inlay.a > 0.0:
		_fill(ci, _shape(inner, r, mid), inlay, inlay.darkened(0.25), ENAMEL, inner)
		inner = inner.grow(-2.0)
		r = maxf(r - 1.5, 0.0)
	var tex: Texture2D = {"walnut": WALNUT, "brass": BRASS, "enamel": ENAMEL}[material]
	var top := color.lightened(0.14 if material != "walnut" else 0.07)
	var low := color.darkened(0.20)
	top.a = color.a
	low.a = color.a
	_fill(ci, _shape(inner, r, mid), low if sunk else top, top if sunk else low, tex, inner)
	if tab.a > 0.0:
		_fill(ci, _shape(Rect2(inner.position, Vector2(clampf(inner.size.y * 0.11, 5.0, 14.0), inner.size.y)), minf(r, 3.0), mid), tab.lightened(0.15), tab.darkened(0.2), ENAMEL, inner)
	# Light caught along the top edge, and the dark under the bottom one.
	var lean := func(p: Vector2) -> Vector2: return Vector2(p.x - skew.x * (p.y - mid), p.y)
	var a := inner.position + Vector2(r, 0.8)
	var b := Vector2(inner.end.x - r, inner.position.y + 0.8)
	var c := Vector2(inner.position.x + r, inner.end.y - 0.8)
	var d := inner.end - Vector2(r, 0.8)
	var glint := Color(1.0, 0.93, 0.78, (0.42 if material != "walnut" else 0.20) * color.a)
	var gloom := Color(0.05, 0.02, 0.01, 0.40 * color.a)
	RenderingServer.canvas_item_add_line(ci, lean.call(a), lean.call(b), gloom if sunk else glint, 1.4, true)
	RenderingServer.canvas_item_add_line(ci, lean.call(c), lean.call(d), glint if sunk else gloom, 1.4, true)
	if studs and inner.size.x > 160.0 and inner.size.y > 70.0:
		for at in [inner.position + Vector2(9, 9), Vector2(inner.end.x - 9, inner.position.y + 9), Vector2(inner.position.x + 9, inner.end.y - 9), inner.end - Vector2(9, 9)]:
			var p: Vector2 = lean.call(at)
			RenderingServer.canvas_item_add_circle(ci, p + Vector2(0.6, 1.2), 3.4, Color(0.04, 0.02, 0.01, 0.6 * color.a), true)
			RenderingServer.canvas_item_add_circle(ci, p, 3.0, Color(EDGE, edge.a), true)
			RenderingServer.canvas_item_add_circle(ci, p - Vector2(0.8, 0.9), 1.3, Color(LIT, edge.a), true)

## A rounded rect leaning by `skew` round the height `mid`, clockwise from the top left.
func _shape(r: Rect2, corner: float, mid: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	corner = clampf(corner, 0.0, minf(r.size.x, r.size.y) / 2.0)
	var steps := 1 if corner < 1.0 else (4 if corner < 12.0 else 12)
	for k in 4:
		var at: Vector2 = [r.position + Vector2(corner, corner), Vector2(r.end.x - corner, r.position.y + corner),
			r.end - Vector2(corner, corner), Vector2(r.position.x + corner, r.end.y - corner)][k]
		for s in steps + 1:
			var ang := PI + PI / 2.0 * (k + s / float(steps))
			var p := at + Vector2(cos(ang), sin(ang)) * corner
			out.append(Vector2(p.x - skew.x * (p.y - mid), p.y))
			if corner < 1.0:
				break
	return out

func _fill(ci: RID, pts: PackedVector2Array, top: Color, low: Color, tex: Texture2D, r: Rect2) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var shades := PackedColorArray()
	var uv := PackedVector2Array()
	# Every board is cut from another part of the plank.
	var from := Vector2(fposmod(r.size.x * 1.37 + r.size.y * 3.1, TILE), fposmod(r.size.y * 2.3 + r.size.x * 0.71, TILE))
	for p in pts:
		shades.append(top.lerp(low, clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
		uv.append((p - r.position + from) / TILE)
	RenderingServer.canvas_item_add_polygon(ci, pts, shades, uv, tex.get_rid() if tex != null else RID())
