extends SceneTree
## How long the studio and an arc's place take to come up, and what going to a fight and back costs.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/perf_places.gd
## Milliseconds on this machine with a software renderer, not a phone.
const D = preload("res://campaign/data.gd")
const Arena = preload("res://campaign/arena.gd")
var arena: Arena
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	arena = Arena.new()
	var t := Time.get_ticks_usec()
	root.add_child(arena)
	print("PLACES studio, first time: %.0f ms to build" % ((Time.get_ticks_usec() - t) / 1000.0))
	for k in 5:
		arena.add_fox(D.FOXES[k], Vector3(-2.4 + k * 1.2, 0, 2.4), PI)
	arena.shot_wide(0.0)
	for f in 20:
		await process_frame
	var usual := 0.0
	for f in 10:
		t = Time.get_ticks_usec()
		await process_frame
		usual += (Time.get_ticks_usec() - t) / 10000.0
	print("PLACES an ordinary frame: %.0f ms" % usual)
	for arc in D.ARCS:
		await _go("to %s, first time" % arc.id, func(): arena.go_arc(arc))
		await _go("to a fight", func(): arena.go_studio(0, arc.accent))
		await _go("back to %s" % arc.id, func(): arena.go_arc(arc))
	print("PLACES loaded at the end: ", arena.places.keys())
	quit(0)
func _go(what: String, move: Callable) -> void:
	var t := Time.get_ticks_usec()
	move.call()
	var built := (Time.get_ticks_usec() - t) / 1000.0
	var worst := 0.0
	for f in 4:
		t = Time.get_ticks_usec()
		await process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
	print("PLACES %-28s call %4.0f ms, slowest of the next frames %4.0f ms" % [what, built, worst])
