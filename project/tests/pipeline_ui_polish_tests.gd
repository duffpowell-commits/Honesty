extends SceneTree
const Campaign = preload("res://campaign/campaign.gd")
const View = preload("res://campaign/battle_view.gd")
const Arena = preload("res://campaign/arena.gd")
const Core = preload("res://campaign/battle_core.gd")

class ScreenProbe extends Campaign:
	func _ready() -> void:
		add_child(layer)
		layer.add_child(screen)
		add_child(music)

class ArenaProbe extends Arena:
	func _ready() -> void:
		add_child(cam)
		add_child(deco)
		add_child(fx)

	func face(_key: String, _point: Vector3, _time := 0.18, _keep := false) -> void:
		pass

	func hem_in(_point = null, _but := "") -> void:
		pass

	func lunge(_key: String, _target_key: String, _kind := "melee", _move := "attack", _late := 0.0) -> float:
		return 0.0

	func shot_foe(_key: String, _time := 0.5, _by := "") -> void:
		pass

	func shot_strike(_key: String, _target_key: String, _time := 0.3, _move := "attack") -> void:
		pass

	func busy_for(_key: String) -> float:
		return 0.0

class HitProbe extends View:
	var at_feedback: Array[String] = []

	func _wait(_time: float) -> void:
		pass

	func _result(_hit: Dictionary, _by := "") -> void:
		at_feedback.clear()
		for panel in over.get_children():
			if panel.visible:
				for label in panel.get_children():
					if label is Label:
						at_feedback.append(label.text)

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, details: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + details)
	if not ok:
		failures += 1

func _run() -> void:
	var probe := ScreenProbe.new()
	root.add_child(probe)
	probe.screen.size = Vector2(540, 960)
	probe.dialogue_skip_text = "TO CHOICE"
	probe._draw_say("blitzo", "A line before the choice.", false)
	await process_frame
	var choice_button: Button
	for node in probe.screen.get_children():
		if node is Button and node.text == "TO CHOICE":
			choice_button = node
	var label_fits := false
	if is_instance_valid(choice_button):
		var font := choice_button.get_theme_font("font")
		var px := choice_button.get_theme_font_size("font_size")
		var width := font.get_string_size(choice_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var style := choice_button.get_theme_stylebox("normal")
		label_fits = width <= choice_button.size.x - style.get_minimum_size().x
	check(label_fits, "the TO CHOICE caption fits within the dialogue button")
	probe.free()

	var view := HitProbe.new()
	view.auto = true
	view.core = Core.new()
	view.core.units = [{"side": 0, "name": "Claude"}, {"side": 1}]
	view.keys = {0: "fox", 1: "foe"}
	view.arena = ArenaProbe.new()
	view.arena.actors = {"fox": {"home": Vector3.ZERO}, "foe": {"home": Vector3.ONE}}
	view.add_child(view.arena)
	root.add_child(view)
	view._banner("Existing notice", Color.WHITE)
	var action := {"who": 0, "name": "Test move", "kind": "attack"}
	await view._act(action, [action, {"t": "hit", "dst": 1, "down": true}], 0)
	check("Test move" not in view.at_feedback and "Existing notice" in view.at_feedback,
		"the action banner is hidden before knockdown feedback and unrelated banners stay")
	action.name = "Non-down move"
	await view._act(action, [action, {"t": "hit", "dst": 1, "down": false}], 0)
	check("Non-down move" in view.at_feedback, "a regular hit keeps its action banner")
	view.free()
	print("PIPELINE UI POLISH PASS" if failures == 0 else "PIPELINE UI POLISH FAIL")
	quit(0 if failures == 0 else 1)
