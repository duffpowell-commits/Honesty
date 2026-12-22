extends SceneTree
## The campaign's title, with a run to continue and without one, at every screen shape: each button's words fit
## inside it and it is on the screen. (Codex, Dec 22: with CONTINUE showing at 16:9 the third button was cut off.)
##   xvfb-run -a -s "-screen 0 2400x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/campaign_title_fit.gd
## Last line: CAMPAIGN TITLE FIT PASS or FAIL.
const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
const SIZES := [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1560, 720), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1024, 768), Vector2i(2340, 1000)]
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", what)
func _initialize() -> void:
	State.save_path = "user://campaign_title_fit.cfg"
	_run.call_deferred()
func _run() -> void:
	for saved in [false, true]:
		State.erase()
		if saved:
			State.new(State.fresh("vig")).save()
		for size in SIZES:
			root.size = size
			await process_frame
			change_scene_to_file("res://campaign/campaign.tscn")
			await create_timer(1.0).timeout
			var at := "%dx%d%s" % [root.size.x, root.size.y, ", with a run saved" if saved else ""]
			check(root.size == size, "the window is %s, not %s" % [at, size])
			var words := []
			for b in current_scene.find_children("*", "Button", true, false):
				if b.text == "" or not b.is_visible_in_tree() or b.is_queued_for_deletion():
					continue
				words.append(b.text)
				var w: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
				var room: float = b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x
				check(w <= room, "%s: “%s” needs %.0f and has %.0f" % [at, b.text, w, room])
				check(root.get_visible_rect().encloses(b.get_global_rect()), "%s: “%s” is off the screen" % [at, b.text])
			check(("CONTINUE" in words) == saved and "PROLOGUE: THE MORNING" in words, "%s: the buttons are %s" % [at, str(words)])
	print("CAMPAIGN TITLE FIT PASS" if fails == 0 else "CAMPAIGN TITLE FIT FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
