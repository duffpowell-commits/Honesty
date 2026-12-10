extends SceneTree
## A save file is a text file anyone can edit. One with the wrong kinds of values in it must come
## up as a fresh run on the title screen, without a script error.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/episode_bad_save.gd
## Last line: EPISODE BAD SAVE PASS, or what it found instead.

const Episode = preload("res://episode/episode.gd")
var frames := 0

func _initialize() -> void:
	Episode.save_path = "user://episode_bad_save.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("run", "chapter", 42)
	cfg.set_value("run", "carry", ["x"])
	cfg.set_value("run", "stats", "nope")
	cfg.set_value("run", "rules", 7)
	cfg.set_value("prefs", "sound", "loud")
	cfg.save(Episode.save_path)
	change_scene_to_file.call_deferred("res://episode/episode.tscn")

func _process(_delta: float) -> bool:
	frames += 1
	var ep = current_scene
	if frames < 40 or ep == null or not ep.has_method("coach"):
		if frames > 600:
			print("EPISODE BAD SAVE FAIL: the episode never came up")
			quit(1)
		return false
	var title: String = ep.hud.card.get("title", "")
	var ok: bool = ep.chapter == "opening" and ep.carry == 0 and ep.saved_rules.is_empty() and title == "SLOP WARS" \
		and ep.stats.get("done") is Array
	print("EPISODE BAD SAVE PASS" if ok else "EPISODE BAD SAVE FAIL: chapter %s, carry %s, card “%s”" % [ep.chapter, ep.carry, title])
	quit(0 if ok else 1)
	return false
