extends Node3D
## One disposable playback instance in its own viewport. No timers, audio or input.
## The host advances lines and owns the sole Skip control.
signal changed
signal finished(skipped: bool)

enum Phase { FIRST, SIP, SECOND, SILENCE, DONE }
const FIRST_LINE = "Quiet morning."
const SECOND_LINE = "Nobody touch anything."
const HOLD = 0.85
const LAST = 120
var phase := Phase.FIRST
var elapsed := 0.0
var last_sample := -1
var jaw: int
var jaw_rest: Quaternion

var cam=Camera3D.new()
var cup=Node3D.new()
var fox
var s
var tealc=Color("297b7a")
var trim=Color("e6b668")
var milk=Color("f6e6c9")

func _ready():
	fox=load("res://grip.glb").instantiate()
	add_child(fox)
	s=fox.find_children("*","Skeleton3D",true,false)[0]
	for side in ["L","R"]:fox.find_child("MainLid"+side,true,false).visible=false
	for player in fox.find_children("*","AnimationPlayer",true,false):
		player.stop()
		player.active=false
	jaw=s.find_bone("jaw")
	jaw_rest=s.get_bone_rest(jaw).basis.get_rotation_quaternion()
	mug()
	get_viewport().mesh_lod_threshold=0.
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("34404e")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.56
	cam.environment=env
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.13
	cam.current=true
	cam.far=12.
	for pair in [[Vector3(-25,-27,0),.65],[Vector3(-20,145,0),.75]]:
		var sun=DirectionalLight3D.new()
		sun.rotation_degrees=pair[0]
		sun.light_energy=pair[1]
		add_child(sun)
	var target=Vector3(.05,.482,.23)
	cam.look_at_from_position(target+Vector3(.55,.30,2),target)
	_sample(0)
	set_process(true)

func words() -> String:
	if phase == Phase.FIRST: return FIRST_LINE
	if phase == Phase.SECOND: return SECOND_LINE
	return ""

func advance():
	if phase == Phase.FIRST:
		_enter(Phase.SIP)
	elif phase == Phase.SECOND:
		_enter(Phase.SILENCE)

func skip():
	if phase != Phase.DONE:
		_exit(true)

func _enter(next: int):
	s.set_bone_pose_rotation(jaw, jaw_rest)
	phase = next
	elapsed = 0.
	changed.emit()

func _exit(skipped: bool):
	set_process(false)
	s.set_bone_pose_rotation(jaw, jaw_rest)
	_sample(LAST)
	_enter(Phase.DONE)
	finished.emit(skipped)

func _process(delta: float):
	step(delta)

func step(delta: float):
	elapsed += delta
	match phase:
		Phase.FIRST, Phase.SECOND:
			# Same timing and jaw amplitude as episode._speak and Acting. Never add to the previous pose.
			var duration := clampf(("Vig: " + words()).length() * .035, .8, 3.)
			var angle := 9. + 8. * sin(elapsed * 19.) if elapsed < duration else 0.
			s.set_bone_pose_rotation(jaw, jaw_rest * Quaternion(Vector3.RIGHT, deg_to_rad(angle)))
		Phase.SIP:
			var n := mini(LAST, int(elapsed * 30.))
			if n != last_sample:
				_sample(n)
			if n == LAST:
				_enter(Phase.SECOND)
		Phase.SILENCE:
			if elapsed >= HOLD:
				_exit(false)

