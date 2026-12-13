extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var p=load("res://preview.tscn").instantiate()
	root.add_child(p)
	p.beat.set_process(false)
	var mark=Vector3(.15,.35,.285)
	p.beat.cam.look_at_from_position(mark+Vector3(2,.26,.75),mark)
	p.beat.cam.size=.98
	var path=OS.get_cmdline_user_args()[0]
	for i in 258:
		if i==51 or i==230:
			var event=InputEventScreenTouch.new()
			event.index=0
			event.position=Vector2(176,662)
			event.pressed=true
			Input.parse_input_event(event)
			var up=event.duplicate()
			up.pressed=false
			Input.parse_input_event(up)
			Input.flush_buffered_events()
		if i!=51:p.beat.step(1./30.)
		await RenderingServer.frame_post_draw
		var capture=root.get_texture().get_image()
		assert(capture.save_png(path+"/f%03d.png"%i)==OK)
		if i%30==0:print("record ",i," phase ",p.beat.phase)
		if i==60 and p.beat.phase!=1:quit(2);return
	quit()
