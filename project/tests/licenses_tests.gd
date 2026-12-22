extends SceneTree
## Settings > Licenses holds every font's and the engine's license, whole, and can be read and closed at this size.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tests/licenses_tests.gd -- [folder]
## Last line: LICENSES PASS or LICENSES FAIL.
const Licenses = preload("res://licenses.gd")
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", what)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var parts := Licenses.read_parts()
	var all := ""
	for p in parts:
		all += p[1]
		check(p[0] != "" and p[1].length() > 100, "nothing under %s" % p[0])
		check("\n".join(Licenses.pieces(p[1])) == p[1], "%s loses text on the way to the screen" % p[0])
	for words in ["Open Font License", "made with Meshy", "creativecommons.org/licenses/by/4.0", "Bitstream", "GNU FreeFont", "GNU GENERAL PUBLIC LICENSE", "Godot Engine contributors", "FreeType", "notices/freefont-source"]:
		check(words.to_lower() in all.to_lower(), "no mention of %s" % words)
	for f in DirAccess.get_files_at("res://fonts"):
		if f.ends_with(".ttf"):
			check(["Lato", "DejaVu", "Free"].any(func(n): return f.begins_with(n)), "%s has no license here" % f)
	var Episode = load("res://episode/episode.gd")
	Episode.splashed = true
	Episode.save_path = "user://licenses_tests.cfg"
	change_scene_to_file("res://episode/episode.tscn")
	while current_scene == null or current_scene.get("hud") == null or current_scene.hud.card.is_empty():
		await process_frame
	var hud = current_scene.hud
	hud.phone = true
	hud.tab = 3
	hud.redraw()
	await process_frame
	await process_frame
	var open: Array = hud.box.get_children().filter(func(c): return c is Button and c.get_meta("key", "") == "licenses" and not c.is_queued_for_deletion())
	check(open.size() == 1, "no Licenses button in Settings")
	if open.size() == 1:
		open[0].pressed.emit()
		await process_frame
		await process_frame
		var sheet = hud.get_children().filter(func(c): return c is CanvasLayer)[0]
		var scale := root.get_final_transform().get_scale().y
		var size := root.get_visible_rect().size
		for i in parts.size():
			sheet._go(i)
			await process_frame
			await process_frame
			for b in sheet.root.find_children("*", "Button", true, false):
				check(Rect2(Vector2.ZERO, size).encloses(b.get_global_rect()), "%s is off the screen" % b.text)
				check(b.size.y * scale >= 38.0, "%s is %.0f px tall" % [b.text, b.size.y * scale])
				var wants: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
				check(wants <= b.size.x, "“%s” is cut off" % b.text)
			var scroll: ScrollContainer = sheet.root.find_children("*", "ScrollContainer", true, false)[0]
			check(scroll.size.y * scale > 150.0, "only %.0f px to read in" % (scroll.size.y * scale))
		var a := OS.get_cmdline_user_args()
		if a.size() > 0:
			sheet._go(1)
			await create_timer(0.5).timeout
			root.get_texture().get_image().save_png("%s/licenses_%dx%d.png" % [a[0], root.size.x, root.size.y])
		sheet.root.find_children("*", "Button", true, false)[0].pressed.emit()
		await process_frame
		await process_frame
		check(hud.get_children().filter(func(c): return c is CanvasLayer).is_empty(), "X didn't close it")
	print("LICENSES PASS" if fails == 0 else "LICENSES FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
