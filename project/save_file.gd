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
	return whole(beside, want) and DirAccess.rename_absolute(beside, path) == OK

static func whole(path: String, want: PackedByteArray) -> bool:
	return FileAccess.get_file_as_bytes(path) == want

## Moves a save nobody can read out of the way of a new one. True when the way is clear.
static func set_aside(path: String) -> bool:
	return DirAccess.rename_absolute(path, path + ".unreadable") == OK
