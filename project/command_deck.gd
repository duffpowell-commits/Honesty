extends GridContainer

func _ready() -> void:
	columns = 2
	add_theme_constant_override("h_separation", 8)
	add_theme_constant_override("v_separation", 8)

func place(button: Button) -> void:
	var original_styles := {}
	for state in ["normal", "hover", "pressed", "disabled"]:
		if button.has_theme_stylebox_override(state):
			original_styles[state] = button.get_theme_stylebox(state)
	button.set_meta("portrait_styles", original_styles)
	button.reparent(self, false)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 70
	button.add_theme_font_size_override("font_size", 21)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#363334") if state != "disabled" else Color("#29292c")
		if state == "pressed" or state == "hover": style.bg_color = Color("#504230")
		style.set_corner_radius_all(12)
		style.corner_radius_top_left = 2
		style.border_width_left = 4
		style.border_color = Color("#deb164") if state != "disabled" else Color("#77716b")
		style.set_content_margin(SIDE_LEFT, 10)
		style.set_content_margin(SIDE_RIGHT, 8)
		button.add_theme_stylebox_override(state, style)

func restore(button: Button, parent: Control) -> void:
	button.reparent(parent, false)
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.remove_theme_stylebox_override(state)
		if button.get_meta("portrait_styles").has(state):
			button.add_theme_stylebox_override(state, button.get_meta("portrait_styles")[state])
	button.remove_meta("portrait_styles")
