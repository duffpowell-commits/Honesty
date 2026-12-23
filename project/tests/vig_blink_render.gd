extends SceneTree
## Vig's third-eye blink, seen (T-057). Renders the real Stage and looks at the third eye from close up:
## open, then closed at the blink's peak, then open again, after he settles in his arrival and once more
## in play idle. Counts the eye's white pixels in each picture, so a blink that fires but doesn't cover
## the eye fails. Needs a real renderer; from project/:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 640x640 \
##     --script res://tests/vig_blink_render.gd -- [folder for the pictures]
## Last line: VIG BLINK PASS, or VIG BLINK FAIL.

const Stage = preload("res://episode/stage.gd")
const DT := 1.0 / 30.0
const EYE := Vector3(0.012, 0.71, 0.25)    # the third eye's middle in the rig's model space
const BOX := Vector2i(110, 55)           # half-size in pixels of the patch that is counted (the whole third eye, not the other two)

var stage: Node3D
var m: Node3D
var cam := Camera3D.new()
var out := ""
var failed := 0
var t := 0.0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
		DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()

func _run() -> void:
	stage = Stage.new()
	root.add_child(stage)
	stage.set_process(false)
	await process_frame
	m = stage.mover(0)
	stage.add_child(cam)
	cam.fov = 20.0
	cam.current = true
	stage.vig_settle_in("arrive_vig")
	# step_turn_settle: he is settled from frame 112 (3.73 s); the first blink peaks at frame 145.
	var open1 := await _white_at(4.5, "settle_open")
	var shut := await _white_at(145.0 / 30.0 + 0.001, "settle_closed")
	var open2 := await _white_at(5.3, "settle_open_again")
	check(open1 > 400, "third eye open after he settles: %d white px" % open1)
	check(shut < open1 * 0.25, "at the clip's blink the lid covers it: %d white px (open %d)" % [shut, open1])
	check(open2 > open1 * 0.7, "and it opens again: %d white px" % open2)
	# Play: past the hand-over, the rig's own ThirdEyeBlink every few seconds.
	while m.cine:
		_step()
	var guard := 0
	while m.blink_t < 0.0 and guard < 400:
		_step()
		guard += 1
	while m.blink_t < 0.25:
		_step()
	var p_open := await _shot("idle_open")
	while m.blink_t < 0.5:
		_step()
	var p_shut := await _shot("idle_closed")
	while m.blink_t >= 0.0:
		_step()
	var p_after := await _shot("idle_open_again")
	check(p_open > 400 and p_shut < p_open * 0.25 and p_after > p_open * 0.7,
		"in play idle his own blink shows: open %d, closed %d, open %d white px" % [p_open, p_shut, p_after])
	print("VIG BLINK PASS" if failed == 0 else "VIG BLINK FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)

func _step() -> void:
	stage.step(DT)
	t += DT

func _white_at(time: float, name: String) -> int:
	while m.cine and m.player.current_animation_position < time:
		_step()
	return await _shot(name)

## Frames the third eye from 0.6 m in front of his face and counts near-white pixels around it.
func _shot(name: String) -> int:
	var skel: Skeleton3D = m.skel
	var head := skel.find_bone("Head")
	var at_rest := skel.get_bone_global_rest(head).affine_inverse() * EYE
	var eye: Vector3 = skel.global_transform * (skel.get_bone_global_pose(head) * at_rest)
	var front: Vector3 = (skel.global_transform.basis * skel.get_bone_global_pose(head).basis * skel.get_bone_global_rest(head).basis.inverse() * Vector3.BACK).normalized()
	cam.look_at_from_position(eye + front * 0.6, eye)
	for k in 3:
		await process_frame
	var img := root.get_texture().get_image()
	if out != "":
		img.save_png("%s/%s.png" % [out, name])
	var c := Vector2(img.get_width(), img.get_height()) / 2.0   # the camera looks straight at the eye
	var white := 0
	for y in range(int(c.y) - BOX.y, int(c.y) + BOX.y):
		for x in range(int(c.x) - BOX.x, int(c.x) + BOX.x):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var p := img.get_pixel(x, y)
			if p.r > 0.8 and p.g > 0.8 and p.b > 0.8:
				white += 1
	print("  %s: %d white px" % [name, white])
	return white
