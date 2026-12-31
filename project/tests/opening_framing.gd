extends SceneTree
## Round-1 Gate 2 checks on the opening, Duff's burger and the scene after it, played from New game to the green board:
##   1. Speaker-matched shots: when a fox's line is up and the camera has settled, the fox the shot
##      is on is the one speaking. A wide shot (three or more heads in the picture) is not a
##      close-up and is let through; the speaker must still be in it.
##   2. No line shown twice: once a line has been tapped past, it may not stay up across a cut to
##      another shot (it read as the line being said again).
##   3. Portrait Skip: while Skip is up it may not cover the patty name cards (RAW / COOKED), and both stay
##      fully inside the screen.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 390x844 \
##       --script res://tests/opening_framing.gd
## Last line: OPENING FRAMING PASS, or OPENING FRAMING FAIL with the failures above it.

const Episode = preload("res://episode/episode.gd")
const NAMES := ["Vig", "Blitzo", "Torque", "Claude"]
const WIDE := 4.5             # metres: a camera further than this from the speaker is a room shot
const SETTLE := 0.25          # simulated seconds after the camera stops before a line is judged
const FRAMES := 4             # and at least this many frames of it: on a slow machine one frame is longer than SETTLE,
                              # and the line comes up a frame before its shot starts to move
const PATIENCE := 8.0         # simulated seconds a line may wait for its camera to stop

var ep: Node
var sim := 0.0
var held := 0.0
var still := 0.0
var still_frames := 0         # frames the line up now has been waiting with the camera still
var waited := 0.0
var last_line := ""
var tapped_line := ""         # the line most recently tapped past
var last_cam := Vector3.INF
var was_moving := false       # the camera was tweening last frame
var judged := {}
var fails: Array[String] = []
var lines_seen := 0
var skip_frames := 0
var cards_seen := 0

func _initialize() -> void:
	Episode.save_path = "user://opening_framing.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Episode.save_path))
	Engine.time_scale = 3.0
	change_scene_to_file.call_deferred("res://episode/episode.tscn")

func fail(what: String) -> void:
	if not what in fails:
		fails.append(what)
		print("FAIL  ", what)

func _tap(b: Dictionary) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = b.rect.get_center()
		ev.global_position = b.rect.get_center()
		root.push_input(ev, true)

func _button(pred: Callable) -> Dictionary:
	for b in ep.hud.buttons():
		if pred.call(b) and not b.disabled:
			return b
	return {}

## A point in the stage, in screen (layout) coordinates, or null when it is behind the camera.
func _screen(p: Vector3):
	var cam: Camera3D = ep.stage.cam
	if cam.is_position_behind(p):
		return null
	var port: Vector2 = Vector2(ep.port.size)
	var r: Rect2 = ep.hud.stage_rect
	return r.position + cam.unproject_position(p) * (r.size / port)

## Foxes in the picture: [fox, screen point, distance from the camera], by head; with `body`, a fox
## counts if its head, chest or belly is in the picture (someone standing in front of the lens).
func _heads(body := false) -> Array:
	var out: Array = []
	var r: Rect2 = ep.hud.stage_rect.grow(-0.04 * ep.hud.stage_rect.size.x)
	var cam: Camera3D = ep.stage.cam
	for i in 4:
		for drop in ([0.0, 0.45, 0.9] if body else [0.0]):
			var p: Vector3 = ep.stage.head_point(i) - Vector3(0, drop, 0)
			var s = _screen(p)
			if s != null and r.has_point(s):
				out.append([i, s, cam.global_position.distance_to(p)])
				break
	return out

func _judge(speaker: String, words: String) -> void:
	var who := NAMES.find(speaker)
	if who < 0:
		return            # the printer, a caption: not a fox
	if ep.chapter == "patty":
		return            # Duff's burger is played on a shot of the plate, which is what every line there is about
	var heads := _heads()
	var in_shot := heads.map(func(h): return h[0])
	if not who in in_shot:
		var where: Array = []
		for i in 4:
			where.append("%s %s" % [NAMES[i], _screen(ep.stage.head_point(i))])
		fail("%s speaks off screen: \"%s\" (in the picture: %s; heads at %s in %s)" % [speaker, words.left(40), ", ".join(in_shot.map(func(i): return NAMES[i])), ", ".join(where), ep.hud.stage_rect])
		return
	if ep.stage.cam.global_position.distance_to(ep.stage.head_point(who)) > WIDE:
		return            # a wide shot of the room, not anyone's close-up
	var bodies := _heads(true)
	bodies.sort_custom(func(a, b): return a[2] < b[2])
	if bodies[0][0] != who:
		fail("%s speaks while the shot is on %s: \"%s\"" % [speaker, NAMES[bodies[0][0]], words.left(40)])

