extends SceneTree
const NAMES = ["upperarm_l","lowerarm_l","hand_l","ThumbGripL","FingerCurlL","Head","jaw","pelvis","thigh_l","PawSupportL"]

func _initialize():
	check.call_deferred()

func sample(beat,n):
	var line=[n]
	for bone in NAMES:
		var i=beat.s.find_bone(bone)
		var xf=beat.cup.transform.affine_inverse()*beat.s.get_bone_global_pose(i)*beat.s.get_bone_global_rest(i).affine_inverse()
		for vec in [xf.basis.x,xf.basis.y,xf.basis.z,xf.origin]:
			line.append_array([vec.x,vec.y,vec.z])
	return JSON.stringify(line)

func check():
	var path=OS.get_cmdline_user_args()[0]
	var old=FileAccess.open(path,FileAccess.READ)
	assert(old!=null)
	var instance=load("res://preview.tscn")
	var final_pose=[]
	for stop in [-1,0,15,32,61,83,96,115,120,125]:
		var host=instance.instantiate()
		root.add_child(host)
		var b=host.beat
		assert(b.words()=="Quiet morning.")
		assert(b.finished.get_connections().size()==1)
		assert(host.skip.pressed.get_connections().size()==1 and host.tap.pressed.get_connections().size()==1)
		for cls in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
			assert(host.find_children("*",cls,true,false).is_empty())
		for p in b.find_children("*","AnimationPlayer",true,false):assert(!p.active)
		b.step(.19)
		assert(!b.s.get_bone_pose_rotation(b.jaw).is_equal_approx(b.jaw_rest))
		if stop!=0:
			b.advance()
			b.advance()
			assert(b.phase==b.Phase.SIP)
			for n in 121:
				b.step((n+.0001)/30.-b.elapsed)
				assert(b.last_sample==n)
				assert(b.s.get_bone_pose_rotation(b.jaw).is_equal_approx(b.jaw_rest))
				if stop<0:assert(sample(b,n)==old.get_line(),"Source mismatch frame "+str(n))
				if n==stop:break
			if stop<0 or stop==125:
				assert(b.words()=="Nobody touch anything.")
				b.step(.21)
				assert(!b.s.get_bone_pose_rotation(b.jaw).is_equal_approx(b.jaw_rest))
				b.advance()
				b.step(.84)
				assert(host.exits==0 and b.words()=="")
				if stop<0:b.step(.02)
		if stop>=0:b.skip()
		b.skip()
		b.advance()
		assert(host.exits==1 and !b.is_processing() and b.phase==b.Phase.DONE)
		assert(b.cup.transform.is_equal_approx(Transform3D(Basis(Vector3.UP,.45),Vector3(.104,.116,.465))))
		for i in b.s.get_bone_count():
			if stop<0:final_pose.append(b.s.get_bone_global_pose(i))
			else:assert(final_pose[i].is_equal_approx(b.s.get_bone_global_pose(i)))
		print("PASS stop ",stop," identical planted pose ",b.s.get_bone_count()," bones")
		host.free()
	print("PASS 121 original trace samples, jaw closed, single exits, no audio nodes, no active player, full-pose handoff")
	quit()
