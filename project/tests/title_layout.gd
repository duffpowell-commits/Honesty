extends SceneTree
## The title screen at the real window size. Sideways (Duff approved GPT's widescreen title art, Dec 19):
## the painting is the whole backdrop at its own shape (never stretched), it covers the screen on usual
## phone and 16:9 shapes, the lettering and the five foxes (its keep box) are whole on screen, and every
## title button sits over the table below them, on screen and at least 48 px both ways. Upright, the
## title is the card it was, with no painting. Saves a screenshot. Last, Settings on the painted title opens the
## phone on Settings (Vig, Dec 30: the first time, it opened Messages).
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 844x390 \
##       --script res://tests/title_layout.gd -- [screenshot.png]
## Last line: TITLE LAYOUT PASS (<size>) or TITLE LAYOUT FAIL.

const Hud = preload("res://episode/hud.gd")
const MIN_PX_WIDE := 48.0
const MIN_PX := 44.0
var shot := ""
var t := 0.0
var fails := 0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	shot = a[0] if a.size() > 0 else ""
	change_scene_to_file("res://episode/episode.tscn")

func _process(delta: float) -> bool:
	t += delta
	if t < 6.5:          # past the 2.5 s studio splash and the title's entrance fade
		return false
	var win := Vector2(root.get_window().size)
	var wide: bool = win.x > win.y * 1.15
	var scale: Vector2 = root.get_final_transform().get_scale()
	var art: TextureRect = null
	var buttons := []
	for n in _all(root):
		if n is TextureRect and n.has_meta("title_backdrop") and n.is_visible_in_tree():
			art = n
		elif n is Button and n.is_visible_in_tree():
			var key := str(n.get_meta("key", ""))
			if key.begins_with("card:") or (wide and key == "menu"):
				buttons.append(n)
	if buttons.is_empty():
		_fail("no title buttons on screen")
	var keep_px := Rect2()
	if wide:
		if art == null:
			_fail("sideways title has no painting")
		else:
			var r := art.get_global_rect()
			var art_px := Rect2(r.position * scale, r.size * scale)
			var ts := art.texture.get_size()
			# The protected box comes from where the picture actually is on screen and the painting's
			# keep fractions, never from the layout's own claim (which a moved picture wouldn't update).
			var kf: Rect2 = art.get_meta("keep_frac")
			keep_px = Rect2(art_px.position + kf.position * art_px.size, kf.size * art_px.size)
			if absf(art_px.size.x / art_px.size.y - ts.x / ts.y) > 0.01:
				_fail("painting is stretched: shown %.3f, painted %.3f" % [art_px.size.x / art_px.size.y, ts.x / ts.y])
			if keep_px.position.x < -1 or keep_px.position.y < -1 or keep_px.end.x > win.x + 1 or keep_px.end.y > win.y + 1:
				_fail("the lettering or a fox is cut: keep box %s, screen %s" % [keep_px, win])
			var aspect := win.x / win.y
			if aspect >= 1.7 and aspect <= 2.25 and not art_px.grow(1.0).encloses(Rect2(Vector2.ZERO, win)):
				_fail("painting doesn't fill the screen: %s on %s" % [art_px, win])
			print("painting %dx%d shown at %dx%d px, keep box %s" % [ts.x, ts.y, art_px.size.x, art_px.size.y, keep_px])
	elif art != null:
		_fail("upright title shows the sideways painting")
	for b in buttons:
		var r: Rect2 = b.get_global_rect()
		var px := Rect2(r.position * scale, r.size * scale)
		var min_px := MIN_PX_WIDE if wide else MIN_PX
		var name := str(b.get_meta("label", ""))
		if px.size.x < min_px or px.size.y < min_px:
			_fail("button '%s' is %dx%d px" % [name, px.size.x, px.size.y])
		if px.end.x > win.x + 1 or px.end.y > win.y + 1 or px.position.x < -1 or px.position.y < -1:
			_fail("button '%s' runs off the screen" % name)
		if keep_px.size.x > 0 and px.position.y < keep_px.end.y - 1:
			_fail("button '%s' covers the lettering or the foxes (top %d, foxes end %d)" % [name, px.position.y, keep_px.end.y])
	if shot != "":
		root.get_texture().get_image().save_png(shot)
	print("title buttons: %d" % buttons.size())
	if wide:
		var settings := buttons.filter(func(b): return b.get_meta("key", "") == "menu")
		var huds := _all(root).filter(func(n): return n is Hud)
		if settings.size() != 1 or huds.size() != 1:
			_fail("%d Settings buttons and %d huds" % [settings.size(), huds.size()])
		else:
			settings[0].pressed.emit()
			if not huds[0].phone or huds[0].tab != 3:
				_fail("Settings on the title opens tab %d" % huds[0].tab)
			huds[0].phone = false
	print("TITLE LAYOUT PASS (%dx%d)" % [win.x, win.y] if fails == 0 else "TITLE LAYOUT FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
	return true

func _all(n: Node) -> Array:
	var out := [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out

func _fail(why: String) -> void:
	fails += 1
	print("FAIL  " + why)
