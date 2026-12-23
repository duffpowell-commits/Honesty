extends ColorRect

signal entered

func build(saved: bool, hint: String) -> void:
	color = Color("#201e22")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := VBoxContainer.new()
	middle.add_child(panel)
	panel.add_theme_constant_override("separation", 10)
	var preview := Label.new()
	preview.text = "TECHNICAL TITLE PREVIEW"
	preview.add_theme_font_size_override("font_size", 19)
	preview.modulate = Color("#e1bd79")
	panel.add_child(preview)
	var title := Label.new()
	title.text = "The Slop Wars"
	title.add_theme_font_override("font", preload("res://fonts/DejaVuSerif-Bold.ttf"))
	title.add_theme_font_size_override("font_size", 52)
	panel.add_child(title)
	var description := Label.new()
	description.text = hint
	description.add_theme_font_size_override("font_size", 23)
	panel.add_child(description)
	var choice := Button.new()
	choice.text = "Continue chapter" if saved else "Start chapter"
	choice.custom_minimum_size = Vector2(280, 74)
	choice.add_theme_font_size_override("font_size", 25)
	var card := StyleBoxFlat.new()
	card.bg_color = Color("#373435")
	card.border_color = Color("#deb164")
	card.border_width_left = 4
	card.set_corner_radius_all(12)
	card.corner_radius_top_left = 2
	choice.add_theme_stylebox_override("normal", card)
	panel.add_child(choice)
	choice.pressed.connect(func(): entered.emit(), CONNECT_ONE_SHOT)
	choice.grab_focus.call_deferred()
