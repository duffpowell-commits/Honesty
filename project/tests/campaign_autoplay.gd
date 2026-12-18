extends SceneTree
## Plays the whole campaign through its real screens, start to credits, with the autoplayer picking
## every button and every action: lead pick, roles, the cold open, five arcs of four floors with every
## hook, mid-boss and villain pair, twelve studio days, the finale and the credits. Prints a line per
## step and "CAMPAIGN AUTOPLAY PASS (lead)" when the credits have rolled. Run with a log that is
## then searched for SCRIPT ERROR (tools/campaign_checks.sh does both).
##
##   godot --headless --path project --script res://tests/campaign_autoplay.gd -- [lead] [speed]

const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")

var started := 0
var last := 0
var lead := "vig"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	lead = args[0] if args.size() > 0 else "vig"
	Campaign.autoplay = true
	Campaign.auto_lead = lead
	Campaign.auto_speed = float(args[1]) if args.size() > 1 else 10.0
	Campaign.progress = []
	State.save_path = "user://campaign_autoplay_%s.cfg" % lead
	started = Time.get_ticks_msec()
	change_scene_to_file("res://campaign/campaign.tscn")

func _process(_delta: float) -> bool:
	var p: Array = Campaign.progress
	while last < p.size():
		print("step %s  (%.0f s)" % [p[last], (Time.get_ticks_msec() - started) / 1000.0])
		last += 1
	if "done" in p:
		var s := State.load_run()
		print("battles %d, losses %d, SHIP ITs %d, baton passes %d, dual techs %d, lead Lv %d, difficulty %s" % [s.stats.battles, s.stats.losses,
			s.stats.all_outs, s.stats.batons, s.stats.duals, s.foxes[lead].lv, s.difficulty])
		var arcs := 0
		for step in p:
			if str(step).begins_with("arc_outro"):
				arcs += 1
		if arcs == 5 and s.stats.battles >= 60:
			print("CAMPAIGN AUTOPLAY PASS (%s)" % lead)
		else:
			print("CAMPAIGN AUTOPLAY FAIL: %d arcs closed, %d battles" % [arcs, s.stats.battles])
		Engine.time_scale = 1.0
		quit(0)
	elif "stuck" in p:
		print("CAMPAIGN AUTOPLAY FAIL: stuck on a fight")
		quit(1)
	elif Time.get_ticks_msec() - started > 3600 * 1000:
		print("CAMPAIGN AUTOPLAY FAIL: timed out")
		quit(1)
	return false