func _skip_check() -> void:
	var hud: Control = ep.hud
	if hud.wide or not ep.stage.table.visible:
		return
	var skip := _button(func(b): return b.key == "skip")
	if skip.is_empty():
		return
	skip_frames += 1
	var screen := Rect2(Vector2.ZERO, hud.size)
	if not screen.encloses(skip.rect):
		fail("Skip is not fully on screen in portrait: %s" % skip.rect)
	for bit in ep.stage.patties:
		var card: MeshInstance3D = bit.tag.get_parent()
		var box: AABB = card.get_aabb()
		var pts: Array = []
		for c in 8:
			var s = _screen(card.global_transform * box.get_endpoint(c))
			if s != null:
				pts.append(s)
		if pts.size() < 8:
			continue
		var rect := Rect2(pts[0], Vector2.ZERO)
		for s in pts:
			rect = rect.expand(s)
		if not hud.stage_rect.intersects(rect):
			continue
		cards_seen += 1
		if rect.intersects(skip.rect):
			fail("portrait Skip %s covers the patty card %s (%s)" % [skip.rect, rect, bit.tag.get_parent().get_child(0).text if bit.tag.get_parent().get_child_count() > 0 else "?"])

func _process(delta: float) -> bool:
	sim += delta
	ep = current_scene
	if sim > 600.0:
		fail("timed out")
		return _end()
	if ep == null or not is_instance_valid(ep) or not ep.has_method("battle") or ep.hud == null:
		return false
	var hud: Control = ep.hud
	var cam: Vector3 = ep.stage.cam.global_position
	# A cut: the camera jumps with no move under way (a move's last frame is not a cut).
	var moving: bool = ep.stage.cam_tween != null and ep.stage.cam_tween.is_running()
	var jumped := last_cam != Vector3.INF and cam.distance_to(last_cam) > 0.3 and not moving and not was_moving
	last_cam = cam
	was_moving = moving
	still = 0.0 if moving else still + delta
	if not hud.card.is_empty():
		if hud.card.title.begins_with("INCIDENT") or hud.card.title == "ALL CHECKS PASSED":
			return _end()
		var b := _button(func(x): return x.key == "card:new")
		if b.is_empty():
			b = _button(func(x): return str(x.key).begins_with("card:"))
		held += delta
		if held > 0.5 and not b.is_empty():
			held = 0.0
			_tap(b)
		return false
	if hud.mode == "choices" and not hud._held():
		_tap(_button(func(x): return str(x.key).begins_with("choice:")))
		return false
	_skip_check()
	var line: String = hud.speaker + ": " + hud.words
	if jumped and hud.words != "" and not hud.waiting and line == tapped_line:
		fail("\"%s\" stays up across a cut to another shot" % line.left(50))
	if hud.words != "" and line != last_line:
		last_line = line
		held = 0.0
		waited = 0.0
		still_frames = 0
		lines_seen += 1
	if hud.waiting:
		held += delta
		waited += delta
		still_frames = 0 if moving else still_frames + 1
		if not judged.has(lines_seen) and waited > PATIENCE:
			judged[lines_seen] = true
			fail("the camera never settles on \"%s\"" % line.left(50))
		if not judged.has(lines_seen) and still >= SETTLE and held >= SETTLE and still_frames >= FRAMES:
			judged[lines_seen] = true
			_judge(hud.speaker, hud.words)
		if judged.has(lines_seen) and held >= 0.6:
			var c := _button(func(x): return x.label == "continue")
			if not c.is_empty():
				tapped_line = line
				held = -999.0
				_tap(c)
	return false

func _end() -> bool:
	if lines_seen < 10:
		fail("only %d lines seen before Incident 1" % lines_seen)
	if not ep.hud.wide and cards_seen == 0:
		fail("portrait: the patty cards were never on screen with Skip up, nothing was checked")
	print("lines judged: %d, portrait frames with Skip and the table: %d" % [judged.size(), skip_frames])
	print("OPENING FRAMING PASS" if fails.is_empty() else "OPENING FRAMING FAIL")
	quit(0 if fails.is_empty() else 1)
	return true
