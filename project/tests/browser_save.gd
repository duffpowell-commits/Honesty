extends SceneTree
## The browser's second copy of a save (web_save.gd), with a stand-in for the browser. (Vig and Codex, Dec 23.)
##   - A tab closed right after a step keeps it, and the newer of the two copies always wins.
##   - A copy that holds no run, or is older, never replaces a good save.
##   - A browser that refuses the copy: the game goes on saving, and says it is slow.
##   - Two tabs: the one that has fallen behind stops writing and says so; what the other saved stays.
##   - A phone writes its file as before, with nothing of this in it.
##   godot --headless --path . --script res://tests/browser_save.gd
## Last line: BROWSER SAVE PASS or BROWSER SAVE FAIL. (tools/web_close_check.mjs does the same to a real browser.)
const SaveFile = preload("res://save_file.gd")
const WebSave = preload("res://web_save.gd")
const State = preload("res://campaign/state.gd")
const Episode = preload("res://episode/episode.gd")
const Hud = preload("res://episode/hud.gd")
const PATH := "user://browser_save_test.cfg"
var fails := 0

class Browser extends RefCounted:
	var items := {}
	var full := false
	var off := false
	var told := 0
	func take(key: String) -> String:
		return "" if off else items.get(key, "")
	func put(key: String, text: String) -> bool:
		if full or off:
			return false
		items[key] = text
		return true
	func moved() -> void:
		told += 1

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)

func sound(cfg: ConfigFile) -> bool:
	return cfg.get_value("run", "step", null) is int

func step(n: int) -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "step", n)
	cfg.set_value("run", "words", "It’s “three lines”\nand a \\ and a </script>")
	return cfg

## A page opened anew: nothing remembered. What it goes on from, or -1.
func visit() -> int:
	fresh_page()
	var cfg := SaveFile.read(PATH, sound)
	return cfg.get_value("run", "step", -1) if cfg != null else -1

func fresh_page() -> void:
	WebSave.seen.clear()
	WebSave.thin = false
	WebSave.behind = false

func file() -> String:
	return FileAccess.get_file_as_string(PATH)

func put_file(text: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)

func clear(b: Browser) -> void:
	b.items.clear()
	b.full = false
	b.off = false
	b.told = 0
	DirAccess.remove_absolute(PATH)
	fresh_page()

