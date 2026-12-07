extends "res://fox.gd"

const EYES := [
	[Vector2(115,50),Vector2(90,67),Vector2(129,62)],
	[Vector2(115,55),Vector2(86,64),Vector2(121,75)],
	[Vector2(139,68),Vector2(106,79),Vector2(143,87)],
	[Vector2(121,50),Vector2(105,69),Vector2(138,67)]
]
var tail := preload("res://pass_tail.gd").new()
var elapsed := 0.0
var ink := ShaderMaterial.new()

func _ready() -> void:
	ink.shader = preload("res://speaking.gdshader")
	material = ink
	add_child(tail)
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tail.hide()

func speak(index: int, reduced: bool, passed := false) -> void:
	tail.visible = index == 2 and passed
	tail.phase = 0.5 if reduced else 0.0
	tail.queue_redraw()
	role = index
	var positions := PackedVector2Array()
	for point in EYES[index]:
		positions.append(point / 200.0)
	ink.set_shader_parameter("eyes", positions)
	ink.set_shader_parameter("actor",index)
	ink.set_shader_parameter("mouth", Vector2(100,93)/200.0)
	ink.set_shader_parameter("tuft", Vector2(98,21)/200.0)
	ink.set_shader_parameter("still",reduced)
	elapsed = 0.0
	ink.set_shader_parameter("clock",elapsed)
	set_process(not reduced)
	queue_redraw()

func _process(delta: float) -> void:
	if is_visible_in_tree():
		elapsed += delta
		if tail.visible:
			tail.phase = clampf((elapsed-0.38)/0.66,0,1)
			tail.queue_redraw()
			if elapsed > 1.04: tail.hide()
		queue_redraw()
		ink.set_shader_parameter("clock",elapsed)

func _draw() -> void:
	if role == 2: return
	var t := 0.8 if not is_processing() else elapsed
	if t > 1.8: return
	var show_amount := clampf(t * 3.5, 0.0, 1.0)
	var gold := Color("#ffd184")
	gold.a = minf(1.0,(1.8-t)*3.0)
	var anchor := Vector2(size.x*0.80,size.y*0.18)
	if role == 0:
		# A double take at the edge of the third eye.
		for i in 3:
			var ray := Vector2.UP.rotated(0.3 + i*0.42)
			draw_line(anchor+ray*5,anchor+ray*(5+9*show_amount),gold,2,true)
	elif role == 1:
		# A proofreader's circle closes around the bug.
		var center := anchor + Vector2(0,4)
		draw_arc(center,9,0,maxf(0.02,TAU*show_amount),24,gold,2,true)
		draw_circle(center,3,gold)
		for y in [-2,2]:
			draw_line(center+Vector2(-5,y),center+Vector2(5,y),gold,1,true)
	else:
		# Three distinct keystrokes accompany the deadline reaction.
		for i in 3:
			var down := 3.0 if int(t*9)%3 == i and is_processing() else 0.0
			draw_rect(Rect2(anchor+Vector2(-10+i*7,down),Vector2(5,6)),gold,false,1.5)
