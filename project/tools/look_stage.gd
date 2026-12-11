extends SceneTree
## Renders the stage in one incident set-up, with the real Stage and Rules, for looking at art.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 \
##     --script res://tools/look_stage.gd -- <drift|drift_fixed|green|scope|fable> <out.png> [shot]
const Stage = preload("res://episode/stage.gd")
const Rules = preload("res://episode/rules.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var what: String = args[0]
	var stage := Stage.new()
	root.add_child(stage)
	await process_frame
	stage.formation("line", false)
	stage.show_table(false)
	var r := Rules.new()
	var shot := "battle"
	match what:
		"drift", "drift_fixed":
			r.start("drift")
			if what == "drift_fixed":
				r.heads[0].state = "verified"
				r.heads[1].state = "fixed"
				r.heads[2].tape = 2
				r.heads[2].splits = 2
			stage.sync_hydra(r.heads, true, true)
		"green":
			r.start("green")
			stage.sync_board(r.checks, false)
		"scope":
			r.start("scope", 3, true)
			stage.set_fable(true)
			stage.sync_creep(r)
		"fable":
			stage.set_fable(true)
			shot = "party"
	if args.size() > 2:
		shot = args[2]
	stage.cut(shot)
	for f in 150:
		await process_frame
	root.get_texture().get_image().save_png(args[1])
	print("LOOK STAGE DONE ", what)
	quit()