# Lead the paw with the upper torso. Hold the head still in actor space.
# The two pulses fade out completely at lip contact and at the final pose.
func _weight_shift(t: float):
	var approach := smoothstep(0.,.57,t)*(1.-smoothstep(.76,1.72,t))
	var return_to_desk := smoothstep(2.35,2.97,t)*(1.-smoothstep(3.19,3.98,t))
	var weight := approach + .74*return_to_desk
	var chest := s.find_bone("spine_03") as int
	var neck := s.find_bone("neck_01") as int
	var collar := s.find_bone("clavicle_l") as int
	var shift := Basis.from_euler(Vector3(.009,-.026,-.009)*weight)
	apply_global(chest,shift*s.get_bone_global_rest(chest).basis)
	var neck_local: Transform3D = s.get_bone_global_pose(s.get_bone_parent(neck)).affine_inverse()*s.get_bone_global_rest(neck)
	s.set_bone_pose_position(neck,neck_local.origin)
	s.set_bone_pose_rotation(neck,neck_local.basis.get_rotation_quaternion())
	apply_global(collar,shift*Basis(Vector3.BACK,-.095)*Basis(Vector3.UP,-.024*weight)*s.get_bone_global_rest(collar).basis)
	var free=s.find_bone("clavicle_r")
	apply_global(free,shift*Basis(Vector3.BACK,.105)*s.get_bone_global_rest(free).basis)

# Retain the original contact window and wrist socket.

func _sample(n: int):
	last_sample = n
	var desk=Transform3D(Basis(Vector3.UP,.45),Vector3(.104,.116,.465))
	var wrist=s.get_bone_global_rest(s.find_bone("hand_l")).origin
	var mapping=Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)
	var contact=Vector3(.481,-.115,.156)
	var socket=Transform3D(mapping,Vector3(.145,0,0)+mapping*(wrist-contact))
	var t=n/30.
	_weight_shift(t)
	var extension := smoothstep(.1,.7,t)
	var withdrawal := smoothstep(3.32,3.92,t)
	var reach := extension*(1.-lerpf(withdrawal,smoothstep(0.,1.,withdrawal),.36))
	var release := smoothstep(3.,3.32,t)
	var grip := smoothstep(.7,1.,t)*(1.-lerpf(release,smoothstep(0.,1.,release),.4))
	# Carry slightly more speed early on the descent and brake into the table.
	var descent := smoothstep(2.26,2.98,t)
	var settle := descent + .62*descent*descent*(1.-descent)
	var lift := smoothstep(1.05,1.83,t)*(1.-settle)
	var tip=smoothstep(1.8,2.02,t)*(1.-smoothstep(2.06,2.28,t))
	var tilt=-.22*tip
	var rim=Vector3(0,.094,-.065)
	var center=Vector3(0,.582,.3036)-Basis(Vector3.RIGHT,tilt)*rim
	var goal=Transform3D(Basis(Vector3.RIGHT,tilt)*desk.basis,desk.origin.lerp(center,lift)+Vector3(0,.025,.08)*sin(lift*PI))
	var h=goal*socket
	h.origin+=goal.basis*Vector3(.065,.018,0)*(1.-reach)
	ik(h, "l",Vector3(.63,-1.,-.57).lerp(Vector3(.87,-.73,-.57),lift))
	# Rest on the outer edge of the free paw.
	var palm=Basis(Vector3.DOWN,Vector3.FORWARD,Vector3.RIGHT)
	var rest=Basis(Vector3.UP,.93)*palm*Basis(Vector3.BACK,deg_to_rad(8.))*Basis(Vector3.UP,deg_to_rad(-75.))
	ik(Transform3D(rest,Vector3(-.241,.0631,.367)),"r",Vector3(-.40,-.62,-.85))
	var support=s.find_bone("PawSupportL")
	apply_global(support,h.basis*s.get_bone_global_rest(support).basis)
	assert(s.get_bone_global_pose(support).origin.distance_to(h.origin)<.00001)
	for pair in [["ThumbGripL",15.-3.15*lift+4.1*tip+2.1*sin(PI*lift)],["FingerCurlL",-22.34-1.62*lift+1.13*tip+.7*sin(PI*lift)]]:
		var i=s.find_bone(pair[0])
		s.set_bone_pose_rotation(i,s.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(Vector3.BACK,deg_to_rad(pair[1]*grip)))
	var actual=s.get_bone_global_pose(s.find_bone("hand_l"))
	var map=Transform3D(actual.basis*s.get_bone_global_rest(s.find_bone("hand_l")).basis.inverse(),actual.origin)
	cup.transform=map*socket.affine_inverse() if n>=30 and n<=90 else desk
	assert(cup.transform.origin.distance_to(goal.origin)<.00001)
	assert(s.get_bone_pose_rotation(s.find_bone("jaw")).is_equal_approx(s.get_bone_rest(s.find_bone("jaw")).basis.get_rotation_quaternion()))

