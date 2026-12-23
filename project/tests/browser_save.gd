extends SceneTree
## A browser closed right after a step (Vig, Dec 23): the save's copy in the browser's own storage is there before
## write() returns, and comes back over a file that never got that far.
##   godot --headless --path . --script res://tests/browser_save.gd
## Last line: BROWSER SAVE PASS or BROWSER SAVE FAIL. (tools/web_close_check.mjs does it to a real browser.)
const SaveFile = preload("res://save_file.gd")
const State = preload("res://campaign/state.gd")
const Episode = preload("res://episode/episode.gd")
const PATH := "user://browser_save_test.cfg"
var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)

func step(n: int) -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "step", n)
	cfg.set_value("run", "words", "It’s “three lines”\nand a \\ and a </script>")
	return cfg

## What the file says, as a new visit finds it.
func visit(path := PATH) -> int:
	SaveFile._recovered.clear()
	SaveFile.recover(path)
	var cfg := ConfigFile.new()
	return cfg.get_value("run", "step", -1) if cfg.load(path) == OK else -1

func file(text: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)

func _initialize() -> void:
	DirAccess.remove_absolute(PATH)
	check(SaveFile.write(step(1), PATH) and SaveFile.stand_in == null, "a phone writes its file")
	file("")
	check(visit() == -1, "and only its file")

	SaveFile.stand_in = {}
	check(SaveFile.write(step(1), PATH), "in a browser it saves")
	var first := FileAccess.get_file_as_string(PATH)
	check(SaveFile.write(step(2), PATH), "and saves again")
	file(first)
	check(visit() == 2, "closed before the file was stored: the last step comes back")
	check(FileAccess.get_file_as_string(PATH) == step(2).encode_to_text(), "letter for letter")
	DirAccess.remove_absolute(PATH)
	check(visit() == 2, "closed before the first file was ever stored: it comes back too")
	file(first.left(9))
	check(visit() == 2, "over a file cut short as well")
	SaveFile.write(step(3), PATH)
	file(first)
	SaveFile.recover(PATH)
	check(FileAccess.get_file_as_string(PATH) == first, "only once a visit: after that the file is the newer one")
	SaveFile.stand_in[SaveFile._key(PATH)] = "[run\nstep="
	check(visit() == 1, "a copy that can't be read is left alone")
	SaveFile.stand_in.clear()
	check(visit() == 1, "with no copy the file stands")

	# The two games' own saves go through it.
	State.save_path = PATH
	var st := State.new(State.fresh("vig", "normal"))
	st.data.cash = 77
	check(st.save(), "the campaign saves")
	DirAccess.remove_absolute(PATH)
	SaveFile._recovered.clear()
	check(State.load_run().get("cash", 0) == 77, "and comes back from the copy")
	State.erase()
	SaveFile._recovered.clear()
	check(State.load_run().is_empty(), "erased is erased, copy and all")
	Episode.save_path = PATH
	var cfg := ConfigFile.new()
	var stats := Episode.fresh_stats()
	stats.lunch = 2
	cfg.set_value("run", "chapter", "patty")
	cfg.set_value("run", "stats", stats)
	SaveFile.write(cfg, PATH)
	DirAccess.remove_absolute(PATH)
	SaveFile._recovered.clear()
	var ep = Episode.new()
	ep._load()
	check(ep.chapter == "patty" and int(ep.stats.lunch) == 2, "the opening comes back at the third tap")
	ep.free()
	DirAccess.remove_absolute(PATH)
	print("BROWSER SAVE PASS" if fails == 0 else "BROWSER SAVE FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
