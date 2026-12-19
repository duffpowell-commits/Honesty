extends SceneTree
## The title screen at the real window size (Duff, Dec 19: wide everywhere). Sideways, the key art
## (title/key_art.png) shows whole: inside the window, at its own shape (never cropped or stretched),
## with every title button beside it, not over it, and at least 48 px both ways. Upright, the title is
## the card it was (the portrait key-art treatment waits for its own approval). Saves a screenshot.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 844x390 \
##       --script res://tests/title_layout.gd -- [screenshot.png]
## Last line: TITLE LAYOUT PASS (<size>) or TITLE LAYOUT FAIL.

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
	if t < 6.0:          # past the 2.5 s studio splash, the card settled
		return false
	var win := Vector2(root.get_window().size)
	var wide: bool = win.x > win.y * 1.15
	var scale: Vector2 = root.get_final_transform().get_scale()
	var art: TextureRect = null
	var buttons := []
	for n in _all(root):
		if n is TextureRect and n.has_meta("key_art") and n.is_visible_in_tree():
			art = n
		elif n is Button and n.is_visible_in_tree() and str(n.get_meta("key", "")).begins_with("card:"):
			buttons.append(n)
	if buttons.is_empty():
		_fail("no title buttons on screen")
	var art_px := Rect2()
	if wide:
		if art == null:
			_fail("sideways title has no key art")
		else:
			var r := art.get_global_rect()
			art_px = Rect2(r.position * scale, r.size * scale)
			var ts := art.texture.get_size()
			if art_px.position.x < -1 or art_px.position.y < -1 or art_px.end.x > win.x + 1 or art_px.end.y > win.y + 1:
				_fail("key art runs off the screen: %s in %s" % [art_px, win])
			if absf(art_px.size.x / art_px.size.y - ts.x / ts.y) > 0.01:
				_fail("key art is stretched: shown %.3f, art is %.3f" % [art_px.size.x / art_px.size.y, ts.x / ts.y])
			if art_px.size.y < win.y * 0.9:
				_fail("key art is small: %d of %d px tall" % [art_px.size.y, win.y])
			print("key art %dx%d px shown at %dx%d px" % [ts.x, ts.y, art_px.size.x, art_px.size.y])
	elif art != null:
		_fail("upright title shows the sideways key-art layout")
	for b in buttons:
		var r: Rect2 = b.get_global_rect()
		var px := Rect2(r.position * scale, r.size * scale)
		var min_px := MIN_PX_WIDE if wide else MIN_PX
		if px.size.x < min_px or px.size.y < min_px:
			_fail("button '%s' is %dx%d px" % [b.get_meta("label", ""), px.size.x, px.size.y])
		if px.end.x > win.x + 1 or px.end.y > win.y + 1 or px.position.x < -1 or px.position.y < -1:
			_fail("button '%s' runs off the screen" % b.get_meta("label", ""))
		if art_px.size.x > 0 and px.intersects(art_px):
			_fail("button '%s' covers the key art" % b.get_meta("label", ""))
	if shot != "":
		root.get_texture().get_image().save_png(shot)
	print("title buttons: %d" % buttons.size())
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
