extends RefCounted
## Writing a save so that a run is never lost to it. The new file goes beside the old one, is read back, and only
## then takes its place. A full disk can cut a file short and still call it saved, so nothing but the bytes
## themselves counts. Used by the opening (episode/episode.gd) and the campaign (campaign/state.gd).
## In a browser the file reaches the disk late, so web_save.gd keeps a second copy; both games read through read().
const WebSave = preload("res://web_save.gd")

static func write(cfg: ConfigFile, path: String) -> bool:
	if WebSave.on() and not WebSave.stamp(cfg, path):
		return false
	var beside := path + ".new"
	var want := cfg.encode_to_text().to_utf8_buffer()
	var f := FileAccess.open(beside, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(want)
	f.close()
	if not whole(beside, want) or DirAccess.rename_absolute(beside, path) != OK:
		return false
	if WebSave.on():
		WebSave.put(path, want.get_string_from_utf8())
	return true

static func whole(path: String, want: PackedByteArray) -> bool:
	return FileAccess.get_file_as_bytes(path) == want

## The save, or null if there is none that can be read. `sound` says how much of this kind of run a ConfigFile holds
## (web_save.gd, newest()): only a browser asks it, where there are two copies to choose from. `going_on` is off for a look at a save the game won't
## play on from.
static func read(path: String, sound: Callable, going_on := true) -> ConfigFile:
	var cfg := ConfigFile.new()
	var file := cfg if cfg.load(path) == OK else null
	return WebSave.newest(path, file, sound, going_on) if WebSave.on() else file

## True when the save is gone. In a browser it may have to stay (web_save.gd); then the file does too.
static func erase(path: String) -> bool:
	if WebSave.on() and not WebSave.erase(path):
		return false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return not FileAccess.file_exists(path)

## Moves a save nobody can read out of the way of a new one. True when the way is clear.
static func set_aside(path: String) -> bool:
	return DirAccess.rename_absolute(path, path + ".unreadable") == OK
