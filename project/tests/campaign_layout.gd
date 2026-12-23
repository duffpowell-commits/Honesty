extends SceneTree
## The campaign's screens fit the screen they are drawn on, held upright or sideways (Duff, Dec 19:
## "Slop Wars needs to be able to be played wide screen"; wide everywhere, the APK turns too).
## Plays the campaign on autoplay through its real screens and, each time a screen has settled,
## checks every button and every label on it:
##   - it is inside the window (nothing runs off an edge),
##   - a button is at least MIN_PX real pixels both ways (a thumb, at the real screen size),
##   - no two buttons overlap.
## With "turn" it then turns the phone (swaps the window's width and height), waits, and checks the
## same screen again, rebuilt for the new shape, then turns it back and checks once more.
## Run under a real window so the sizes are real (headless windows are 64x64):
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 844x390 \
##       --script res://tests/campaign_layout.gd -- <seconds> [title|field|days] [turn]
## Last line: CAMPAIGN LAYOUT PASS (<size>, <screens> screens) or CAMPAIGN LAYOUT FAIL (...).

const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
const MIN_PX := 44.0          # upright phones: the existing 64-unit buttons are 46 px on a 390 px phone
const MIN_PX_WIDE := 48.0     # sideways: Duff's floor for a thumb at 844x390
const SLACK := 2.0            # px a rect may poke past an edge (rounding, outlines)

var length := 240.0
var turn := false
var fails := 0
var screens := 0
var seen := {}
var started := 0
var done := false
var turns := 0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	length = float(a[0]) if a.size() > 0 else 240.0
	var start := a[1] if a.size() > 1 else "title"
	turn = a.size() > 2 and a[2] == "turn"
	Campaign.autoplay = true
	Campaign.auto_lead = "vig"
	Campaign.auto_speed = 3.0
	Campaign.demo_menus = true
	Campaign.linger = 0.5
	Campaign.title_first = start == "title"
	Campaign.start_at = start if start in ["field", "days"] else ""
	Campaign.check_screen = _check_screen
	State.save_path = "user://campaign_layout.cfg"
	started = Time.get_ticks_msec()
	change_scene_to_file("res://campaign/campaign.tscn")

func _process(_delta: float) -> bool:
	if not done and (Time.get_ticks_msec() - started) / 1000.0 > length:
		_finish()
	return false

func _finish() -> void:
	done = true
	var s := root.get_window().size
	print("checked %d screens (%d kinds), turned the phone %d times" % [screens, seen.size(), turns])
	if turn and turns < 5:
		_fail("turn", "only turned %d times" % turns)
	if fails == 0 and screens >= 5:
		print("CAMPAIGN LAYOUT PASS (%dx%d, %d screens)" % [s.x, s.y, screens])
	else:
		print("CAMPAIGN LAYOUT FAIL (%dx%d, %d problems, %d screens)" % [s.x, s.y, fails, screens])
	Engine.time_scale = 1.0
	quit(0 if fails == 0 and screens >= 5 else 1)

func _check_screen(game: Node, what: String) -> void:
	if done:
		return
	_check(game, what)
	if turn:
		var w := root.get_window()
		var was := w.size
		w.size = Vector2i(was.y, was.x)
		for k in 12:
			await process_frame
		turns += 1
		# The turn has to be real: the window swapped, and the campaign moved to the other canvas.
		var want: Vector2i = Campaign.WIDE_BASE if was.y > was.x * 1.15 else Campaign.TALL_BASE
		if w.size != Vector2i(was.y, was.x):
			_fail(what, "the window did not turn (%s)" % w.size)
		elif w.content_scale_size != want:
			_fail(what, "turned to %s but the canvas is %s, not %s" % [w.size, w.content_scale_size, want])
		_check(game, what + " (turned)")
		w.size = was
		for k in 12:
			await process_frame
		_check(game, what + " (turned back)")

func _check(game: Node, what: String) -> void:
	screens += 1
	var kind := what.get_slice(":", 0) + ":" + what.get_slice(":", 1).get_slice(",", 0)
	seen[kind] = true
	var vp := root.get_visible_rect().size
	var scale: Vector2 = root.get_final_transform().get_scale()
	var win := Vector2(root.get_window().size)
	var wide: bool = win.x > win.y * 1.15
	var min_px := MIN_PX_WIDE if wide else MIN_PX
	var buttons := []
	for n in _all(game):
		if not (n is Control) or not n.is_visible_in_tree():
			continue
		var c: Control = n
		var r := c.get_global_rect()
		if r.size.x < 1 or r.size.y < 1:
			continue
		var px := Rect2(r.position * scale, r.size * scale)
		var inside := px.position.x >= -SLACK and px.position.y >= -SLACK and px.end.x <= win.x + SLACK and px.end.y <= win.y + SLACK
		if c is Button and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			var name: String = c.text if c.text != "" else c.get_meta("label", "(button)")
			if not inside:
				_fail(what, "button '%s' runs off the screen: %s in %s" % [name, _r(px), _r(Rect2(Vector2.ZERO, win))])
			if (px.size.x < min_px or px.size.y < min_px) and not c.disabled:
				_fail(what, "button '%s' is %dx%d px, under %d" % [name, px.size.x, px.size.y, min_px])
			if c.z_index >= 0:
				buttons.append([name, px])
		elif c is Label and c.text.strip_edges() != "":
			if not inside:
				_fail(what, "label '%s' runs off the screen: %s" % [c.text.left(40).replace("\n", " "), _r(px)])
	for i in buttons.size():
		for j in range(i + 1, buttons.size()):
			var o: Rect2 = buttons[i][1].intersection(buttons[j][1])
			if o.size.x > 4 and o.size.y > 4:
				_fail(what, "buttons '%s' and '%s' overlap" % [buttons[i][0], buttons[j][0]])
	var _unused := vp

func _all(n: Node) -> Array:
	var out := [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out

func _r(r: Rect2) -> String:
	return "(%d,%d %dx%d)" % [r.position.x, r.position.y, r.size.x, r.size.y]

func _fail(what: String, why: String) -> void:
	fails += 1
	if fails <= 60:
		print("FAIL  %s: %s" % [what, why])
