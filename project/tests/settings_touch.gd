extends SceneTree
## godot --headless --path project --script res://tests/settings_touch.gd
## Use separate touch frames so the old controls are freed before release.

const Hud = preload("res://episode/hud.gd")
var hud: Hud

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

func _run() -> void:
	var failed := false
	for viewport in [Vector2i(390, 844), Vector2i(844, 390)]:
		root.size = viewport
		hud = Hud.new()
		root.add_child(hud)
		await process_frame
		var menu := _center("menu")
		_touch(menu, true)
		await process_frame
		_touch(menu, false)
		await process_frame
		var settings := _center("tab:Settings")
		if not settings.is_finite():
			push_error("Settings tab missing after Menu tap at %s" % viewport)
			quit(1)
			return
		_touch(settings, true)
		await process_frame
		hud.line("Vig: Test") # Dialogue refreshes the HUD while the finger is down.
		await process_frame
		if _center("set:sound").is_finite():
			push_error("Settings opened before release at %s" % viewport)
			failed = true
		_touch(settings, false)
		await process_frame
		if not _center("set:sound").is_finite():
			push_error("Settings tap lost across redraw at %s" % viewport)
			failed = true
		hud.queue_free()
		await process_frame
	if not failed:
		print("SETTINGS TOUCH PASS")
	quit(1 if failed else 0)
