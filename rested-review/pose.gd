extends SceneTree
func _initialize():run.call_deferred()
func run():
	var p=load("res://preview.tscn").instantiate()
	root.add_child(p)
	var b=p.beat
	b.set_process(false)
	var f=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	for n in 121:
		b._sample(n)
		var row={}
		for i in b.s.get_bone_count():
			var x=b.s.get_bone_global_pose(i)*b.s.get_bone_global_rest(i).affine_inverse()
			row[b.s.get_bone_name(i)]=[x.basis.x,x.basis.y,x.basis.z,x.origin].map(func(a):return [a.x,a.y,a.z])
		f.store_line(JSON.stringify(row))
	quit()