func _initialize() -> void:
	DirAccess.remove_absolute(PATH)
	check(SaveFile.write(step(1), PATH) and file() == step(1).encode_to_text(), "a phone writes its file, with nothing added")
	check(visit() == 1, "and reads it")
	put_file("[run\nstep=")
	check(visit() == -1, "and has no other copy")

	var b := Browser.new()
	WebSave.stand_in = b
	closing(b)
	choosing(b)
	refusing(b)
	two_tabs(b)
	games(b)
	WebSave.stand_in = null
	DirAccess.remove_absolute(PATH)
	print("BROWSER SAVE PASS" if fails == 0 else "BROWSER SAVE FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)

func closing(b: Browser) -> void:
	clear(b)
	check(SaveFile.write(step(1), PATH), "in a browser it saves")
	var first := file()
	check(SaveFile.write(step(2), PATH), "and saves again")
	put_file(first)
	check(visit() == 2, "closed before the file was stored: the last step comes back")
	check(SaveFile.read(PATH, sound).get_value("run", "words") == step(2).get_value("run", "words"), "letter for letter")
	check(file() == first, "and reading it changed nothing on the disk")
	DirAccess.remove_absolute(PATH)
	check(visit() == 2, "closed before the first file was ever stored: it comes back too")
	put_file(first.left(9))
	check(visit() == 2, "over a file cut short as well")

func choosing(b: Browser) -> void:
	clear(b)
	for n in [1, 2, 3]:
		SaveFile.write(step(n), PATH)
	var newest := file()
	var key: String = b.items.keys()[0]
	clear(b)
	SaveFile.write(step(1), PATH)
	put_file(newest)
	check(visit() == 3, "a file newer than the copy stands")
	b.items[key] = "[run\nstep="
	check(visit() == 3, "a copy that can't be read is left alone")
	var other := ConfigFile.new()
	other.set_value("something", "else", 1)
	other.set_value("save", "rev", 99)
	b.items[key] = other.encode_to_text()
	check(visit() == 3, "a newer copy that holds no run never replaces one that does")
	other.set_value("save", "rev", "ninety")
	b.items[key] = other.encode_to_text()
	check(visit() == 3, "nor one whose number isn't a number")
	put_file(other.encode_to_text())
	b.items[key] = newest
	check(visit() == 3, "and a file that holds no run gives way to a copy that does")
	b.items.clear()
	put_file(step(8).encode_to_text())
	check(visit() == 8, "a save from before there were copies is read as it is")
	check(SaveFile.write(step(9), PATH) and visit() == 9, "and saved over")

func refusing(b: Browser) -> void:
	for how in ["full", "off"]:
		clear(b)
		SaveFile.write(step(1), PATH)
		check(not WebSave.thin, "%s: at first the copy is taken" % how)
		b.set(how, true)
		check(SaveFile.write(step(2), PATH) and WebSave.thin, "%s: then refused; the file is still written, and it says it's slow" % how)
		SaveFile.write(step(3), PATH)
		b.off = false
		check(visit() == 3, "%s: the older copy left behind doesn't come back over the file" % how)
		b.full = false
		SaveFile.write(step(4), PATH)
		check(not WebSave.thin and b.told == 0 and visit() == 4, "%s: once it's taken again, all is well" % how)

func two_tabs(b: Browser) -> void:
	clear(b)
	SaveFile.write(step(1), PATH)
	visit()                                      # tab A opens on step 1
	var a_file := file()                         # each tab has a file system of its own
	var a_seen := WebSave.seen.duplicate()
	visit()                                      # tab B too, and plays on
	SaveFile.write(step(2), PATH)
	SaveFile.write(step(3), PATH)
	var b_file := file()
	var kept := b.items.duplicate()
	put_file(a_file)                             # back in tab A
	WebSave.seen = a_seen
	SaveFile.read(PATH, sound, false)            # it looks at the save, to change a switch
	check(not SaveFile.write(step(7), PATH), "two tabs: the one behind doesn't write")
	check(b.told == 1 and b.items == kept and file() == a_file, "it says so, and the other's save is as it was")
	check(not SaveFile.write(step(7), PATH) and b.told == 1, "once, and it stays stopped")
	check(visit() == 3, "loaded again, it has the other tab's save")
	check(SaveFile.write(step(4), PATH) and b.told == 1, "and plays on from there")
	put_file(b_file)                             # and now tab B is the one behind
	WebSave.seen = {PATH: 3}
	check(not SaveFile.write(step(5), PATH) and b.told == 2 and visit() == 4, "and the other way round")
	clear(b)
	WebSave.seen = {PATH: 0}
	SaveFile.write(step(1), PATH)
	WebSave.seen = {PATH: 0}
	check(not SaveFile.write(step(2), PATH) and b.told == 1, "two tabs that both begin a new game: the second to save is told")

## The opening's and the campaign's own saves.
func games(b: Browser) -> void:
	clear(b)
	State.save_path = PATH
	var st := State.new(State.fresh("vig", "normal"))
	st.data.cash = 77
	check(st.save(), "the campaign saves")
	var late := file()
	st.data.cash = 88
	check(st.save(), "twice")
	put_file(late)
	fresh_page()
	check(State.load_run().get("cash", 0) == 88, "and comes back from the newer copy")
	b.full = true
	st.save()
	check(State.slow_to_keep() and not State.unsaved, "its menu can say the browser is slow")
	b.full = false
	st = State.new(State.load_run())
	State.erase()
	check(not FileAccess.file_exists(PATH), "erased")
	put_file(late)
	fresh_page()
	check(State.load_run().is_empty(), "and an older file that comes up late doesn't bring it back")
	check(State.new(State.fresh("torque", "normal")).save() and State.load_run().get("lead", "") == "torque", "a new campaign starts over it")
	var a_seen := WebSave.seen.duplicate()
	fresh_page()
	st = State.new(State.load_run())
	st.data.cash = 5
	st.save()
	WebSave.seen = a_seen
	check(not State.new(State.fresh("vig", "normal")).save() and State.unsaved and b.told == 1, "a campaign open in two tabs: the one behind doesn't save over it")
	fresh_page()
	check(State.load_run().cash == 5, "and the other's run is there")

	clear(b)
	Episode.save_path = PATH
	var ep = Episode.new()
	ep.chapter = "patty"
	ep.stats = Episode.fresh_stats()
	ep._save(false)
	late = file()
	ep.stats.lunch = 2
	ep._save(false)
	put_file(late)
	fresh_page()
	var back = Episode.new()
	back._load()
	check(back.chapter == "patty" and int(back.stats.lunch) == 2, "the opening comes back at the third tap")
	var behind_file := file()
	var behind_seen := WebSave.seen.duplicate()
	back.stats.lunch = 0
	back.chapter = "green"
	back._save(false)                            # another tab, further on
	put_file(behind_file)
	WebSave.seen = behind_seen
	ep.prefs.sound = false
	check(not ep._save_prefs() and b.told == 1, "a switch pressed in a tab that's behind doesn't write either")
	ep._save(false)
	check(ep.owed != null, "nor does its next turn")
	fresh_page()
	var again = Episode.new()
	again._load()
	check(again.chapter == "green", "and the run further on is the one that's kept")
	for e in [ep, back, again]:
		e.free()
