extends SceneTree

const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
const SAVE_PATH := "user://pipeline_event_resume_test.cfg"
const PAIR := "blitzo|torque"
const LIMIT_MS := 20000

var game: Node
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + message)
	if not ok:
		failures += 1

func first_button(names: Array) -> Button:
	var deadline := Time.get_ticks_msec() + LIMIT_MS
	while Time.get_ticks_msec() < deadline and is_instance_valid(game):
		for button in game.screen.find_children("*", "Button", true, false):
			if button.text in names and button.is_visible_in_tree() and not button.is_queued_for_deletion():
				return button
		await process_frame
	return null

func press(text: String) -> bool:
	var button := await first_button([text])
	if button == null:
		check(false, "saw the button " + text)
		return false
	button.pressed.emit()
	await process_frame
	return true

func reopen() -> bool:
	var previous := game
	change_scene_to_file("res://campaign/campaign.tscn")
	var deadline := Time.get_ticks_msec() + LIMIT_MS
	while Time.get_ticks_msec() < deadline:
		if current_scene != null and current_scene != previous and current_scene.get("arena") != null:
			game = current_scene
			game.prefs.sound = false
			return await press("CONTINUE")
		await process_frame
	check(false, "the campaign opened")
	return false

func _run() -> void:
	State.save_path = SAVE_PATH
	Campaign.autoplay = false
	Engine.time_scale = 8.0
	await interrupt_at("reward")
	await interrupt_at("dialogue")
	State.erase()
	Engine.time_scale = 1.0
	print("PIPELINE EVENT RESUME PASS" if failures == 0 else "PIPELINE EVENT RESUME FAIL")
	quit(0 if failures == 0 else 1)

func interrupt_at(stage: String) -> void:
	State.erase()
	var state := State.new(State.fresh("vig", "normal"))
	state.start_arc(0)
	state.data.step = "field"
	state.data.bonds[PAIR] = 1
	for room in state.data.field.map.nodes:
		if state.pipeline_event_index(room) == 0:
			state.move_to(room.id)
			break
	check(state.save(), stage + ": setup saved before choosing")
	if not await reopen() or not await press("Read it with Torque"):
		return
	var boundary := await first_button(["Keep going"])
	if boundary == null:
		check(false, stage + ": reached the reward card")
		return
	if stage == "dialogue":
		boundary.pressed.emit()
		var line := await first_button(["TO CHOICE", "MENU"])
		if line == null or line.text != "TO CHOICE":
			check(false, stage + ": reached the earned scene before closing")
			return
	var before_close := State.new(State.load_run())
	check(before_close.data.get("bonds", {}).get(PAIR) == 2, stage + ": reward saved before closing")
	check(before_close.pending_pipeline_bond().get("rank", -1) == 1, stage + ": earned rank remains pending on disk")
	if not await reopen():
		return
	var resumed := await first_button(["TO CHOICE", "MENU"])
	var resumed_scene := resumed != null and resumed.text == "TO CHOICE"
	check(resumed_scene, stage + ": Continue opens the earned scene before the map")
	check(State.load_run().get("bonds", {}).get(PAIR) == 2, stage + ": reopening does not pay again")
	if not resumed_scene:
		return
	resumed.pressed.emit()
	if not await press("Read it together") or not await press("SKIP"):
		return
	var map := await first_button(["MENU"])
	check(map != null, stage + ": scene completion returns to the map")
	var after_scene := State.load_run()
	check(after_scene.get("bonds", {}).get(PAIR) == 2, stage + ": completing the scene does not change paid points")
	check(not after_scene.get("field", {}).has("pipeline_bond"), stage + ": completion clears the saved pending scene")
	if not await reopen():
		return
	var completed := await first_button(["TO CHOICE", "MENU"])
	check(completed != null and completed.text == "MENU", stage + ": a completed scene does not present again")
	check(State.load_run().get("bonds", {}).get(PAIR) == 2, stage + ": final Continue retains one reward")
