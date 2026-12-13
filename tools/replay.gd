extends SceneTree
func _initialize():go.call_deferred()
func go():
	var fox=load('res://torque.glb').instantiate()
	root.add_child(fox)
	var m=fox.find_children('*','MeshInstance3D',true,false)[0]
	var p=fox.find_children('*','AnimationPlayer',true,false)[0]
	var s=fox.find_children('*','Skeleton3D',true,false)[0]
	print("bones ",s.get_bone_count()," mesh ",m.name)
	for i in m.get_blend_shape_count():print(m.mesh.get_blend_shape_name(i))
	p.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in p.get_animation_list():print(clip," ",p.get_animation(clip).get_track_count())
	p.play("Torque_ControlProof")
	for t in [0.,.3,.81,1.3,1.6,2.]:
		p.seek(t,true)
		p.advance(0.)
		var values=[]
		for i in m.get_blend_shape_count():values.append(m.get_blend_shape_value(i))
		print(t," ",values)
	for bone in ["upperarm_l","lowerarm_l","hand_l"]:print(bone," ",s.get_bone_global_rest(s.find_bone(bone)).origin)
	quit()
