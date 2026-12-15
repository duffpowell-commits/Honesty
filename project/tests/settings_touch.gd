extends SceneTree
## godot --headless --path project --script res://tests/settings_touch.gd
## Use separate touch frames so the old controls are freed before release.

const Hud = preload("res://episode/hud.gd")
var hud: Hud
var failed := false
var choices: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _center(key: String) -> Vector2:
	for b in hud.buttons():
		if b.key == key and not b.disabled:
			return root.get_final_transform() * b.rect.get_center()
	return Vector2.INF

func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error("%s at %s" % [message, root.size])
		failed = true

func _tap(key: String, refresh := true) -> void:
	var at := _center(key)
	_check(at.is_finite(), "Missing " + key)
	if not at.is_finite():
		return
	var before := [hud.phone, hud.tab, choices.size()]
	_touch(at, true)
	await process_frame
	if refresh:
		hud.line("Vig: Test") # Dialogue refreshes the HUD while the finger is down.
		await process_frame
	_check(before == [hud.phone, hud.tab, choices.size()], key + " fired before release")
	_touch(at, false)
	await process_frame

func _run() -> void:
	for viewport in [Vector2i(390, 844), Vector2i(844, 390)]:
		root.size = viewport
		hud = Hud.new()
		root.add_child(hud)
		choices.clear()
		hud.chose.connect(func(id: String): choices.append(id))
		await process_frame
		hud.show_card({"title": "Test", "buttons": [["go", "Go"]]})
		await process_frame
		await _tap("card:go")
		_check(choices == ["go"], "Expected one card action across redraw")
		choices.clear()
		var at := _center("card:go")
		if at.is_finite():
			_touch(at, true)
			await process_frame
			hud.show_card({"title": "Test", "buttons": [["other", "Other"]]})
			await process_frame
			_touch(at, false)
			await process_frame
			_check(choices.is_empty(), "A replaced card action received the release")
		hud.hide_card()
		await process_frame

		await _tap("menu")
		_check(hud.phone, "Menu tap lost across redraw")
		if not hud.phone: # Still exercise the tabs and X if Menu failed.
			await _tap("menu", false)
		var tabs := {"Team": 1, "Progress": 2, "Messages": 0, "Settings": 3}
		for title in tabs:
			await _tap("tab:" + title)
			_check(hud.phone and hud.tab == tabs[title], title + " tap lost across redraw")
		_check(_center("set:sound").is_finite(), "Missing Settings controls")
		await _tap("close")
		_check(not hud.phone, "X tap lost across redraw")
		hud.queue_free()
		await process_frame
	if not failed:
		print("SETTINGS TOUCH PASS")
	quit(1 if failed else 0)
