extends Node3D

var button := Button.new()
var skeleton := Skeleton3D.new()
var marker := MeshInstance3D.new()
var count := 0

func _ready() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.position.z = 4
	add_child(skeleton)
	skeleton.add_bone("pivot")
	var attachment := BoneAttachment3D.new()
	skeleton.add_child(attachment)
	attachment.bone_name = "pivot"
	marker.mesh = BoxMesh.new()
	attachment.add_child(marker)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color.CYAN
	marker.material_override = paint
	button.text = "Record sample"
	button.position = Vector2(16, 16)
	button.size = Vector2(176, 48)
	button.pressed.connect(record_sample)
	add_child(button)
	run_checks.call_deferred()

func record_sample() -> void:
	count += 1
	button.text = "Recorded %d" % count

func run_checks() -> void:
	await RenderingServer.frame_post_draw
	var before := get_viewport().get_texture().get_image()
	skeleton.set_bone_pose_position(0, Vector3(1, 0, 0))
	button.grab_focus()
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = pressed
		get_viewport().push_input(event)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var after := get_viewport().get_texture().get_image()
	var center := Vector2i(before.get_size() / 2)
	var ok := before.get_pixelv(center).g > 0.8 and after.get_pixelv(center).g < 0.6
	ok = ok and marker.global_position.x > 0.99 and count == 1 and button.text == "Recorded 1"
	var save := ConfigFile.new()
	var path := "user://sample.cfg"
	if "--read-save" in OS.get_cmdline_user_args():
		ok = ok and save.load(path) == OK and save.get_value("sample", "count", -1) == count
	else:
		save.set_value("sample", "count", count)
		ok = ok and save.save(path) == OK
	print("engine=", Engine.get_version_info().string, " rig_x=", marker.global_position.x,
		" ui_count=", count, " viewport=", after.get_size(), " passed=", ok)
	get_tree().quit(0 if ok else 1)
