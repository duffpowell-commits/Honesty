extends SceneTree
## The game was renamed (Dec 22, 2026: Slop Wars to Total Foxup). Its name also names the save folder on desktop and in
## browsers, so project.godot pins the old folder. This checks the pin, and that a run saved there before the rename is
## the run the game picks up now.
##   godot --headless --path project --script res://tests/save_folder_tests.gd
## Last line: SAVE FOLDER PASS or SAVE FOLDER FAIL.
const State = preload("res://campaign/state.gd")
const OLD := "app_userdata/The Slop Wars - Proof Kitchen"
var fails := 0
func check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	if not ok:
		fails += 1
func _initialize() -> void:
	check(ProjectSettings.get_setting("application/config/name") == "Total Foxup", "the game is called Total Foxup")
	check(OS.get_user_data_dir().ends_with(OLD), "saves are still in the old folder: " + OS.get_user_data_dir())
	check(ProjectSettings.get_setting("application/config/custom_user_dir_name") == "godot/" + OLD, "the browser build keeps the same folder")
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	check(presets.get_value("preset.1.options", "package/unique_name") == "com.studio3idfox.slopwars", "Android still sees the same app")
	check(presets.get_value("preset.1.options", "package/name") == "Total Foxup", "Android shows the new name")
	# a run written the way the old build wrote it: by path, in the old folder
	var was := State.save_path
	State.save_path = "user://save_folder_test.cfg"
	State.erase()
	var run = State.new(State.fresh("torque"))
	run.save()
	var here := OS.get_data_dir().path_join("godot").path_join(OLD).path_join("save_folder_test.cfg")
	check(FileAccess.file_exists(here), "the run is on disk at " + here)
	State.erase()
	State.save_path = was
	print("SAVE FOLDER PASS" if fails == 0 else "SAVE FOLDER FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