func part(parent,mesh,p,color):
	var ob=MeshInstance3D.new()
	ob.mesh=mesh
	ob.position=p
	var mat=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=.52
	ob.material_override=mat
	parent.add_child(ob)
	return ob

func cyl(parent,r,h,p,color):
	var m=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=h
	return part(parent,m,p,color)

func bar(a,b,r):
	var v=b-a
	var obj=cyl(cup,r,v.length(),(a+b)/2,tealc)
	obj.basis=Basis(Quaternion(Vector3.UP,v.normalized()))
	for p in [a,b]:
		var sph=SphereMesh.new()
		sph.radius=r
		sph.height=r*2
		part(cup,sph,p,tealc)

func mug():
	add_child(cup)
	cyl(cup,.065,.186,Vector3.ZERO,tealc)
	cyl(cup,.0654,.007,Vector3(0,-.082,0),trim)
	cyl(cup,.0654,.010,Vector3(0,.089,0),milk)
	cyl(cup,.060,.002,Vector3(0,.094,0),Color("4f2817"))
	var a=Vector3(.145,.082,0)
	var b=Vector3(.145,-.082,0)
	bar(Vector3(.064,.082,0),a,.009)
	bar(a,b,.009)
	bar(b,Vector3(.064,-.082,0),.009)
	var table=BoxMesh.new()
	table.size=Vector3(1.5,.04,.38)
	part(self,table,Vector3(0,.003,.546),Color("785139"))

func apply_global(id,basis):
	var parent=s.get_bone_parent(id)
	var par=s.get_bone_global_pose(parent).basis
	s.set_bone_pose_rotation(id,(par.inverse()*basis).orthonormalized().get_rotation_quaternion())

func ik(hand,side,pole):
	var a=s.find_bone("upperarm_"+side)
	var b=s.find_bone("lowerarm_"+side)
	var c=s.find_bone("hand_"+side)
	var shoulder=s.get_bone_global_rest(a).origin
	var elbow=s.get_bone_global_rest(b).origin
	var wrist=s.get_bone_global_rest(c).origin
	var joint: Vector3 = s.get_bone_global_pose(a).origin
	var delta=hand.origin-joint
	var target=delta.normalized()
	var l=delta.length()
	var u=shoulder.distance_to(elbow)
	var v=elbow.distance_to(wrist)
	assert(l<u+v)
	var x=(u*u-v*v+l*l)/(2*l)

	var bend=(pole-target*pole.dot(target)).normalized()
	var hinge=joint+target*x+bend*sqrt(maxf(0,u*u-x*x))
	var qa=Quaternion((elbow-shoulder).normalized(),(hinge-joint).normalized())
	var qb=Quaternion((wrist-elbow).normalized(),(hand.origin-hinge).normalized())
	var axis=(hand.origin-hinge).normalized()
	var diff=hand.basis.get_rotation_quaternion()*qb.inverse()
	var twist=Vector3(diff.x,diff.y,diff.z).dot(axis)
	var angle=wrapf(2*atan2(twist,diff.w),-PI,PI)
	qb=Quaternion(axis,angle*.83)*qb
	qa=Quaternion((hinge-joint).normalized(),angle*.38)*qa
	apply_global(a,Basis(qa)*s.get_bone_global_rest(a).basis)
	apply_global(b,Basis(qb)*s.get_bone_global_rest(b).basis)
	apply_global(c,hand.basis*s.get_bone_global_rest(c).basis)
	assert(s.get_bone_global_pose(c).origin.distance_to(hand.origin)<.00001)
