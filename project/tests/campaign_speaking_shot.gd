extends SceneTree
## A line said with the paws shows the paws (Codex on PR 33: sideways, the dialogue box hid them). Each fox says a
## line of every kind that brings a gesture, from where they stand in a scene, through the game's own _say().
## At the height of the gesture every paw in use is over the box and on the screen, so is the whole head, and
## nobody stands in front of the fox who is talking.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 844x390 --fixed-fps 30 \
##       --script res://tests/campaign_speaking_shot.gd -- [folder for pictures]
## Last line: CAMPAIGN SPEAKING SHOT PASS (<size>, <n> lines) or CAMPAIGN SPEAKING SHOT FAIL.

const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
## Who is on stage: the whole crew, a short crew facing two villains, and two foxes alone (a bond scene).
const STAGES := [[["vig", "blitzo", "torque", "claude", "draper"], []], [["vig", "torque", "draper"], ["greenlight", "rubberstamp"]],
	[["claude", "blitzo"], []]]
## One line for each way of talking with the paws, the last one three rows long.
const LINES := ["Where did they all go?", "Where did everyone go?", "Hands off our kitchen!", "Hands off our kitchens!", "\"Dear crew,\" it says, and stops.",
	"They sent one to every studio in town, and three of them already stopped answering their phones, so I would like us not to be the fourth one on that list by the end of today."]
const PAW := 0.12              # metres from the wrist to the finger tips
const USED := 0.08             # a paw this far from where it hangs is doing something (Torque has short arms)
var failed := 0
var said := 0

func _initialize() -> void:
	_run.call_deferred()

func fail(why: String) -> void:
	failed += 1
	print("FAIL  ", why)

func _bone(sk: Skeleton3D, bone: String) -> Vector3:
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))).origin

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		DirAccess.make_dir_recursive_absolute(a[0])
	RenderingServer.render_loop_enabled = a.size() > 0      # only the numbers are needed: ten times faster
	State.save_path = "user://campaign_speaking_shot.cfg"
	var c := Campaign.new()
	root.add_child(c)
	for k in 10:
		await process_frame
	c.state = State.new(State.fresh("vig"))
	for stage in STAGES:
		c._stage_cast(stage[0], stage[1])
		for id in stage[0]:
			for n in LINES.size():
				await _line(c, id, n, "%s/%d" % [a[0], STAGES.find(stage)] if a.size() > 0 else "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(State.save_path))
	var size := "%dx%d" % [root.size.x, root.size.y]
	print("CAMPAIGN SPEAKING SHOT PASS (%s, %d lines)" % [size, said] if failed == 0 and said > 0 else "CAMPAIGN SPEAKING SHOT FAIL (%s, %d problems)" % [size, failed])
	quit(0 if failed == 0 and said > 0 else 1)

func _line(c: Node, id: String, n: int, folder: String) -> void:
	var sk: Skeleton3D = c.arena.actors[id].mover.skel
	c.arena.pose(id, "")
	for k in 45:
		await process_frame
	var hang := {}
	for h in ["l", "r"]:
		hang[h] = _bone(sk, "hand_" + h)
	c.said = 0
	c._say(id, LINES[n])
	# The gesture's height: the frame its paws are furthest from hanging, once the camera has arrived.
	var peak := 0.0
	var seen := {}
	for k in 34:
		await process_frame
		var reach := 0.0
		for h in hang:
			reach = maxf(reach, _bone(sk, "hand_" + h).distance_to(hang[h]))
		if k < 14 or reach <= peak:
			continue
		peak = reach
		seen = _look(c, id, sk, hang)
		if folder != "":
			root.get_texture().get_image().save_png("%s_%s_%d.png" % [folder, id, n])
	var what := "%s, \"%s\"" % [id, LINES[n].left(24)]
	if seen.is_empty() or seen.paws == 0:
		fail(what + ": no paw was in use, so this line tests nothing")
	else:
		said += 1
		if folder != "":
			print("SEEN  %s: lowest paw %.2f, box %.2f" % [what, seen.low, seen.box])
		if seen.low > seen.box:
			fail("%s: a paw is at %.2f of the screen's height, the box starts at %.2f" % [what, seen.low, seen.box])
		if seen.side < 0.0 or seen.side > 1.0 or seen.ears < 0.0:
			fail("%s: a paw or the ears are off the screen (across %.2f, ears %.2f)" % [what, seen.side, seen.ears])
		if seen.front != "":
			fail("%s: %s stands in front" % [what, seen.front])
	for k in 2:
		c.tapped.emit("next")
		await process_frame

func _look(c: Node, id: String, sk: Skeleton3D, hang: Dictionary) -> Dictionary:
	var cam: Camera3D = c.arena.cam
	var view := root.get_visible_rect().size
	var lay: Dictionary = c.UI.say_layout(c.say_label.text, c.W(), c.H(), c.wide())
	var out := {"paws": 0, "low": 0.0, "side": 0.5, "box": lay.box.position.y / view.y, "front": ""}
	var home: Vector3 = c.arena.actors[id].root.global_position
	out.ears = cam.unproject_position(home + Vector3(0, 1.92, 0)).y / view.y
	var body: Array = [cam.unproject_position(home + Vector3(0, 1.5, 0))]
	for h in hang:
		var at := _bone(sk, "hand_" + h)
		if at.distance_to(hang[h]) < USED:
			continue
		out.paws += 1
		body.append(cam.unproject_position(at))
		for p in [at, at + (at - _bone(sk, "lowerarm_" + h)).normalized() * PAW]:
			var s: Vector2 = cam.unproject_position(p) / view
			out.low = maxf(out.low, s.y)
			if absf(s.x - 0.5) > absf(out.side - 0.5):
				out.side = s.x
	for k in c.arena.actors:
		var o: Vector3 = c.arena.actors[k].root.global_position
		if k == id or not c.arena.actors[k].root.visible or cam.is_position_behind(o) or cam.global_position.distance_to(o) > cam.global_position.distance_to(home):
			continue
		var x := cam.unproject_position(o + Vector3(0, 1.2, 0)).x
		var r := absf(cam.unproject_position(o + Vector3(0, 1.2, 0) + cam.global_basis.x * 0.22).x - x)
		if body.any(func(p): return absf(p.x - x) < r):
			out.front = k
	return out
