extends Control

var sheen := false
var bars := false
var approved := [false,false]

func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in 2:
		var w := size.x / 2
		var r := Rect2(i*w+3,2,w-6,size.y-4)
		draw_rect(r,Color("#f2dfb5"))
		var c := Vector2(r.get_center().x, r.get_center().y+3)
		patty_oval(c+Vector2(0,8),Vector2(65,19),Color("#aa997e"))
		patty_oval(c+Vector2(0,3),Vector2(54,22),Color("#50474a"))
		var col := Color("#938e90")
		if i == 0 and sheen: col = Color("#c97474")
		if i == 1 and bars: col = Color("#995b39")
		patty_oval(c,Vector2(54,21),col)
		if i == 0 and sheen:
			draw_polyline(PackedVector2Array([c+Vector2(-34,-3),c+Vector2(-22,-10),c+Vector2(-8,-12)]),Color.WHITE,4,true)
		if i == 1 and bars:
			for dx in [-20,0,20]:
				draw_line(c+Vector2(dx-6,10),c+Vector2(dx+6,-11),Color("#412d28"),4,true)
		draw_string(font,Vector2(r.position.x+10,23),"RAW" if i==0 else "COOKED",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("#493530"))
		draw_string(font,Vector2(r.position.x+10,r.end.y-8),"PROOF OK" if approved[i] else "AWAITING PROOF",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#235f48") if approved[i] else Color("#685449"))

func patty_oval(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for n in 48:
		var a := TAU*n/48
		points.append(center+Vector2(cos(a),sin(a))*radius)
	draw_colored_polygon(points,color)
