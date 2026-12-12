extends SceneTree
const OUT := "/workspace/blitzo-reviews/fox-rig-intake/frames"
func _init():
	await process_frame
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 480)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.17, 0.16, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.82, 0.78)
	e.ambient_light_energy = 0.7
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -35, 0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	# floor grid, 0.25 m cells
	for i in range(-16, 17):
		for axis in 2:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(8, 0.004, 0.01) if axis == 0 else Vector3(0.01, 0.004, 8)
			m.mesh = b
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(0.42, 0.38, 0.32) if i % 4 else Color(0.8, 0.62, 0.25)
			m.material_override = mat
			m.position = Vector3(0, 0.0, i * 0.25) if axis == 0 else Vector3(i * 0.25, 0.0, 0)
			vp.add_child(m)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(8, 8)
	fl.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.24, 0.22, 0.2)
	fl.material_override = fm
	fl.position.y = -0.003
	vp.add_child(fl)
	var inst: Node3D = (load("res://assets/vig_rig.glb") as PackedScene).instantiate()
	vp.add_child(inst)
	var ap: AnimationPlayer = inst.find_children("*","AnimationPlayer",true,false)[0]
	ap.add_animation_library("pilot", load("res://out/vig_pilot_anims.res"))
	var rig: Node3D = inst.get_node("Vig_Professional_Rig")
	var cam := Camera3D.new()
	cam.fov = 22
	vp.add_child(cam)
	var an: Animation = ap.get_animation("pilot/step_turn_settle")
	var n := int(round(an.length * 30.0)) + 1
	for view in ["threequarter", "side"]:
		DirAccess.make_dir_recursive_absolute("%s/%s" % [OUT, view])
		for k in n:
			ap.play("pilot/step_turn_settle")
			ap.pause()
			ap.seek(k / 30.0, true)
			var c := rig.position
			var target := Vector3(c.x, 0.9, c.z)
			if view == "side":
				cam.position = Vector3(c.x + 6.2, 1.5, c.z + 0.6)
			else:
				cam.position = Vector3(c.x + 4.3, 2.6, c.z + 4.6)
			cam.look_at(target, Vector3.UP)
			await process_frame
			await process_frame
			var img := vp.get_texture().get_image()
			img.save_png("%s/%s/f%03d.png" % [OUT, view, k])
	quit()
