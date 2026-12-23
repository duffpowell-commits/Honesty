extends RefCounted
## Writing a save so that a run is never lost to it. The new file goes beside the old one, is read back, and only
## then takes its place. A full disk can cut a file short and still call it saved, so nothing but the bytes
## themselves counts. Used by the opening (episode/episode.gd) and the campaign (campaign/state.gd).

static func write(cfg: ConfigFile, path: String) -> bool:
	var beside := path + ".new"
	var want := cfg.encode_to_text().to_utf8_buffer()
	var f := FileAccess.open(beside, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(want)
	f.close()
	var kept := whole(beside, want) and DirAccess.rename_absolute(beside, path) == OK
	if kept:
		_copy(path, want.get_string_from_utf8())
	return kept

static func whole(path: String, want: PackedByteArray) -> bool:
	return FileAccess.get_file_as_bytes(path) == want

## Moves a save nobody can read out of the way of a new one. True when the way is clear.
static func set_aside(path: String) -> bool:
	return DirAccess.rename_absolute(path, path + ".unreadable") == OK

# ---------------------------------------------------------------- in a browser

## There, a file in user:// is only in memory: Godot copies it to the browser's storage later, over several of the
## game's frames (1.3 to 2.2 s after the tap at 8 frames a second), and a tab closed in between loses the step the
## player has already seen happen (Vig, Dec 23). So every save is put in localStorage as well, which is done before
## write() returns, and recover() puts that copy back in the file's place before anything reads it. The phone app
## writes a real file and never comes here.
static var stand_in = null       # tests: a Dictionary in place of the browser's own
static var _recovered := {}

static func _in_browser() -> bool:
	return stand_in != null or OS.has_feature("web")

static func _key(path: String) -> String:
	return "save:" + path

## If the browser won't take it (full, or storage is off), no copy is better than an old one: that would come back
## over the newer file.
static func _copy(path: String, text: String) -> void:
	if not _in_browser():
		return
	if stand_in != null:
		stand_in[_key(path)] = text
		return
	JavaScriptBridge.eval("(function(k,v){try{localStorage.setItem(k,v)}catch(e){try{localStorage.removeItem(k)}catch(f){}}})(%s,%s)"
		% [JSON.stringify(_key(path)), JSON.stringify(text)], true)

static func forget(path: String) -> void:
	if not _in_browser():
		return
	if stand_in != null:
		stand_in.erase(_key(path))
		return
	JavaScriptBridge.eval("try{localStorage.removeItem(%s)}catch(e){}" % JSON.stringify(_key(path)), true)

## Once for each file, before it's first read.
static func recover(path: String) -> void:
	if _recovered.has(path) or not _in_browser():
		return
	_recovered[path] = true
	var held = stand_in.get(_key(path)) if stand_in != null \
		else JavaScriptBridge.eval("(function(k){try{return localStorage.getItem(k)}catch(e){return null}})(%s)" % JSON.stringify(_key(path)), true)
	if not held is String or held == "" or ConfigFile.new().parse(held) != OK:
		return
	if whole(path, held.to_utf8_buffer()):
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_buffer(held.to_utf8_buffer())
