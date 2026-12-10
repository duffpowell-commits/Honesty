extends Control

var level := 0

func _draw() -> void:
	if level <= 0: return
	var unit := minf(size.x / 490.0, size.y / 260.0)
	for i in range(level * 3):
		var pos := Vector2(size.x * (0.17 + (i % 4) * 0.17), size.y * (0.78 + (i % 3) * 0.045))
		draw_set_transform(pos, sin(i * 1.7) * 0.25, Vector2.ONE * unit)
		draw_rect(Rect2(-11, -6, 22, 12), Color("#f2e6ba"))
		draw_line(Vector2(-7, -2), Vector2(5, -2), Color("#765d44"), 1)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if level >= 2:
		for i in 5:
			var x := size.x * (0.28 + 0.09 * i)
			draw_colored_polygon(PackedVector2Array([Vector2(x, 18), Vector2(x + 16, 20), Vector2(x + 8, 34)]), Color("#db9866"))
	if level >= 3:
		for i in 4:
			draw_rect(Rect2(size.x * 0.64 + i % 2 * 6, size.y * 0.46 + i * 3, 32 - i * 3, 2), Color("#a7d9d4"))
