extends SceneTree
## Takes the dialogue portraits of the enemies who talk, from their own models: foes/portraits/<id>.webp.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/foe_portraits.gd
const Foe = preload("res://campaign/foe.gd")
## How high to look and how far round to show, in the model's own metres.
const LOOK := {"greenlight": [2.02, 0.5], "rubberstamp": [1.64, 0.34], "confidence": [1.98, 0.44], "citation_needed": [1.74, 0.5],
	"metric": [2.02, 0.5], "maximus": [1.94, 0.46], "forcepush": [1.98, 0.42], "squash": [1.5, 0.66], "autopilot": [2.08, 0.42],
	"loop": [2.24, 0.42], "shadow_fable": [1.72, 0.27]}
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foes/portraits"))
	var view := SubViewport.new()
	view.size = Vector2i(256, 256)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e7d8d2")
	env.environment.ambient_light_energy = 0.85
	view.add_child(env)
	for l in [[Vector3(-46, -30, 0), Color("#ffe0b5"), 1.5], [Vector3(-20, 150, 0), Color("#9fcfef"), 0.9]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		view.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(cam)
	for id in LOOK:
		var foe := Foe.new()
		view.add_child(foe)
		foe.setup(id)
		foe.hold("idle", 0.02)
		foe.rotation.y = -0.22
		cam.size = LOOK[id][1] * 2.0 * Foe.SIZE
		cam.position = Vector3(0, LOOK[id][0] * Foe.SIZE, 6)
		for f in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_webp("res://foes/portraits/%s.webp" % id, true, 0.88)
		foe.queue_free()
		await process_frame
	print("PORTRAITS ", LOOK.size())
	quit(0)
