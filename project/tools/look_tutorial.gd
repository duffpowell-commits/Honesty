extends SceneTree
## Pictures of the tutorial as a player meets it: every line of the opening, Duff's burger (with one wrong pick),
## and every reason and guide box in the first incident until the player is on their own. Real buttons.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 390x844 --script res://tools/look_tutorial.gd -- <folder>
const Episode = preload("res://episode/episode.gd")
var out := ""
var n := 0
var ep: Node
func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	Episode.save_path = "user://look_tutorial_%d.cfg" % root.size.x
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Episode.save_path))
	Episode.splashed = true
	Engine.time_scale = 3.0
	change_scene_to_file.call_deferred("res://episode/episode.tscn")
	_run.call_deferred()
func press(key: String) -> bool:
	for c in ep.hud.box.get_children():
		if c is Button and c.get_meta("key", "") == key and not c.disabled and not c.is_queued_for_deletion():
			c.pressed.emit()
			return true
	return false
func snap(what: String) -> void:
	await create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, what])
func _run() -> void:
	while current_scene == null or current_scene.get("hud") == null:
		await process_frame
	ep = current_scene
	ep.prefs.sound = false
	var tried := false
	while true:
		await process_frame
		var h: Control = ep.hud
		if ep.chapter == "green" and ep.rules.enc == "green" and ep.rules.checks_in("proven") > 0 and h.mode == "foxes":
			await snap("on_your_own")
			break
		if not h.card.is_empty():
			await snap("card")
			for k in ["card:new", "card:go", "card:look"]:
				if press(k):
					break
			await create_timer(0.3).timeout
		elif h.waiting:
			await snap("line")
			h._advance()
		elif h.mode == "choices" and not h._held():
			await snap("burger")
			var keys: Array = h.buttons().map(func(b): return b.key).filter(func(k): return k.begins_with("choice:"))
			press("choice:plain" if "choice:plain" in keys and not tried else keys[0])
			tried = tried or "choice:plain" in keys
			await create_timer(0.3).timeout
		elif h.mode in ["foxes", "actions"] and not h._held() and not h.guide.is_empty():
			await snap("guide")
			press(h.guide.key)
	print("LOOK DONE ", n)
	quit()
