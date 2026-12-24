extends SceneTree
## A save file is a text file anyone can edit. One with the wrong kinds of values in it must come
## up as a fresh run on the title screen, without a script error.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/episode_bad_save.gd
## Last line: EPISODE BAD SAVE PASS, or what it found instead.

const Episode = preload("res://episode/episode.gd")
var frames := 0
var stage := 0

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
	if stage == 0 and title == "" and ep.get_node_or_null("Splash") != null and frames < 600:
		return false               # the 2.5 s studio splash plays before the title on a fresh launch
	if stage == 1:
		title = "TOTAL FOXUP"        # the second file is a sound run; only its two records are looked at
	var ok: bool = stage == 1 or (ep.chapter == "opening" and ep.carry == 0 and ep.saved_rules.is_empty() and title == "TOTAL FOXUP" \
		and ep.stats.get("done") is Array)
	if not ok:
		print("EPISODE BAD SAVE FAIL: chapter %s, carry %s, card “%s”" % [ep.chapter, ep.carry, title])
		quit(1)
		return false
	if stage == 0:
		# Second file: a run that is otherwise sound, with the wrong kinds of things in the two records
		# the release reads. They must come back empty, not be handed to the release as they are.
		stage = 1
		frames = 0
		var cfg := ConfigFile.new()
		cfg.set_value("run", "chapter", "scope")
		cfg.set_value("run", "carry", 2)
		cfg.set_value("run", "stats", {"turns": 9, "mistakes": 1, "done": ["patty"], "seen": [], "wrong": {"patty": "lots", 3: 1}, "shipped": "yes"})
		cfg.set_value("run", "rules", {})
		cfg.save(Episode.save_path)
		reload_current_scene()
		return false
	var wrong = ep.stats.get("wrong")
	ok = ep.chapter == "scope" and wrong is Dictionary and wrong.is_empty() and ep.stats.get("shipped") is bool and ep.stats.shipped == false
	print("EPISODE BAD SAVE PASS" if ok else "EPISODE BAD SAVE FAIL: a bad record of the morning was kept: wrong %s, shipped %s" % [str(wrong), str(ep.stats.get("shipped"))])
	quit(0 if ok else 1)
	return false
