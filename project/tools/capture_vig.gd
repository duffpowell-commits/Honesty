extends SceneTree
## Records Vig's arrival in the real game (T-057): boots the episode, taps New game on the title card,
## and lets the opening play. With --fixed-fps 30 every frame is one thirtieth of a second of game
## time, so the saved frames play back at game speed at 30 fps:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --fixed-fps 30 \
##     --script res://tools/capture_vig.gd -- game /tmp/vig/game
## `game` keeps the game's own camera; `fixed` holds a still camera low on Vig's path (paw contact,
## posture, tail). Prints "CAPTURE START <frame>" when New game is tapped and quits SECONDS later.

const Episode = preload("res://episode/episode.gd")
const SECONDS := 14.0
## The fixed view: where it stands and what it looks at, beside the walk from the back wall to Vig's desk.
const FIXED := [Vector3(-0.55, 1.0, 4.1), Vector3(-0.4, 0.8, 0.25), 40.0]

var view := "game"
var ep: Node
var frame := 0
var start := -1
var fixed_cam: Camera3D
var out := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		view = args[0]
	if args.size() > 1:
		out = args[1]
		DirAccess.make_dir_recursive_absolute(out)
	Episode.save_path = "user://capture_vig.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Episode.save_path))
	change_scene_to_file.call_deferred("res://episode/episode.tscn")

func _process(_delta: float) -> bool:
	frame += 1
	ep = current_scene
	if ep == null or not "hud" in ep or ep.hud == null:
		return false
	if start < 0:
		if ep.hud.card.get("title", "") == "TOTAL FOXUP" and not ep.hud._held():
			for b in ep.hud.buttons():
				if b.key == "card:new" and not b.disabled:
					_tap(b.rect.get_center())
					start = frame
					print("CAPTURE START ", frame)
					break
		return false
	if view == "fixed":
		if fixed_cam == null:
			fixed_cam = Camera3D.new()
			ep.stage.add_child(fixed_cam)
			fixed_cam.fov = FIXED[2]
		fixed_cam.look_at_from_position(FIXED[0], FIXED[1])
		fixed_cam.current = true
	if frame - start == 1 or (frame - start) % 30 == 0:
		var m: Node3D = ep.stage.mover(0)
		print("frame %d t=%.2f vig %s body %s state %s clip %s at %.2f" % [frame, (frame - start) / 30.0, m.global_position,
			m.body_position(), m.state(), m.player.current_animation, m.player.current_animation_position])
	if out != "":
		root.get_texture().get_image().save_png("%s/%05d.png" % [out, frame - start])
	if frame - start >= int(SECONDS * 30.0):
		print("CAPTURE END ", frame)
		quit()
	return false

func _tap(at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
