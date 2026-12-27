extends SceneTree

const State = preload("res://campaign/state.gd")
const Campaign = preload("res://campaign/campaign.gd")
const Story = preload("res://campaign/story.gd")
const TEST_SAVE := "user://pipeline_slice_test.cfg"

class DoorProbe extends Campaign:
	var choice := "check"
	var prompts := 0
	var warnings := 0
	var opening_phase := ""
	var last_opening := ""

	func card(_title: String, _body: String, _buttons: Array, _auto_pick := "", _tone := Color.WHITE, _choice_font_size := 0) -> String:
		prompts += 1
		return choice

	func story(_steps: Array) -> void:
		warnings += 1

	func fight(foes: Array, seed: int, ambush: bool, _kind: String, teach := false, opening := "") -> bool:
		last_opening = opening
		opening_phase = state.new_battle(foes, seed, ambush, teach, opening).phase
		return true

class BondProbe extends DoorProbe:
	var spoken := 0
	var skip_at := 1
	var captions: Array[String] = []

	func _ready() -> void:
		pass

	func _stage_cast(_cast, _foes) -> void:
		pass

	func _say(_who: String, _words: String) -> void:
		captions.append(dialogue_skip_text)
		spoken += 1
		skipping = spoken == skip_at

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, description: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + description)
	if not ok:
		failures += 1

func _run() -> void:
	var previous_save := State.save_path
	State.save_path = TEST_SAVE
	var probe := DoorProbe.new()
	probe.add_child(probe.layer)
	probe.layer.add_child(probe.screen)
	probe.add_child(probe.music)
	probe.state = State.new(State.fresh("vig"))
	var state := probe.state
	state.data.step = "field"
	state.start_arc(0)
	check(state.data.field.map.nodes.filter(state.pipeline_false_green).is_empty(), "Pipeline floor one keeps its normal rooms")
	state.next_floor()
	var rooms: Array = state.data.field.map.nodes.filter(state.pipeline_false_green)
	check(rooms.size() == 1, "Pipeline floor two has exactly one false green light")
	if rooms.size() == 1:
		var room: Dictionary = rooms[0]
		check(room.id in state.next_nodes(), "the marked room is reachable from the floor entry")
		state.move_to(room.id)
		await probe.resolve(room)
		check(probe.prompts == 1 and probe.warnings == 1 and probe.last_opening == "crew_first" and probe.opening_phase == "input", "checking warns the crew and gives it the opening")
		probe.choice = "enter"
		await probe.resolve(room)
		check(probe.prompts == 2 and probe.warnings == 1 and probe.last_opening == "enemies_first" and probe.opening_phase == "enemy", "rushing gives the enemies the opening")
		state.data.stats.play = 3661.9
		state.mark_won({"xp": 0, "cash": 0})
		check(state.save(), "the normal campaign save accepts the won room")
		probe.state = State.new(State.load_run())
		check(probe.state.play_time_label() == "1:01:01", "the visible play time survives a save reload")
		await probe.resolve(probe.state.here())
		check(probe.prompts == 2 and probe.last_opening.is_empty(), "a won room resumes without a second prompt or ambush")
	state.start_arc(1)
	state.next_floor()
	check(state.data.field.map.nodes.filter(state.pipeline_false_green).is_empty(), "Archive floor two keeps its normal rooms")
	probe.free()
	var bond := BondProbe.new()
	bond.add_child(bond.layer)
	bond.layer.add_child(bond.screen)
	bond.add_child(bond.music)
	root.add_child(bond)
	bond.choice = "read"
	await bond.bond_scene("blitzo", "torque", 1)
	check(bond.prompts == 1 and bond.spoken == 1 + Story.BLITZO_TORQUE_FIRST_REPLY["read"].size(), "skipping the setup reaches the unanswered choice and plays its reply")
	check(bond.captions == ["TO CHOICE", "SKIP", "SKIP"], "the setup and reply announce the scoped skip behavior")
	bond.spoken = 0
	bond.prompts = 0
	bond.skip_at = Story.BONDS["blitzo|torque"][0].size() + 1
	await bond.bond_scene("blitzo", "torque", 1)
	check(bond.spoken == bond.skip_at and bond.prompts == 1, "skipping the reply ends the scene after the chosen reply's first line")
	bond.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	State.save_path = previous_save
	print("PIPELINE SLICE PASS" if failures == 0 else "PIPELINE SLICE FAIL")
	quit(0 if failures == 0 else 1)
