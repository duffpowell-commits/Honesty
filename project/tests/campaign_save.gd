extends SceneTree
## The campaign's save is never lost to a write that fails.
##   - A full disk cuts a file short and ConfigFile still says OK: the old save stays byte for byte, the screens say
##     the step isn't saved, and the next save with room carries it. (The part on a full disk runs as a process of its
##     own, stopped at 600 bytes a file with prlimit, so this needs Linux.)
##   - Save and quit asks before it leaves unsaved.
##   - Quitting after a lost practice fight goes nowhere else first: same arc, day and slot.
##   - A new campaign over a save that can't be read keeps the old file beside its own.
##   godot --headless --path . --script res://tests/campaign_save.gd
## Last line: CAMPAIGN SAVE PASS or CAMPAIGN SAVE FAIL.
const State = preload("res://campaign/state.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const SAVE := "user://campaign_save_test.cfg"
var fails := 0
var c: Node

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)

func _initialize() -> void:
	State.save_path = SAVE
	_run.call_deferred()

func _run() -> void:
	if "disk" in OS.get_cmdline_user_args():
		await disk()
	else:
		unreadable()
		var out := []
		var line := "trap '' XFSZ; exec '%s' --headless --path '%s' --script res://tests/campaign_save.gd -- disk" % [OS.get_executable_path(), ProjectSettings.globalize_path("res://")]
		var code := OS.execute("bash", ["-c", line], out, true)
		for l in str(out[0]).split("\n"):
			if l.begins_with("PASS") or l.begins_with("FAIL") or "SCRIPT ERROR" in l:
				print(l)
		check(code == 0 and "CAMPAIGN SAVE PASS" in out[0] and not "SCRIPT ERROR" in out[0], "all of that on a full disk")
	clean()
	print("CAMPAIGN SAVE PASS" if fails == 0 else "CAMPAIGN SAVE FAIL")
	quit(0 if fails == 0 else 1)

func clean() -> void:
	for end in ["", ".new", ".unreadable", ".cut"]:
		DirAccess.remove_absolute(SAVE + end)

func raw(end := "") -> PackedByteArray:
	return FileAccess.get_file_as_bytes(SAVE + end)

func limit(size: String) -> void:
	OS.execute("prlimit", ["--pid", str(OS.get_process_id()), "--fsize=%s:unlimited" % size])

func unreadable() -> void:
	clean()
	State.new(State.fresh("vig")).save()
	var cut := raw().slice(0, raw().size() / 2)
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_buffer(cut)
	f.close()
	check(State.load_run().is_empty(), "half a save can't be read (or this test tests nothing)")
	State.new(State.fresh("torque")).save()
	check(raw(".unreadable") == cut, "a new campaign keeps the unreadable save beside its own")
	check(State.load_run().get("lead", "") == "torque", "and saves itself")
	State.new(State.fresh("claude")).save()
	check(raw(".unreadable") == cut and State.load_run().get("lead", "") == "claude", "and the next save leaves the kept one alone")

## A button with these words on it, or on a label of its own.
func says(b: Button, id_words: String) -> bool:
	return b.text.begins_with(id_words) or b.get_children().any(func(l): return l is Label and l.text.begins_with(id_words))

## Waits for a button and presses it.
func press(id_words: String) -> bool:
	for k in 600:
		await process_frame
		for b in c.screen.find_children("*", "Button", true, false):
			if not b.is_queued_for_deletion() and says(b, id_words):
				b.pressed.emit()
				await process_frame
				return true
	print("no button ", id_words)
	return false

func words() -> String:
	await process_frame
	await process_frame
	var out := PackedStringArray()
	for l in c.screen.find_children("*", "", true, false):
		if (l is Label or l is RichTextLabel) and not l.is_queued_for_deletion():
			out.append(l.text)
	return "\n".join(out)

func disk() -> void:
	clean()
	var st := State.new(State.fresh("vig"))
	st.start_arc(0)
	st.data.step = "field"
	st.save()
	change_scene_to_file("res://campaign/campaign.tscn")
	while current_scene == null:
		await process_frame
	c = current_scene
	await press("CONTINUE")
	await press("MENU")
	check(not "NOT SAVED" in await words(), "the menu has nothing to say")
	var whole := raw()
	limit("600")
	var cfg := ConfigFile.new()
	cfg.parse(whole.get_string_from_utf8())
	check(cfg.save(SAVE + ".cut") == OK and raw(".cut").size() == 600, "a full disk cuts a file short and calls it saved (or this test tests nothing)")
	c.state.data.cash = 777
	await press("Save and quit")
	check(raw() == whole, "on a full disk the old save stays whole")
	check(c.is_inside_tree() and current_scene == c and "NOT SAVED" in await words(), "Save and quit asks first")
	await press("Keep playing")
	await press("MENU")
	check("NOT SAVED" in await words(), "the menu says so")
	await press("Back")
	limit("unlimited")
	await press("MENU")
	await press("Save and quit")
	check(State.load_run().get("cash", 0) == 777, "with room again, Save and quit saves it")
	for k in 30:
		await process_frame
	check(not is_instance_valid(c), "and leaves")
	await practice()
	await complete()

func start(st: State) -> void:
	st.save()
	change_scene_to_file("res://campaign/campaign.tscn")
	for k in 3:
		await process_frame
	while current_scene == null:
		await process_frame
	c = current_scene
	await press("CONTINUE")

func at() -> String:
	var d := State.load_run()
	return "%s, arc %s, day %s, slot %s" % [d.get("step"), d.get("arc"), d.get("day"), d.get("slot")]

func practice() -> void:
	clean()
	var st := State.new(State.fresh("vig"))
	st.start_arc(0)
	st.data.step = "days"
	st.start_days()
	st.data.slot = 1
	check(st.can_do("spar"), "it is evening, and there is practice (or this test tests nothing)")
	await start(st)
	var was := at()
	for k in 40:                   # past the story, to the day's menu
		if c.screen.find_children("*", "Button", true, false).any(func(b): return says(b, "NIGHT SHIFT")):
			break
		c.skipping = true
		c.tapped.emit("skip")
		for f in 3:
			await process_frame
	await press("NIGHT SHIFT")
	var view: Node = null
	while view == null:
		await process_frame
		for v in c.screen.get_children():
			if v.get_script() == BattleView:
				view = v
	while view.core.phase != "input":
		await process_frame
	view.core.phase = "lost"
	for k in 300:
		await process_frame
		if not is_instance_valid(view):
			break
		view.chosen.emit({"kind": "guard"})
	await press("Save and quit")
	for k in 30:
		await process_frame
	check(not is_instance_valid(c) and at() == was, "quitting after a lost practice fight leaves you at %s (now %s)" % [was, at()])

func complete() -> void:
	clean()
	var st := State.new(State.fresh("vig"))
	st.start_arc(4)
	st.data.step = "done"
	await start(st)
	await words()
	limit("600")
	c.state.data.cash = 555
	await press("Title screen")
	check("NOT SAVED" in await words() and is_instance_valid(c), "after the credits, the title screen asks first too")
	await press("Keep playing")
	limit("unlimited")
	await press("Title screen")
	for k in 30:
		await process_frame
	check(not is_instance_valid(c) and State.load_run().get("cash", 0) == 555, "and saves when it can")
