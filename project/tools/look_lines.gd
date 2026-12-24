extends SceneTree
## Dev tool (not shipped): plays New game from the title through every spoken line up to the first
## move of Incident 1, and saves a screenshot of each line once the camera has settled, with the
## speaker and the fox the camera is closest to framing. Used to check that close-ups match the
## speaker, that no line shows twice, and that Skip clears the patty labels in portrait.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 390x844 \
##       --script res://tools/look_lines.gd -- /tmp/lines
## Prints one "LINE n | speaker | words | framed: fox" row per line, then LOOK LINES DONE.

const Episode = preload("res://episode/episode.gd")
const SETTLE := 1.6        # simulated seconds a line is held before its picture is taken

var out := "/tmp/lines"
var ep: Node
var sim := 0.0
var held := 0.0
var n := 0
var last := ""
var shown: Array[String] = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Episode.save_path = "user://look_lines.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Episode.save_path))
	Engine.time_scale = 3.0
	change_scene_to_file.call_deferred("res://episode/episode.tscn")

func _tap(b: Dictionary) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = b.rect.get_center()
		ev.global_position = b.rect.get_center()
		root.push_input(ev, true)

func _find(key: String) -> Dictionary:
	for b in ep.hud.buttons():
		if b.key == key and not b.disabled:
			return b
	return {}

## Which fox's head sits nearest the middle of the picture, in screen terms.
func _framed() -> String:
	var cam: Camera3D = ep.stage.cam
	var mid: Vector2 = ep.hud.stage_rect.get_center()
	var best := ""
	var best_d := INF
	for i in 4:
		var p: Vector3 = ep.stage.head_point(i)
		if cam.is_position_behind(p):
			continue
		var s: Vector2 = cam.unproject_position(p)
		var d := s.distance_to(mid)
		if d < best_d:
			best_d = d
			best = ["Vig", "Blitzo", "Torque", "Claude"][i]
	return best

func _process(delta: float) -> bool:
	sim += delta
	ep = current_scene
	if sim > 600.0:
		print("LOOK LINES TIMEOUT")
		quit(1)
		return false
	if ep == null or not is_instance_valid(ep) or not ep.has_method("coach") or ep.hud == null:
		return false
	var hud: Control = ep.hud
	if not hud.card.is_empty():
		var key := "card:new" if hud.card.title == "TOTAL FOXUP" else "card:go"
		var b := _find(key)
		if b.is_empty():
			for x in hud.buttons():
				if str(x.key).begins_with("card:"):
					b = x
					break
		if hud.card.title.begins_with("INCIDENT"):
			root.get_texture().get_image().save_png("%s/%02d_card_%dx%d.png" % [out, n, root.size.x, root.size.y])
			print("LOOK LINES DONE")
			quit(0)
			return false
		if not b.is_empty() and held > 0.5:
			held = 0.0
			_tap(b)
		held += delta
		return false
	var line: String = hud.speaker + ": " + hud.words
	if hud.words != "" and line != last:
		last = line
		held = 0.0
		n += 1
		shown.append(line)
	if hud.waiting:
		held += delta
		if held >= SETTLE:
			var file := "%s/%02d_%dx%d.png" % [out, n, root.size.x, root.size.y]
			root.get_texture().get_image().save_png(file)
			print("LINE %02d | %s | %s | framed: %s" % [n, hud.speaker, hud.words.left(60), _framed()])
			held = -999.0
			for x in hud.buttons():
				if x.label == "continue":
					_tap(x)
					break
	return false
