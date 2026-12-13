extends SceneTree
var camera=Camera3D.new()
var actor
var bones
var mesh
const PAPER_CENTER=Vector3(.19,-.0349,.395)
const PAPER_TOP=-.0348
var paper: ShaderMaterial
var strike_frame=-1
var stamp=Node3D.new()
var out=OS.get_cmdline_user_args()[0]
func _initialize():run.call_deferred()
func box(sz,pos,color):
	var geo=BoxMesh.new()
	geo.size=sz
	part(root,geo,pos,color)
func part(parent,geo,pos,color):
	var ob=MeshInstance3D.new()
	ob.mesh=geo
	ob.position=pos
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=.78
	if color in ["30343c","ffffff"]:
		var finish=ShaderMaterial.new()
		finish.shader=preload("res://finish.gdshader")
		finish.set_shader_parameter("paper",color=="ffffff")
		finish.set_shader_parameter("base",Color(color))
		if color=="ffffff":
			paper=finish
			paper.set_shader_parameter("inked",false)
			paper.set_shader_parameter("impression",preload("res://reviewed.png"))
		ob.material_override=finish
	else:
		ob.material_override=mat
	parent.add_child(ob)
func disc(r,h,y,n,col):
	var geo=CylinderMesh.new()
	geo.top_radius=r
	geo.bottom_radius=r
	geo.height=h
	geo.radial_segments=n
	geo.rings=1
	part(stamp,geo,Vector3(0,y,0),col)
func setup():
	root.mesh_lod_threshold=0.
	actor=load("res://torque.glb").instantiate()
	root.add_child(actor)
	bones=actor.find_children("*","Skeleton3D",true,false)[0]
	mesh=actor.find_children("*","MeshInstance3D",true,false)[0]
	for a in actor.find_children("*","AnimationPlayer",true,false):a.active=false
	root.add_child(stamp)
	disc(.07,.16,.08,10,"30343c")
	disc(.035,.14,.22,8,"454d59")
	box(Vector3(1.5,.05,.61),Vector3(.1,-.06,.565),"b68255")
	box(Vector3(.216,.0002,.216),PAPER_CENTER,"ffffff")
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("364452")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.67
	camera.environment=env
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.current=true
	camera.far=12.
	for pair in [[Vector3(-35,-27,0),.92],[Vector3(-28,145,0),.7]]:
		var sun=DirectionalLight3D.new()
		sun.rotation_degrees=pair[0]
		sun.light_energy=pair[1]
		root.add_child(sun)
var socket
func pose(frame,n):

	for j in 3:
		var i=bones.find_bone(["upperarm_l","lowerarm_l","hand_l"][j])
		var parent=bones.get_bone_global_pose(bones.get_bone_parent(i)).basis.get_rotation_quaternion()
		var a=frame[0][j]
		bones.set_bone_pose_rotation(i,(parent.inverse()*Quaternion(a[0],a[1],a[2],a[3])).normalized())
	stamp.position=Vector3(frame[1][0],frame[1][1],frame[1][2])
	stamp.rotation.y=frame[4]
	if frame.size()>5:
		for k in 4:mesh.set_blend_shape_value(6+k,frame[5][k])
		var wrist=bones.get_bone_global_pose(bones.find_bone("hand_l"))
		if n==30:socket=wrist.affine_inverse()*stamp.transform
		if n>=30 and n<=100:
			var desired=stamp.transform
			stamp.transform=wrist*socket
			if stamp.position.distance_to(desired.origin)>.0002:print("DRIFT ",n," ",stamp.position.distance_to(desired.origin))
		var offset=stamp.position-PAPER_CENTER
		if strike_frame<0 and absf(stamp.position.y-PAPER_TOP)<.000005 and Vector2(offset.x,offset.z).length()<.038:
			strike_frame=n
			paper.set_shader_parameter("strike",Vector2(offset.x,offset.z))
			paper.set_shader_parameter("inked",true)
			print("IMPRESSION ",n," ",stamp.position)
		print("frame ",n," ",stamp.position," ",mesh.get_blend_shape_value(7)," ",mesh.get_blend_shape_value(8)," ",mesh.get_blend_shape_value(9))

func view(v):
	var focus=Vector3(.28,.236,.264)
	var offset=Vector3(0,2.,.01)
	camera.size=.76
	if v=="side":
		focus=Vector3(.26,.195,.245)
		offset=Vector3(1.65,.36,.56)
		camera.size=.66
	if v=="front":
		focus=Vector3(.105,.325,.15)
		offset=Vector3(.95,.8,2.)
		camera.size=1.55
	camera.look_at_from_position(focus+offset,focus)
func snap(name):
	for j in 1:await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(out+"/"+name+".png")==OK)
	print(name)
func run():
	setup()
	var test=OS.get_cmdline_user_args()[1]
	if test=="front":
		root.size=Vector2i(390,694)
		for i in 4:await process_frame
	for trial in (["fixed","path","held"] if test=="sample" else ["held"]):
		var data=JSON.parse_string(FileAccess.get_file_as_string("res://"+trial+".json"))
		for n in 133:
			pose(data[n],n)
			if test=="sample":
				if n in [0,18,30,52,66,114,132]:
					for v in ["top","side","front"]:
						view(v)
						await snap("%s-%s-%03d"%[trial,v,n])
			else:
				view(test)
				await snap("%s%03d"%[test,n])
	print("DONE")
	quit()
