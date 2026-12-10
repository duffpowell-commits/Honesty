extends TextureRect
## Paint and rigged characters share a frame; input belongs to the original controls.
const CAST := [preload("res://cast/vig.glb"),preload("res://cast/blitzo.glb"),preload("res://cast/torque.glb"),preload("res://cast/claude.glb")]
var cast_models: Array[PackedScene] = []
# Explicit opt-in for each original painted actor. Imported materials are the default.
var painted_slots: Array[int] = []
var victory := false
var reduced := false
var players: Array[AnimationPlayer] = []
var view := SubViewport.new()
var camera := Camera3D.new()
var clock := 0.0
var caption := Label.new()
var skip := Button.new()

func _ready() -> void:
	texture = preload("res://night-shift.webp")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 430 if victory else 284
	var scrim := ColorRect.new()
	scrim.color = Color("#282b35") if victory else Color("#304c603f")
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := SubViewportContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if victory:
		frame.offset_bottom = -65
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.stretch = true
	frame.add_child(view)
	view.world_3d = World3D.new()
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#e7d8d2")
	environment.ambient_light_energy = 0.95
	var world := WorldEnvironment.new()
	world.environment = environment
	view.add_child(world)
	light(Vector3(-40,-30,0),Color("#ffe0b5"),1.65)
	light(Vector3(-22,155,0),Color("#9fcfef"),1.8)
	view.add_child(camera)
	if victory: camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.1
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.92
	paint.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var outline := ShaderMaterial.new()
	var ink := Shader.new()
	ink.code = "shader_type spatial; render_mode cull_front, unshaded; void vertex(){VERTEX += NORMAL * 0.008;} void fragment(){ALBEDO = vec3(0.045,0.029,0.068);}"
	outline.shader = ink
	paint.next_pass = outline
	var names := ["Vig","Blitzo","Torque","Claude"]
	var models: Array = CAST if cast_models.is_empty() else cast_models
	for i in models.size():
		var fox: Node3D = models[i].instantiate()
		view.add_child(fox)
		fox.name = names[i]
		if i in painted_slots:
			for part in fox.find_children("*","MeshInstance3D",true,false):
				for surface in part.mesh.get_surface_count():
					var material = part.get_active_material(surface)
					if material is BaseMaterial3D and material.resource_name == names[i].to_lower()+" painted palette" and not has_imported_texture(material):
						part.set_surface_override_material(surface,paint)
		fox.position = Vector3((i-1.5)*1.08,0,[-0.12,0.11,0.05,-0.12][i])
		fox.rotation_degrees.y = [-16,12,-12,17][i] if victory else [-9,9,-8,8][i]
		var player: AnimationPlayer = fox.find_children("*","AnimationPlayer",true,false)[0]
		players.append(player)
		var pedestal := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.radial_segments = 30
		disc.top_radius = 0.55
		disc.bottom_radius = 0.57
		disc.height = 0.10
		var finish := StandardMaterial3D.new()
		finish.albedo_color = Color(["#dd9967","#cb617a","#54a69b","#cfab55"][i])
		disc.material = finish
		pedestal.mesh = disc
		pedestal.position = fox.position + Vector3.DOWN*0.004
		view.add_child(pedestal)
	if victory:
		caption.text = "SHIP IT"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override("font_color",Color("#ffdfa5"))
		caption.add_theme_font_size_override("font_size",44)
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color("#281e2b")
		plate.border_width_top = 2
		plate.border_color = Color("#c79462")
		caption.add_theme_stylebox_override("normal",plate)
		add_child(caption)
		caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		caption.offset_top = -65
		skip.text = "Skip"
		add_child(skip)
		skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		skip.offset_left = -83
		skip.offset_bottom = 70
		skip.pressed.connect(finish_pose)
	visibility_changed.connect(play_pose)
	play_pose()

func light(angles: Vector3, tint: Color, energy: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angles
	lamp.light_color = tint
	lamp.light_energy = energy
	view.add_child(lamp)

func play_pose() -> void:
	if players.size() != 4: return
	clock = 0
	set_process(is_visible_in_tree() and not reduced)
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE if is_visible_in_tree() and not reduced else SubViewport.UPDATE_ONCE
	for i in players.size():
		var player := players[i]
		var clip := "Celebrate" if victory else "Idle"
		var anim := player.get_animation(clip)
		anim.loop_mode = Animation.LOOP_NONE if victory else Animation.LOOP_LINEAR
		player.play(clip)
		if victory: player.speed_scale = [1.0,1.35,0.92,1.12][i]
		player.seek(1.65 if reduced and victory else (0.0 if victory else i*0.31),true)
		if reduced or not is_visible_in_tree(): player.pause()
	frame_camera(1.0 if reduced else 0.0)
	if victory:
		caption.visible = reduced
		skip.visible = not reduced
		if reduced: finish_pose()

func _process(delta: float) -> void:
	if victory:
		clock += delta
		frame_camera(smoothstep(0,1,clock))
		if clock >= 1.35: finish_pose()

func finish_pose() -> void:
	for i in players.size():
		var player := players[i]
		player.seek([1.35,1.82,1.24,1.51][i],true)
		player.pause()
	frame_camera(1.0)
	skip.hide()
	caption.show()
	set_process(false)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

func frame_camera(beat: float) -> void:
	camera.position = Vector3(0.35*(1-beat) if victory else 0,1.63,7.0)
	camera.look_at(Vector3(0,1.14,0))
	camera.size = lerpf(5.7,5.12,beat) if victory else 3.10

func has_imported_texture(material: BaseMaterial3D) -> bool:
	for channel in BaseMaterial3D.TEXTURE_MAX:
		if material.get_texture(channel) != null: return true
	return false
