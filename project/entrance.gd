extends Control
const ROOM := preload("res://night-shift.webp")
var time := 1.0
func enter(reduced: bool) -> void:
	time = 1.0 if reduced else 0.0
	set_process(not reduced)
	queue_redraw()
func _process(delta: float) -> void:
	time = minf(time + delta / 1.15,1)
	queue_redraw()
	if time >= 1: set_process(false)
func _draw() -> void:
	var reveal := smoothstep(0,1,time)
	var bounds := Rect2(Vector2.ZERO,size)
	var source := Vector2(ROOM.get_size())
	var h := minf(source.y,source.x*size.y/maxf(size.x,1))
	draw_texture_rect_region(ROOM,bounds,Rect2(0,(source.y-h)*0.48,source.x,h),Color.WHITE.lerp(Color("#797097"),(1-reveal)*0.55))
	for i in 3:
		var u := clampf(time*1.35-i*0.12,0,1)
		var start := Vector2(size.x*0.74,size.y*0.62)
		var end := Vector2(size.x*(0.46-0.15*i),size.y*(0.85-0.16*i))
		draw_set_transform(start.lerp(end,u)+Vector2.UP*22*sin(u*PI),lerpf(-0.4,0.14*i,u),Vector2.ONE)
		draw_rect(Rect2(-11,-6,22,12),Color("#e9cd9f"))
		draw_line(Vector2(-7,-2),Vector2(7,-2),Color("#70514c"),1.5)
		draw_line(Vector2(-7,2),Vector2(3,2),Color("#70514c"),1.5)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var curtain := size.x*0.49*(1-reveal)
	if curtain>0.1:
		draw_rect(Rect2(0,0,curtain,size.y),Color("#31212f"))
		draw_rect(Rect2(size.x-curtain,0,curtain,size.y),Color("#31212f"))
	draw_line(Vector2(0,size.y-1),Vector2(size.x,size.y-1),Color("#c98c56"),2)
