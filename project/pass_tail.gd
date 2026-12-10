extends Control
## A small silver brush entering the portrait frame from behind Torque's shoulder.
var phase := 0.0

func _draw() -> void:
	var angle := -0.16 - 0.72 * sin(phase * PI)
	draw_set_transform(Vector2(size.x * 0.19,size.y * 0.97),angle,Vector2.ONE * size.x / 135.0)
	var brush := PackedVector2Array([Vector2(4,6),Vector2(-10,2),Vector2(-20,-8),Vector2(-24,-20),Vector2(-23,-36),Vector2(-16,-28),Vector2(-14,-32),Vector2(-8,-22),Vector2(-7,-25),Vector2(-2,-13)])
	draw_colored_polygon(brush,Color("#443438"))
	draw_colored_polygon(PackedVector2Array([brush[2],brush[3],brush[4],brush[5],brush[6],brush[7],Vector2(-15,-15)]),Color("#c9b49b"))
	draw_line(Vector2(-20,-27),Vector2(-15,-17),Color("#e9dac0"),1.4,true)
