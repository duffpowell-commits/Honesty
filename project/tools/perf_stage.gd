extends SceneTree
## Visible triangles, draw calls, frame time and memory for each incident's set-up and camera, with
## the real Stage and Rules. Budget: 300k visible triangles (standard), 500k (high).
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/perf_stage.gd
## Frame times here are a software renderer in a container, not a phone: read the triangle and
## draw-call counts as the portable numbers. Last line: PERF PASS or PERF FAIL.
const Stage = preload("res://episode/stage.gd")
const Rules = preload("res://episode/rules.gd")
const BUDGET := 300000
const SETUPS := [["patty", "battle"], ["green", "battle"], ["drift", "battle"], ["drift", "threat"], ["backlog", "battle"],
	["scope", "battle"], ["scope", "finale"], ["fable", "hero"], ["office", "office"]]
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var stage := Stage.new()
	root.add_child(stage)
	await process_frame
	var worst := 0
	for su in SETUPS:
		stage.formation("line", false)
		stage.show_table(su[0] == "patty")
		stage.hide_board()
		stage.hide_hydra()
		stage.hide_mobs()
		stage.hide_creep()
		stage.set_fable(su[0] in ["scope", "fable"])
		var r := Rules.new()
		match su[0]:
			"patty":
				r.start("patty")
				stage.sync_patty(false, r.made, r.verified)
			"green":
				r.start("green")
				stage.sync_board(r.checks, false)
			"drift":
				r.start("drift")
				stage.sync_hydra(r.heads, true, true)
			"backlog":
				r.start("backlog", 2, true)
				stage.sync_mobs(r.mobs, false)
			"scope":
				r.start("scope", 3, true)
				stage.sync_creep(r)
		stage.cut(su[1])
		for f in 120:
			await process_frame
		var tris := 0
		var calls := 0
		var ms := 0.0
		for f in 60:
			await process_frame
			tris = maxi(tris, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
			calls = maxi(calls, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
			ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		worst = maxi(worst, tris)
		print("PERF %-8s %-7s visible tris %7d  draw calls %4d  process %.2f ms/frame" % [su[0], su[1], tris, calls, ms / 60.0])
	print("PERF memory: static %.1f MB, video %.1f MB, texture %.1f MB" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
	print("PERF worst %d visible triangles of a %d budget" % [worst, BUDGET])
	print("PERF PASS" if worst <= BUDGET else "PERF FAIL")
	quit(0 if worst <= BUDGET else 1)
