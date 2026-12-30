extends SceneTree
const Campaign = preload("res://campaign/campaign.gd")
const View = preload("res://campaign/battle_view.gd")
const Arena = preload("res://campaign/arena.gd")
const Core = preload("res://campaign/battle_core.gd")

class LeadProbe extends Campaign:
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
	var lead := LeadProbe.new()
	root.add_child(lead)
	for canvas in [Vector2(900, 500), Vector2(1082, 500), Vector2(540, 960)]:
		lead.screen.size = canvas
		lead._draw_lead(false)
		await process_frame
		await process_frame
		var cards := 0
		for card in lead.screen.get_children():
			if not card is Button:
				continue
			cards += 1
			var style: StyleBox = card.get_theme_stylebox("normal")
			var safe_x: float = absf(style.skew.x) * card.size.y / 2.0 + 6.0
			var labels: Array[Node] = card.find_children("*", "Label", true, false)
			var ok := labels.size() == (4 if canvas.x > canvas.y else 3)
			var previous_bottom := 0.0
			for label in labels:
				var at: Vector2 = label.global_position - card.global_position
				var bottom: float = at.y + label.get_combined_minimum_size().y
				var right: float = at.x + label.size.x
				var fits: bool = at.x >= safe_x and right <= card.size.x - safe_x
				fits = fits and bottom <= card.size.y - 6.0 and at.y >= previous_bottom - 0.05
				if not fits:
					print("  ", label.text, " at ", at, " right/bottom ", Vector2(right, bottom),
						" prior bottom ", previous_bottom, " margins ", safe_x, " card ", card.size)
				ok = ok and fits
				previous_bottom = bottom
			check(ok, "%s card %d keeps text in its slanted margins" % [canvas, cards])
		check(cards == 5, "all five lead cards remain selectable at %s" % canvas)
	lead.dialogue_skip_text = "TO CHOICE"
	lead._draw_say("blitzo", "A line before the choice.", false)
	await process_frame
	var choice_button: Button
	for node in lead.screen.get_children():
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
	lead.free()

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
