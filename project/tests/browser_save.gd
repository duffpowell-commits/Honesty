extends SceneTree
## The browser's second copy of a save (web_save.gd), with a stand-in for the browser. (Vig and Codex, Dec 23.)
##   - A tab closed right after a step keeps it, and the newer of the two copies always wins.
##   - A copy that holds no run, or is older, never replaces a good save.
##   - A browser that refuses the copy: the game goes on saving, and says it is slow.
##   - Two tabs: the one that has fallen behind stops writing and says so; what the other saved stays.
##   - An erase that's refused, or comes from a tab that's behind, leaves the run where it was.
##   - The opening only takes up a run it can go on from whole; switches set before the first New game are kept too.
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
	var room := -1              # how many letters it has room for; -1 is plenty
	var told := 0
	func take(key: String) -> String:
		return "" if off else items.get(key, "")
	func put(key: String, text: String) -> bool:
		var held := 0
		for k in items:
			held += (k + items[k]).length() if k != key else 0
		if full or off or (room >= 0 and held + (key + text).length() > room):
			return false
		items[key] = text
		return true
	func moved() -> void:
		told += 1

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)

func sound(cfg: ConfigFile) -> bool:
	return cfg.get_value("run", "step", "") is int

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
	b.room = -1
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
	erasing(b)
	games(b)
	opening(b)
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

## A longer save than step(1).
func ten() -> ConfigFile:
	var cfg := step(10)
	cfg.set_value("run", "more", "x".repeat(200))
	return cfg

func erasing(b: Browser) -> void:
	clear(b)
	SaveFile.write(step(1), PATH)
	var late := file()
	check(SaveFile.erase(PATH) and visit() == -1, "erase: the run is gone")
	put_file(late)
	check(visit() == -1, "erase: an older file that comes up late doesn't bring it back")
	clear(b)
	SaveFile.write(step(1), PATH)
	late = file()
	b.room = (b.items.keys()[0] + b.items.values()[0]).length()
	SaveFile.write(ten(), PATH)
	check(WebSave.thin and visit() == 10, "erase in a full browser: it has no room for a longer save (or this tests nothing)")
	check(SaveFile.erase(PATH) and visit() == -1, "erase in a full browser: the mark fits where the run was, and the run is gone")
	put_file(late)
	check(visit() == -1, "erase in a full browser: and a late file doesn't bring it back")
	for how in ["full", "off"]:
		clear(b)
		SaveFile.write(step(1), PATH)
		late = file()
		var had := b.items.duplicate()
		b.set(how, true)
		check(not SaveFile.erase(PATH) and file() == late and b.items == had, "erase refused (%s): it says so, and nothing is touched" % how)
		check(visit() == 1, "erase refused (%s): the run is whole" % how)
		b.set(how, false)
		check(visit() == 1 and SaveFile.write(step(2), PATH) and visit() == 2 and b.told == 0, "erase refused (%s): and it plays on when the browser is itself again" % how)
		check(SaveFile.erase(PATH) and visit() == -1, "erase refused (%s): and can be erased then" % how)
	clear(b)
	SaveFile.write(step(1), PATH)
	visit()
	late = file()
	var seen := WebSave.seen.duplicate()
	visit()
	SaveFile.write(step(2), PATH)                # another tab, further on
	var kept := b.items.duplicate()
	put_file(late)
	WebSave.seen = seen
	check(not SaveFile.erase(PATH) and file() == late and b.items == kept and b.told == 1, "erase from a tab that's behind: nothing is touched, and it's told")
	check(visit() == 2, "and the other tab's run is there")
	clear(b)

## What the opening takes up when the newer of its two saves isn't whole.
func opening(b: Browser) -> void:
	Episode.save_path = PATH
	var good := ConfigFile.new()
	var rules = preload("res://episode/rules.gd").new()
	rules.start("green")
	var stats: Dictionary = Episode.fresh_stats()
	stats.done = ["patty"]
	stats.turns = 7
	for kv in [["chapter", "green"], ["carry", 1], ["stats", stats], ["rules", rules.to_dict()]]:
		good.set_value("run", kv[0], kv[1])
	good.set_value("prefs", "sound", false)
	check(Episode.holds_run(good) == 2, "the opening: a save of its own is a whole run")
	var no_enc: Dictionary = rules.to_dict()
	no_enc.erase("enc")
	var hurt := {
		"no record": ["stats", null], "a record with no turns": ["stats", {"mistakes": 0, "done": []}],
		"a record with no wrong calls": ["stats", {"turns": 1, "done": []}], "turns in words": ["stats", {"turns": "one", "mistakes": 0, "done": []}],
		"no chapter": ["chapter", null], "a chapter there isn't": ["chapter", "lunchtime"], "no carry": ["carry", null],
		"no rules": ["rules", null], "half the rules": ["rules", {"enc": "green"}], "rules for nothing": ["rules", no_enc],
		"another incident's rules": ["chapter", "drift"]}
	for what in hurt:
		clear(b)
		SaveFile.write(good, PATH)
		var newer := ConfigFile.new()
		newer.parse(good.encode_to_text())
		newer.set_value("run", hurt[what][0], hurt[what][1])      # null takes the key out
		newer.set_value("save", "rev", 9)
		b.items[b.items.keys()[0]] = newer.encode_to_text()
		fresh_page()
		var ep = Episode.new()
		ep._load()
		check(ep.chapter == "green" and int(ep.stats.turns) == 7 and int(ep.carry) == 1 and not ep.saved_rules.is_empty(),
			"the opening: a newer copy with %s never replaces the whole run" % what)
		ep.free()
	clear(b)
	var early = Episode.new()
	early._load()
	early.prefs.sound = false
	check(early._save_prefs(), "the opening: a switch before the first New game is saved")
	DirAccess.remove_absolute(PATH)              # closed before the file was stored
	fresh_page()
	var back = Episode.new()
	back._load()
	check(back.prefs.sound == false and back.chapter == "opening" and not back.has_run() and not back.unreadable, "and comes back, with no run to continue")
	back.prefs.large = true
	check(back._save_prefs(), "and the next switch is saved too")
	fresh_page()
	var third = Episode.new()
	third._load()
	check(third.prefs.sound == false and third.prefs.large == true, "with the first one still set")
	clear(b)
	SaveFile.write(good, PATH)
	var only := ConfigFile.new()
	only.set_value("prefs", "sound", true)
	only.set_value("save", "rev", 9)
	b.items[b.items.keys()[0]] = only.encode_to_text()
	fresh_page()
	var fourth = Episode.new()
	fourth._load()
	check(fourth.chapter == "green", "but a newer copy with only switches never replaces a run")
	for e in [early, back, third, fourth]:
		e.free()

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
