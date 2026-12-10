extends TextureRect

const PORTRAITS := [
	preload("res://portraits/vig.png"),
	preload("res://portraits/blitzo.png"),
	preload("res://portraits/torque.png"),
	preload("res://portraits/claude.png")
]

var role := 0:
	set(value):
		role = value
		texture = PORTRAITS[role]

func _init() -> void:
	texture = PORTRAITS[0]
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
