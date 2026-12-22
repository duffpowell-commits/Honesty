extends CanvasLayer
## Settings > Licenses: the fonts' and the engine's licenses, in full. The fonts' come from licenses.txt (built from
## the repository's notices/ folder), the engine's from Godot itself, so they always match the engine in the build.
## One part at a time: buttons along the top (or down the side when sideways), the text scrolls by finger.

const Kit = preload("res://episode/kit.gd")
const FILE := "res://licenses.txt"
const INK := Color("#0f0e13")
const CHAR := Color("#211f2a")
const GOLD := Color("#d1a261")
const CREAM := Color("#f5ead6")
const CHUNK := 3000             # characters to a label: one huge label is slow to lay out on a phone

var parts: Array = []           # [title, text]
var at := 0
var root: Control
var k := 1.0

func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	parts = read_parts()
	get_viewport().size_changed.connect(_draw)
	_draw()

static func read_parts() -> Array:
	var out := []
	for part in FileAccess.get_file_as_string(FILE).split("=== ", false):
		var cut: int = part.find("\n")
		out.append([part.substr(0, cut).strip_edges(), part.substr(cut).strip_edges()])
	out.append(["Godot Engine", Engine.get_license_text().strip_edges()])
	var inside := PackedStringArray()
	for c in Engine.get_copyright_info():
		inside.append(c.name)
		for p in c.parts:
			inside.append("\n".join(PackedStringArray(p.copyright)) + "\nLicense: " + p.license)
		inside.append("")
	out.append(["Parts inside Godot", "\n".join(inside)])
	var texts := PackedStringArray()
	var infos := Engine.get_license_info()
	for id in infos:
		texts.append("%s\n\n%s\n" % [id, infos[id]])
	out.append(["Their licenses", "\n".join(texts)])
	return out

func _draw() -> void:
	if root != null:
		root.queue_free()
	var size := get_viewport().get_visible_rect().size
	var wide := size.x > size.y * 1.15
	k = size.y / 390.0 if wide else size.x / 390.0
	root = ColorRect.new()
	root.color = INK
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var pad := 14 * k
	var side := 36 * k if wide else pad          # sideways, clear of the camera hole
	var close := _button("X", Rect2(size.x - side - 48 * k, pad, 48 * k, 44 * k), false, queue_free)
	close.set_meta("key", "licenses_close")
	var n := parts.size()
	var body: Rect2
	if wide:
		var bh := minf(44 * k, (size.y - 2 * pad) / n - 4 * k)
		for i in n:
			_button(parts[i][0], Rect2(side, pad + i * (bh + 4 * k), 190 * k, bh), i == at, _go.bind(i))
		body = Rect2(side + 204 * k, pad, size.x - 2 * side - 264 * k, size.y - 2 * pad)
	else:
		var bw := (size.x - 2 * pad - 5 * k) / 2.0
		for i in n:
			_button(parts[i][0], Rect2(pad + (i % 2) * (bw + 5 * k), 66 * k + (i / 2) * 49 * k, bw, 44 * k), i == at, _go.bind(i))
		var top := 66 * k + ceilf(n / 2.0) * 49 * k + 6 * k
		body = Rect2(pad, top, size.x - 2 * pad, size.y - top - pad)
	var scroll := ScrollContainer.new()
	scroll.position = body.position
	scroll.size = body.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	for piece in pieces(parts[at][1]):
		var l := Label.new()
		l.text = piece
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.add_theme_font_override("font", Kit.UI_FONT)
		l.add_theme_font_size_override("font_size", int(13 * k))
		l.add_theme_color_override("font_color", CREAM)
		box.add_child(l)

## The text in label-sized pieces, cut only at line ends, nothing lost.
static func pieces(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var now := PackedStringArray()
	var n := 0
	for line in text.split("\n"):
		if n + line.length() > CHUNK and not now.is_empty():
			out.append("\n".join(now))
			now = PackedStringArray()
			n = 0
		now.append(line)
		n += line.length()
	out.append("\n".join(now))
	return out

func _go(i: int) -> void:
	at = i
	_draw()

func _button(text: String, r: Rect2, lit: bool, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Kit.UI_FONT)
	b.add_theme_font_size_override("font_size", int(13 * k))
	b.add_theme_color_override("font_color", CREAM)
	for s in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#392e21") if lit or s == "pressed" else CHAR
		sb.border_color = Color(GOLD, 1.0 if lit else 0.5)
		sb.set_border_width_all(maxi(1, int(1.5 * k)))
		sb.set_corner_radius_all(int(8 * k))
		b.add_theme_stylebox_override(s, sb)
	b.pressed.connect(action)
	root.add_child(b)
	return b
