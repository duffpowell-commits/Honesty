extends RefCounted
## A second copy of each save, in the browser's own localStorage. Only the browser build uses it.
##
## There, a file in user:// is only in memory: Godot copies it to IndexedDB later, over several of the game's frames
## (1.3 to 2.2 s after the tap at 8 frames a second), and a tab closed in between loses a step the player has already
## seen happen (Vig, Dec 23). localStorage has it before put() returns. A browser killed on the spot hasn't put that on the
## disk yet either, so the page (web/shell.html, keep()) has a third, there within a frame or two, and gives it back.
##
## Every save written in a browser carries a revision, one more than the last this tab read or wrote. That says which of
## the two copies is newer when a run is read back, and shows when another tab has saved since: then this one has
## fallen behind, and it stops writing, says so, and loads again from the other's save.

const SECTION := "save"

static var stand_in = null      # tests: an object with take(key) -> String, put(key, text) -> bool and moved()
static var seen := {}           # path -> the revision this tab last read or wrote
static var thin := false        # the browser wouldn't take the last copy, so only the slow one has it
static var behind := false      # another tab has saved since: nothing more is written from here

static func on() -> bool:
	return stand_in != null or OS.has_feature("web")

static func revision(cfg: ConfigFile) -> int:
	var n = cfg.get_value(SECTION, "rev", 0) if cfg != null else 0
	return maxi(0, n) if n is int else 0

## The copy as it is now. Null if there is none, or it can't be read.
static func copy(path: String) -> ConfigFile:
	var text := _take("save:" + path)
	var cfg := ConfigFile.new()
	return cfg if text != "" and cfg.parse(text) == OK else null

## The save was erased, and this says when: an older file may still come up out of IndexedDB.
static func is_gone(cfg: ConfigFile) -> bool:
	return cfg != null and cfg.get_value(SECTION, "gone", false) is bool and cfg.get_value(SECTION, "gone", false)

## Which of the file and the copy a new visit goes on from. `sound` says what a ConfigFile holds: a whole run of this
## kind (2, or true), only the switches (1), or nothing to go on from (0). More always wins over less, however new. Nothing is moved or written here.
## `going_on` is a visit that will play on from what it gets, and so has seen that revision; a mere look has not.
static func newest(path: String, file: ConfigFile, sound: Callable, going_on: bool) -> ConfigFile:
	var held := copy(path)
	var file_rev := revision(file)
	var held_rev := revision(held)
	if going_on:
		seen[path] = maxi(file_rev, held_rev)
	if is_gone(held):
		return null if held_rev > file_rev else file
	var held_worth := int(sound.call(held)) if held != null else 0
	if held_worth == 0:
		return file
	var file_worth := int(sound.call(file)) if file != null else 0
	return held if held_worth > file_worth or (held_worth == file_worth and held_rev > file_rev) else file

## Numbers a save about to be written. False if another tab has saved since this one last looked.
static func stamp(cfg: ConfigFile, path: String) -> bool:
	if behind:
		return false
	var there := revision(copy(path))
	if not seen.has(path):
		seen[path] = there
	if there > seen[path]:
		behind = true
		_moved()
		return false
	cfg.set_value(SECTION, "rev", seen[path] + 1)
	return true

## The numbered save, once its file is written.
static func put(path: String, text: String) -> void:
	seen[path] = seen.get(path, 0) + 1
	thin = not _put("save:" + path, text)

## Marks the save as erased, over its copy. That mark is what keeps an older file, still on its way out of IndexedDB, from
## bringing the run back, so without it nothing is erased. False, with the copy as it was, if another tab has gone on
## with the save, or the browser won't take the mark (it's smaller than the copy, so a full one does).
static func erase(path: String) -> bool:
	var cfg := ConfigFile.new()
	if not stamp(cfg, path):
		return false
	cfg.set_value(SECTION, "gone", true)
	if not _put("save:" + path, cfg.encode_to_text()) or not is_gone(copy(path)):
		return false
	seen[path] = revision(cfg)
	return true

# ---------------------------------------------------------------- the browser

static func _take(key: String) -> String:
	var got = stand_in.take(key) if stand_in != null \
		else JavaScriptBridge.eval("(function(k){try{return localStorage.getItem(k)}catch(e){return null}})(%s)" % JSON.stringify(key), true)
	return got if got is String else ""

static func _put(key: String, text: String) -> bool:
	if stand_in != null:
		return stand_in.put(key, text)
	var got = JavaScriptBridge.eval("(function(k,v){try{localStorage.setItem(k,v);if(localStorage.getItem(k)!==v)return 0;if(window.keep)keep(k,v);return 1}catch(e){return 0}})(%s,%s)"
		% [JSON.stringify(key), JSON.stringify(text)], true)
	return int(got) == 1 if got is int or got is float else false

static func _moved() -> void:
	if stand_in != null:
		stand_in.moved()
		return
	JavaScriptBridge.eval("setTimeout(function(){alert(%s);location.reload()},0)"
		% JSON.stringify("This game is open in another tab, and that one has saved since. This tab will load that save now."), true)
