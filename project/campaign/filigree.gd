extends Control
## Thin antique-gold scrollwork in the corners of the battle screen (Duff, Dec 21). It lives in the gaps the
## bars, cards and commands leave: every piece is told how much room it has, never sits on words or a button,
## and never takes a tap.

const GOLD := Color("#c8a052")
const LIGHT := Color("#f0d998")
const SHADE := Color(0.10, 0.07, 0.04, 0.55)
var pieces: Array = []         # [start, direction along the edge, direction into the screen, length, room]

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## The screen's gaps. Upright: a scroll on top of the crew's cards at both ends, and a fine vine round the top
## corners. Sideways: scrolls down the inner side of the crew's cards and under the right end of the enemies'
## bars, and the same fine vine.
func fit(s: Vector2, wide: bool, cards: Rect2) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pieces.clear()
	for right in [false, true]:
		var x: float = s.x - 3.0 if right else 3.0
		var inward := Vector2.LEFT if right else Vector2.RIGHT
		pieces.append([Vector2(x, 2.0), inward, Vector2.DOWN, 150.0, 7.0])
		if not wide:
			pieces.append([Vector2(x, cards.position.y - 1.0), inward, Vector2.UP, 200.0, 21.0])
			pieces.append([Vector2(x, 4.0), Vector2.DOWN, inward, 170.0, 7.0])
	if wide:
		pieces.append([cards.position + Vector2(cards.size.x + 1.0, 2.0), Vector2.DOWN, Vector2.RIGHT, 170.0, 13.0])
		pieces.append([cards.end + Vector2(1.0, -2.0), Vector2.UP, Vector2.RIGHT, 170.0, 13.0])
		pieces.append([Vector2(s.x - 3.0, 102.0), Vector2.LEFT, Vector2.DOWN, 170.0, 10.0])
	queue_redraw()

func rects() -> Array:
	return pieces.map(func(p): return Rect2(p[0], Vector2.ZERO).expand(p[0] + p[1] * p[3]).expand(p[0] + p[2] * p[4]).expand(p[0] + p[1] * p[3] + p[2] * p[4]))

func _draw() -> void:
	for p in pieces:
		_scroll(p[0], p[1], p[2], p[3], p[4])

## A running scroll: a hairline on the edge, and volutes that get smaller as they leave the corner.
func _scroll(at: Vector2, along: Vector2, into: Vector2, length: float, room: float) -> void:
	var lines: Array = []
	lines.append(PackedVector2Array([Vector2(0, 0.0), Vector2(length, 0.0)]))
	var dots := PackedVector2Array()
	var x := room * 0.2
	var r := room * 0.46
	while x + r * 2.2 < length and r > room * 0.12:
		# A stem that rises off the edge into a curl, and a small leaf in the fork behind it.
		var c := Vector2(x + r * 1.5, room * 0.5 if r > room * 0.3 else room * 0.36)
		var curl := PackedVector2Array([Vector2(x, 0.0)])
		for k in 25:
			var t := k / 24.0
			var ang := -PI * 0.75 + t * TAU * 1.35
			curl.append(c + Vector2(cos(ang), -sin(ang) * -1.0) * r * lerpf(1.0, 0.16, t))
		lines.append(curl)
		var leaf := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			leaf.append(Vector2(x + r * 2.55 + t * r * 0.9, sin(t * PI) * r * 0.75))
		lines.append(leaf)
		dots.append(c)
		x += r * 3.6
		r *= 0.82
	for pass_no in 3:
		for l in lines:
			var pts := PackedVector2Array()
			for q in l:
				pts.append(at + along * q.x + into * q.y)
			draw_polyline(pts, [SHADE, GOLD, LIGHT][pass_no], [3.2, 1.7, 0.6][pass_no], true)
	for c in dots:
		draw_circle(at + along * c.x + into * c.y, room * 0.075, LIGHT, true, -1.0, true)
	var d := at + along * (room * 0.12) + into * (room * 0.12)
	draw_colored_polygon(PackedVector2Array([d + along * 3.0, d + into * 3.0, d - along * 3.0, d - into * 3.0]), LIGHT)
