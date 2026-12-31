extends SceneTree
## A save file is a text file anyone can edit. One with the wrong kinds of values in it must come
## up as a fresh run on the title screen, without a script error.
##   godot --headless --path . --script res://tests/episode_bad_save.gd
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
	if frames < 40 or ep == null or not ep.has_method("battle"):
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
		# Second file: a run that is otherwise sound, with the wrong kinds of things in the records the last card and
		# the story read. They must come back as on a new run, not be handed on as they are.
		stage = 1
		frames = 0
		var cfg := ConfigFile.new()
		cfg.set_value("run", "chapter", "scope")
		cfg.set_value("run", "carry", 2)
		cfg.set_value("run", "stats", {"turns": 9, "mistakes": 1, "done": ["patty"], "seen": [], "ship_its": "lots", "shipped": "yes"})
		cfg.set_value("run", "rules", {})
		cfg.save(Episode.save_path)
		reload_current_scene()
		return false
	var its = ep.stats.get("ship_its")
	ok = ep.chapter == "scope" and its is int and its == 0 and ep.stats.get("shipped") is bool and ep.stats.shipped == false
	print("EPISODE BAD SAVE PASS" if ok else "EPISODE BAD SAVE FAIL: a bad record of the morning was kept: SHIP ITs %s, shipped %s" % [str(its), str(ep.stats.get("shipped"))])
	quit(0 if ok else 1)
	return false
