extends SceneTree
## Takes the crew's dialogue pictures from their own models, resting and in four moods.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/fox_portraits.gd -- res://portraits
const RigMover = preload("res://fox_walk/rig_mover.gd")
const Acting = preload("res://episode/acting.gd")
const CREW := ["vig", "blitzo", "torque", "claude", "draper"]
## How high to look, half of what shows (metres), and how far he is turned (degrees).
const LOOK := {"vig": [1.66, 0.355, 24.0], "blitzo": [1.645, 0.37, -20.0], "torque": [1.65, 0.35, 22.0], "claude": [1.65, 0.365, -22.0], "draper": [1.69, 0.375, 22.0]}
## Duff, Dec 29: "3D, stronger moods". On a phone these are the size of a thumbnail, so a mood is told four ways at once:
## the face, how the head sits, what the paws do (each fox in his own way), and the light behind him.
const FACE := {"": {"smile": 0.15}, "angry": {"brow_down": 1.5, "snarl": 1.2, "bare": 1.1, "jaw_open": 0.28}, "worried": {"brow_sad": 1.9, "brow_up": 0.8, "frown": 1.4, "jaw_open": 0.22},
	"smug": {"smile": 1.4, "brow_down": 0.5, "blink": 0.48}, "happy": {"smile": 1.6, "brow_up": 1.8, "brow_sad": 1.2, "jaw_open": 0.5}}
const HEAD := {"": Vector3.ZERO, "angry": Vector3(13, 0, 0), "worried": Vector3(-2, 0, 13), "smug": Vector3(-12, 0, -13), "happy": Vector3(4, 0, 9)}      # happy looks at you: tipped back, an open smile reads as a snarl
const EARS := {"": 0.0, "angry": -30.0, "worried": 40.0, "smug": 0.0, "happy": -10.0}
const PAWS := {"vig": {"": "think", "angry": "point_up", "worried": "head_grab", "smug": "", "happy": "salute"},
	"blitzo": {"": "", "angry": "stamp_up", "worried": "head_grab", "smug": "think", "happy": "arms_up"},
	"torque": {"": "", "angry": "stop", "worried": "head_grab", "smug": "think", "happy": "salute"},
	"claude": {"": "", "angry": "stamp_up", "worried": "head_grab", "smug": "think", "happy": "arms_up"},
	"draper": {"": "", "angry": "stop", "worried": "head_grab", "smug": "point_up", "happy": "salute"}}
const LIGHT := {"": Color("#1d4a52"), "angry": Color("#7a2219"), "worried": Color("#2b3f63"), "smug": Color("#4b2f58"), "happy": Color("#a86a1c")}
const SIZE := 384

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#16323a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e7d8d2")
	env.environment.ambient_light_energy = 0.7
	view.add_child(env)
	for l in [[Vector3(-32, 38, 0), Color("#ffe0b5"), 1.5], [Vector3(-14, -140, 0), Color("#ffb45e"), 1.6], [Vector3(-20, 150, 0), Color("#7fd0e6"), 1.0]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		view.add_child(sun)
	# The backdrop: the paintings' teal with lamplight in it.
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3, 3)
	card.mesh = quad
	card.position = Vector3(0, 1.62, -2.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	card.material_override = m
	view.add_child(card)
	var cam := Camera3D.new()
	cam.fov = 14.0
	view.add_child(cam)
	for id in CREW:
		var mover := RigMover.new()
		view.add_child(mover)
		mover.setup(load("res://cast/hand/%s.glb" % id).instantiate())
		mover.set_process(false)
		mover.snap_to(Vector3.ZERO, 0.0)
		var act := Acting.new(mover, CREW.find(id))
		act.bind_hand_face()
		act.still = true
		var look: Array = LOOK[id]
		var far: float = look[1] / tan(deg_to_rad(7.0))
		mover.rotation.y = deg_to_rad(look[2])
		cam.position = Vector3(0, look[0] + 0.02, far)
		cam.look_at(Vector3(0, look[0], 0))
		for mood in FACE:
			act.look = Vector2(-look[2] * 0.75, 0)
			act.look_goal = act.look
			act.now = {}
			act.mood("")
			act.gesture(PAWS[id][mood])
			act.moment = 9.0
			m.albedo_texture = _backdrop(LIGHT[mood])
			mover.step(0.0)
			act.apply(0.0)
			var sits: Vector3 = HEAD[mood] + (Vector3(17, 0, 0) if PAWS[id][mood] == "arms_up" else Vector3.ZERO)      # that pose already throws his head back
			var head: int = act.bones["head"]
			var r: Quaternion = act.rest_frame[head]
			mover.skel.set_bone_pose_rotation(head, mover.skel.get_bone_pose_rotation(head) * r.inverse() * Quaternion.from_euler(sits * PI / 180.0) * r)
			for side in ["earL", "earR"]:
				var e: int = act.bones[side]
				var er: Quaternion = act.rest_frame[e]
				var out: float = 1.0 if side == "earL" else -1.0
				var turn := Vector3(EARS[mood], 0, out * 14.0) if mood == "angry" else Vector3(0, 0, EARS[mood] * out)
				mover.skel.set_bone_pose_rotation(e, mover.skel.get_bone_pose_rotation(e) * er.inverse() * Quaternion.from_euler(turn * PI / 180.0) * er)
			var mesh: MeshInstance3D = act.hand_face.mesh
			for key in act.hand_face.slots:
				mesh.set_blend_shape_value(act.hand_face.slots[key], FACE[mood].get(key, 0.0))
			for f in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			view.get_texture().get_image().save_png("%s/%s%s.png" % [folder, id, "" if mood == "" else "_" + mood])
		mover.queue_free()
		await process_frame
	print("FOX PORTRAITS")
	quit()

func _backdrop(lit: Color) -> ImageTexture:
	var n := 256
	var img := Image.create_empty(n, n, true, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.012
	noise.domain_warp_enabled = true
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5, y - n * 0.45).length() / (n * 0.5)
			var brush := noise.get_noise_2d(x * 0.5 + y * 0.5, (y - x) * 2.6)
			var c := lit.lerp(lit.darkened(0.68), clampf(d * 0.95, 0.0, 1.0))
			c = c.lerp(lit.lightened(0.18).lerp(Color("#c8772e"), 0.5), clampf(noise.get_noise_2d(x + 400, y) * 0.9 - 0.05, 0.0, 0.5))
			img.set_pixel(x, y, c.lightened(brush * 0.12) if brush > 0 else c.darkened(-brush * 0.25))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
