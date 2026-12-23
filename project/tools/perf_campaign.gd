extends SceneTree
## Triangles, draw calls and memory of a campaign fight and a story scene, before the UI, at each camera.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/perf_campaign.gd
## Frame times here are a software renderer in a container, not a phone: the portable numbers are the counts.
const D = preload("res://campaign/data.gd")
const Arena = preload("res://campaign/arena.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	for i in 5:
		var arc: Dictionary = D.ARCS[i]
		if i in [0, 2, 4]:
			if arena.has_method("go_studio"):
				arena.call("go_studio", i, arc.accent)
			else:
				arena.call("dress", arc.tint, arc.accent, "field")
			arena.clear_enemies()
			for k in 4:
				arena.add_fox(D.FOXES[k], Arena.FIGHT + Arena.RING_SPOTS[k], PI)
			arena.add_fox("draper", Arena.BENCH_SPOT, PI)
			var foes: Array = {0: ["tick", "tick", "lint"], 2: ["creep"], 4: ["autopilot", "loop"]}[i]
			for k in foes.size():
				arena.add_enemy("e%d" % k, foes[k], Arena.FIGHT + Arena.FOE_SPOTS[foes.size() - 1][k], 0.0, Arena.FOE_ROOM[foes.size() - 1])
			for sh in ["shot_settle", "shot_wide", "shot_party"]:
				arena.call(sh, 0.0)
				await _count("fight arc%d %s" % [i + 1, sh])
		if arena.has_method("go_arc"):
			arena.call("go_arc", arc)
		else:
			arena.call("dress", arc.tint, arc.accent, "field")
		arena.frame(Vector3(0.3, 2.4, 7.0), Vector3(0.3, 1.2, 0), 0.0, 48)
		await _count("story arc%d" % (i + 1))
	print("PERF memory: video %.1f MB, textures %.1f MB, buffers %.1f MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0])
	quit(0)
func _count(what: String) -> void:
	for f in 4:
		await process_frame
	var tris := 0
	var calls := 0
	var t := Time.get_ticks_usec()
	for f in 10:
		await process_frame
		tris = maxi(tris, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
		calls = maxi(calls, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	print("PERF %-28s tris %7d  draw calls %4d  frame %.0f ms (software)" % [what, tris, calls, (Time.get_ticks_usec() - t) / 10000.0])
