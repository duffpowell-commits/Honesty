extends SceneTree
## Captures Blitzo's T-057 contest test shot in the real game (Godot 4.8, frozen build acd24326):
## boots the episode, taps New game, lets the opening play with the performance layer on top, taps past
## Vig's line at LINE_2, saves every frame for SHOT_END seconds and bakes each fox's final pose into an
## Animation resource. Run from project/ with the contest folder linked in as res://_blitzo_t057:
##   ln -s ../review/blitzo-t057-contest _blitzo_t057
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 720x1280 --fixed-fps 30 \
##     --script res://_blitzo_t057/tools/capture_t057_test_shot.gd -- /tmp/frames [bake_dir]
const Episode = preload("res://episode/episode.gd")
const Perf = preload("res://_blitzo_t057/anim/t057_desk_row_performance.gd")
const NAMES := ["t057_desk_row_vig_quiet_morning", "t057_desk_row_blitzo_no_bugs", "t057_desk_row_torque_listen", "t057_desk_row_claude_hands_off"]
var ep: Node
var frame := 0
var start := -1
var out := ""
var bake_dir := ""
var perf: Node
var rec := [[], [], [], []]   # per fox, per frame: {bone: Quaternion} + "_pos", "_lid"
var tapped := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	if args.size() > 1:
		bake_dir = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	Episode.save_path = "user://blitzo_t057.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Episode.save_path))
	change_scene_to_file.call_deferred("res://episode/episode.tscn")

func _process(_d: float) -> bool:
	frame += 1
	ep = current_scene
	if ep == null or not "hud" in ep or ep.hud == null:
		return false
	if start < 0:
		if ep.hud.card.get("title", "") == "SLOP WARS" and not ep.hud._held():
			for b in ep.hud.buttons():
				if b.key == "card:new" and not b.disabled:
					_tap(b.rect.get_center())
					start = frame
					perf = Perf.new()
					perf.setup(ep.stage)
					ep.add_child(perf)
					perf.after = record
					print("CAPTURE START ", frame)
					break
		return false
	var f := frame - start
	var now := f / 30.0
	perf.now_t = now
	if not tapped and now >= Perf.LINE_2 and ep.hud.waiting:
		ep.hud._advance()
		tapped = true
	if f % 30 == 0:
		print("t=%.2f line '%s: %s' vig %s" % [now, ep.hud.speaker, ep.hud.words, ep.stage.mover(0).state()])
	if out != "" and f >= 1:
		root.get_texture().get_image().save_png("%s/%05d.png" % [out, f - 1])
	if f >= int(Perf.SHOT_END * 30.0):
		if bake_dir != "":
			_bake()
		print("CAPTURE END ", frame)
		quit()
	return false

## Called by the performance node right after it has posed everyone (after the stage's own step).
func record() -> void:
	for i in 4:
		var a = ep.stage.acts[i]
		var snap := {}
		for b in a.skel.get_bone_count():
			snap[b] = a.skel.get_bone_pose_rotation(b)
			snap[-1 - b] = a.skel.get_bone_pose_scale(b)
		var m: Node3D = ep.stage.mover(i)
		snap["_pos"] = m.fox.position
		snap["_rot"] = m.fox.quaternion
		if i == 0 and perf.lid != null:
			snap["_lid"] = perf.lid.get_blend_shape_value(perf.lid_shape)
		rec[i].append(snap)

func _bake() -> void:
	DirAccess.make_dir_recursive_absolute(bake_dir)
	for i in 4:
		var a = ep.stage.acts[i]
		var m: Node3D = ep.stage.mover(i)
		var root_node: Node3D = m.fox
		var anim := Animation.new()
		anim.length = rec[i].size() / 30.0
		anim.step = 1.0 / 30.0
		var skel_path: String = str(root_node.get_path_to(a.skel))
		for b in a.skel.get_bone_count():
			var name: String = a.skel.get_bone_name(b)
			var tr: int = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr, NodePath("%s:%s" % [skel_path, name]))
			var moved := false
			for k in rec[i].size():
				anim.rotation_track_insert_key(tr, k / 30.0, rec[i][k][b])
				if not rec[i][k][b].is_equal_approx(rec[i][0][b]):
					moved = true
			if not moved:
				anim.remove_track(tr)
			if name.begins_with("eye"):
				var st := anim.add_track(Animation.TYPE_SCALE_3D)
				anim.track_set_path(st, NodePath("%s:%s" % [skel_path, name]))
				for k in rec[i].size():
					anim.scale_track_insert_key(st, k / 30.0, rec[i][k][-1 - b])
		var pt := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(pt, NodePath("."))
		var rt := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(rt, NodePath("."))
		for k in rec[i].size():
			anim.position_track_insert_key(pt, k / 30.0, rec[i][k]["_pos"])
			anim.rotation_track_insert_key(rt, k / 30.0, rec[i][k]["_rot"])
		if i == 0 and perf.lid != null:
			var bt := anim.add_track(Animation.TYPE_BLEND_SHAPE)
			anim.track_set_path(bt, NodePath("%s:ThirdEyeClosed" % str(root_node.get_path_to(perf.lid))))
			for k in rec[i].size():
				anim.blend_shape_track_insert_key(bt, k / 30.0, rec[i][k]["_lid"])
		var lib_path := "%s/%s.res" % [bake_dir, NAMES[i]]
		var err := ResourceSaver.save(anim, lib_path, ResourceSaver.FLAG_COMPRESS)
		print("BAKED ", NAMES[i], " tracks ", anim.get_track_count(), " root ", root_node.name, " skel ", skel_path, " err ", err)

func _tap(at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
