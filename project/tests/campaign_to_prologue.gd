extends SceneTree
## From the campaign's title to the prologue and back, twice, with nothing going wrong behind the change of scene.
## (Dec 23: the button's code asked for a timer from a tree the old scene had just left. That is only an error line in a
## test or a phone build, but a web build, a release one, crashed the tab.)
##   godot --headless --path . --script res://tests/campaign_to_prologue.gd
## Last line: CAMPAIGN TO PROLOGUE PASS or CAMPAIGN TO PROLOGUE FAIL.
const Episode = preload("res://episode/episode.gd")
const State = preload("res://campaign/state.gd")

class Ear extends Logger:
	var heard: PackedStringArray = []
	func _log_error(function: String, file: String, line: int, code: String, why: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			heard.append("%s (%s:%d %s)" % [why if why != "" else code, file, line, function])

var ear := Ear.new()
var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)

func _initialize() -> void:
	Engine.max_fps = 0
	Episode.splashed = true
	Episode.save_path = "user://to_prologue_episode.cfg"
	State.save_path = "user://to_prologue_campaign.cfg"
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(844, 390)
	for time in ["first", "second"]:
		change_scene_to_file("res://campaign/campaign.tscn")
		for k in 20:
			await process_frame
		OS.add_logger(ear)
		current_scene.tapped.emit("prologue")
		for k in 60:
			await process_frame
		OS.remove_logger(ear)
		check(current_scene != null and current_scene.scene_file_path == "res://episode/episode.tscn", "the %s time, PROLOGUE opens the prologue" % time)
		check(ear.heard.is_empty(), "the %s time, nothing went wrong on the way%s" % [time, "" if ear.heard.is_empty() else ": " + " | ".join(ear.heard)])
		ear.heard.clear()
	print("CAMPAIGN TO PROLOGUE PASS" if fails == 0 else "CAMPAIGN TO PROLOGUE FAIL")
	quit(0 if fails == 0 else 1)
