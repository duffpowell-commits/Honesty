extends SceneTree
## Pictures of the prologue's own things in the game: the lunch table in each state, the cabinet and printer, the
## build board, the IN tray, the Creep's tickets, the mess.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 390x844 --script res://tools/look_play.gd -- <folder>
const Stage = preload("res://episode/stage.gd")
const Rules = preload("res://episode/rules.gd")
var stage: Node3D
var out := ""
func _initialize() -> void:
	_run.call_deferred()
func snap(what: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, what])
func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	stage = Stage.new()
	var tall: bool = root.size.y > root.size.x
	if tall:                     # upright the picture is the top of the screen, 390 x 312
		root.size = Vector2i(780, 624)
	root.add_child(stage)
	await process_frame
	stage.aspect = float(root.size.x) / root.size.y
	stage.lift = 0.0 if tall else 0.42
	stage.set_reduced(true)
	Stage.SHOTS["cab_close"] = [Vector3(1.0, 1.75, 2.5), Vector3(3.05, 1.05, -0.35), 40.0]
	stage.formation("line", false)
	stage.show_table(true)
	stage.set_chaos(1, false)
	stage.cut("lunch")
	stage.sync_patty(false, [false, false], [false, false])
	await snap("1_lunch_unknown")
	stage.sync_patty(true, [true, true], [false, false], -1, true)
	await snap("2_lunch_marked")
	stage.shuffle_table(0.0)
	await snap("3_lunch_swapped")
	stage.show_table(true)
	stage.cut("battle")
	await snap("4_incident_1")
	stage.show_table(false)
	stage.cut("cab_close")
	await snap("5_cabinet")
	for i in 3:
		stage.open_drawer(i, 1.0)
	stage.set_chaos(8, false)
	await snap("6_cabinet_open")
	stage.cut("battle")
	await snap("7_mess")
	for i in 3:
		stage.open_drawer(i, 0.0)
	var r := Rules.new()
	r.start("green")
	stage.sync_board(["red", "proven", "fixed", "green"], true)
	stage.cut("threat")
	await snap("8_build_board")
	stage.hide_board()
	r.start("backlog", 2, true)
	stage.sync_mobs(r.mobs, false)
	await snap("9_in_tray")
	stage.hide_mobs()
	r.start("scope", 2, true)
	stage.sync_creep(r)
	stage.creep_size = stage.creep_goal
	stage.cut("battle")
	await snap("a_scope_creep")
	stage.set_fable(false)
	stage.hide_creep()
	stage.cut("office")
	await snap("b_office")
	quit()
