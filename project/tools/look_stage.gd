extends SceneTree
## Renders the stage in one incident set-up, with the real Stage and Props, for looking at art.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 \
##     --script res://tools/look_stage.gd -- <drift|drift_fixed|green|scope|fable> <out.png> [shot]
const Stage = preload("res://episode/stage.gd")
const Props = preload("res://episode/props.gd")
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
	var shot := "battle"
	match what:
		"drift", "drift_fixed":
			var r := Props.new("drift")
			if what == "drift_fixed":
				r.heads[0].state = "verified"
				r.heads[1].state = "fixed"
			stage.sync_hydra(r.heads, true, true)
		"green":
			stage.sync_board(["green", "green", "green", "green"], false)
		"scope":
			stage.set_fable(true)
			stage.sync_creep(Props.new("scope"))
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
