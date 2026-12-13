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
	var args=OS.get_cmdline_user_args()
	var output=FileAccess.open(args[1],FileAccess.WRITE) if args.size()>1 else null
	var peak=0.
	var heights=[]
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
				if stop<0:
					var current=sample(b,n)
					if output:output.store_line(current)
					var values=JSON.parse_string(current)
					var source=JSON.parse_string(old.get_line())
					var head=b.s.find_bone("Head")
					assert(b.s.get_bone_global_pose(head).is_equal_approx(b.s.get_bone_global_rest(head)))
					var shoulder=b.s.find_bone("upperarm_l")
					peak=maxf(peak,b.s.get_bone_global_pose(shoulder).origin.distance_to(b.s.get_bone_global_rest(shoulder).origin))
					heights.append(b.cup.position.y)
					if n<=31 or n>=90:assert(b.cup.position.is_equal_approx(Vector3(.104,.116,.465)))
					# Compare every frame against the previous 48c5ca1 polish trace.
					# Only the two arm rotations and their derived translations may differ.
					for j in range(25,values.size()):assert(absf(values[j]-source[j])<.00001)
					var free=b.s.get_bone_global_pose(b.s.find_bone("hand_r"))
					assert(free.origin.distance_to(Vector3(-.241,.0631,.367))<.00001)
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
	for i in range(70,91):assert(heights[i]<=heights[i-1]+.00001)
	print("Peak shoulder shift mm ",peak*1000.," final descent mm ",[(heights[88]-heights[89])*1000.,(heights[89]-heights[90])*1000.])
	print("PASS 121 samples, locked grip, planted contacts, fixed head, jaw closed, single exits, no audio nodes, no active player, full-pose handoff")
	quit()
