extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var p=load("res://preview.tscn").instantiate()
	root.add_child(p)
	var b=p.beat
	b.set_process(false)
	var path=OS.get_cmdline_user_args()[0]
	for n in [0,61,-1]:
		if n<0:b.s.reset_bone_poses()
		else:b._sample(n)
		for i in [0,1,2]:
			var mark=Vector3(.34,.28,.24) if n>=0 else Vector3(.36,.16,.12)
			if i==2:mark=Vector3(-.3,.21,.26)
			b.cam.look_at_from_position(mark+[Vector3(.55,.30,2),Vector3(2,.26,.75),Vector3(-.55,.30,2)][i],mark)
			b.cam.size=.65
			for j in [0,1]:
				b.get_viewport().debug_draw=[Viewport.DEBUG_DRAW_DISABLED,Viewport.DEBUG_DRAW_UNSHADED][j]
				await RenderingServer.frame_post_draw
				b.get_viewport().get_texture().get_image().save_png(path+"/%d_%d_%d.png"%[n,i,j])
	quit()
