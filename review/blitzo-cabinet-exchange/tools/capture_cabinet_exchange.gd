extends SceneTree
## Captures Blitzo's cabinet-exchange pass 1 in the real game (Godot 4.8, build 7a6aa21): New game, the
## opening's lines tapped at a fixed pace, the cabinet beat with the performance on top, every frame of
## the exchange saved, and Claude's final pose baked to an Animation resource.
## From project/, with the folder linked in (local only, never committed):
##   ln -s ../review/blitzo-cabinet-exchange _blitzo_cab
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 720x1280 --fixed-fps 30 \
##     --script res://_blitzo_cab/tools/capture_cabinet_exchange.gd -- /tmp/frames [bake_dir] [ref]
## With "ref" as the third argument it renders one framing reference PNG instead (see README).
const Episode = preload("res://episode/episode.gd")
const Perf = preload("res://_blitzo_cab/anim/cabinet_claude_dodge_performance.gd")
const CLIP := "t057_cabinet_claude_coffee_dodge"
## Taps before the cabinet beat (seconds after each line appears): Vig's first line, Blitzo, Claude.
const READ := [4.0, 3.0, 4.0]
## The framing reference: same lens height and field of view as "cabinet", pulled in on Claude so his
## head and shoulders read at phone size in the portrait picture. For the builder to judge, not code.
const REF_AT := 2.4          # seconds after T0 (Claude's tell)
var ep: Node
var frame := 0
var start := -1
var t0 := -1
var out := ""
var bake_dir := ""
var ref := false
var perf: Node
var rec: Array = []
var taps := 0
var line_seen := -1
var last_words := ""
var tapped_vig := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	if args.size() > 1:
		bake_dir = args[1]
	ref = args.size() > 2 and args[2] == "ref"
	DirAccess.make_dir_recursive_absolute(out)
	Episode.save_path = "user://blitzo_cab.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Episode.save_path))
	change_scene_to_file.call_deferred("res://episode/episode.tscn")

func _process(_d: float) -> bool:
	frame += 1
	ep = current_scene
	if ep == null or not "hud" in ep or ep.hud == null:
		return false
	var h = ep.hud
	if start < 0:
		if h.card.get("title", "") == "SLOP WARS" and not h._held():
			for b in h.buttons():
				if b.key == "card:new" and not b.disabled:
					_tap(b.rect.get_center())
					start = frame
					print("START ", frame)
					break
		return false
	var words: String = h.speaker + ": " + h.words
	if words != last_words:
		last_words = words
		line_seen = frame
		print("f=%d t=%.2f T0+%.2f LINE %s waiting=%s" % [frame - start, (frame - start) / 30.0, (frame - t0) / 30.0 if t0 > 0 else -1.0, words, h.waiting])
	if t0 < 0:
		if taps < READ.size() and h.waiting and frame - line_seen >= int(READ[taps] * 30.0):
			h._advance()
			taps += 1
			if taps == READ.size():
				t0 = frame
				perf = Perf.new()
				perf.setup(ep.stage)
				perf.after = record
				ep.add_child(perf)
				print("T0 ", frame - start)
		return false
	var f := frame - t0
	var now := f / 30.0
	perf.now_t = now
	if not tapped_vig and now >= Perf.LINE_CLAUDE and h.waiting and h.speaker == "Vig":
		h._advance()
		tapped_vig = true
	if ref:
		if f == int(REF_AT * 30.0):
			var m: Node3D = ep.stage.mover(3)
			var at := m.global_position
			var cam: Camera3D = ep.stage.cam
			var look := at + Vector3(0.05, 1.45, 0)
			var cl: Vector3 = ep.stage.cam_look
			var dir: Vector3 = (cam.global_position - cl).normalized()
			ep.stage.cam_pos = look + dir * 2.1
			ep.stage.cam_look = look
			ep.stage.cam_fov = 34.0
		if f == int(REF_AT * 30.0) + 3:
			root.get_texture().get_image().save_png("%s/framing_reference.png" % out)
			print("REF saved")
			quit()
		return false
	if f >= 1:
		root.get_texture().get_image().save_png("%s/%05d.png" % [out, f - 1])
	if f >= int(Perf.SHOT_END * 30.0):
		if bake_dir != "":
			_bake()
		print("END ", frame - start)
		quit()
	return false

func record() -> void:
	var a = ep.stage.acts[3]
	var snap := {}
	for b in a.skel.get_bone_count():
		snap[b] = a.skel.get_bone_pose_rotation(b)
	var m: Node3D = ep.stage.mover(3)
	snap["_pos"] = m.fox.position
	snap["_rot"] = m.fox.quaternion
	snap["_pelvis"] = a.skel.get_bone_pose_position(0)
	rec.append(snap)

func _bake() -> void:
	DirAccess.make_dir_recursive_absolute(bake_dir)
	var a = ep.stage.acts[3]
	var root_node: Node3D = ep.stage.mover(3).fox
	var anim := Animation.new()
	anim.length = (rec.size() - 1) / 30.0
	anim.step = 1.0 / 30.0
	var skel_path: String = str(root_node.get_path_to(a.skel))
	for b in a.skel.get_bone_count():
		var tr: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, NodePath("%s:%s" % [skel_path, a.skel.get_bone_name(b)]))
		for k in rec.size():
			anim.rotation_track_insert_key(tr, k / 30.0, rec[k][b])
	var pp: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pp, NodePath("%s:%s" % [skel_path, a.skel.get_bone_name(0)]))
	var pt: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pt, NodePath("."))
	var rt: int = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(rt, NodePath("."))
	for k in rec.size():
		anim.position_track_insert_key(pp, k / 30.0, rec[k]["_pelvis"])
		anim.position_track_insert_key(pt, k / 30.0, rec[k]["_pos"])
		anim.rotation_track_insert_key(rt, k / 30.0, rec[k]["_rot"])
	var err := ResourceSaver.save(anim, "%s/%s.res" % [bake_dir, CLIP], ResourceSaver.FLAG_COMPRESS)
	print("BAKED ", CLIP, " tracks ", anim.get_track_count(), " len ", anim.length, " root ", root_node.name, " skel ", skel_path, " err ", err)

func _tap(at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
