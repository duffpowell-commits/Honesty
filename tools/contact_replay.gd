extends "res://study.gd"

func run():
	setup()
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://held.json"))
	assert(bones.get_bone_count()==25 and data.size()==133)
	var worst=0.
	var step=0.
	var last=Vector3.ZERO
	var bend=0.
	for n in 133:
		pose(data[n],n)
		var planned=Vector3(data[n][1][0],data[n][1][1],data[n][1][2])
		worst=max(worst,stamp.position.distance_to(planned))
		if n<=31 or n>=100:
			assert(stamp.position.distance_to(Vector3(.4,-.035,.361))<.0002)
		if n>=63 and n<=69:
			assert(stamp.position.distance_to(Vector3(.19,-.01,.395))<.0002)
		var elbow=bones.get_bone_global_pose(bones.find_bone("lowerarm_l")).origin
		if n>0:step=max(step,elbow.distance_to(last))
		last=elbow
		bend=max(bend,data[n][3])
	assert(worst<.0002)
	print("PASS 25 bones, 133 samples, dock 0-31 and 100-132, pad 63-69")
	print("Max position error mm ",worst*1000," max elbow step mm ",step*1000," peak authored wrist angle deg ",bend)
	quit()
