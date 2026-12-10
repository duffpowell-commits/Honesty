extends TextureRect
## The desk's fox floor: the four cast foxes standing in a row in front of the night-shift
## painting. Whoever the player puts on a job steps forward to the work mark; the last worker
## heads back to its spot; coffee sends everyone back. It only shows what the desk already
## decided: it reads nothing back into the game and saves nothing.
##
##   floor.work(2)          # Torque steps up to the mark
##   floor.work(2, true)    # ...and celebrates when he gets there
##   floor.all_home()
##   floor.walk_in()        # the crew walks on from both sides (first look at a fresh shift)

const FoxCrew = preload("res://fox_walk/fox_crew.gd")
const NAMES := ["vig", "blitzo", "torque", "claude"]
const CAST := [preload("res://cast/vig.glb"), preload("res://cast/blitzo.glb"),
	preload("res://cast/torque.glb"), preload("res://cast/claude.glb")]
const GAIT := [preload("res://cast/gait/vig.res"), preload("res://cast/gait/blitzo.res"),
	preload("res://cast/gait/torque.res"), preload("res://cast/gait/claude.res")]
const SPACING := 1.08    # m between home spots, the same row the cast stage uses
const HOME_Z := -0.25
const WORK := Vector3(0, 0, 0.95)
const VIEW_HEIGHT := 3.0  # m of floor seen top to bottom, at least
const VIEW_WIDTH := 5.4  # m of floor seen across, at least (the row and a fox either side)
const IDLE_FPS := 15.0   # standing about only needs a slow redraw

var view := SubViewport.new()
var camera := Camera3D.new()
var crew: Node3D
var reduced := false
var idle_clock := 0.0
var dirty := true
var on_screen := false
var worker := -1                      # fox on (or heading for) the work mark, -1 for none
var paint: StandardMaterial3D
var manual := false                   # tests set this and step the crew themselves

func _ready() -> void:
	texture = preload("res://night-shift.webp")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 230
	clip_contents = true
	var scrim := ColorRect.new()
	scrim.color = Color("#2a2f3e7a")
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := SubViewportContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.stretch = true
	frame.add_child(view)
	view.world_3d = World3D.new()
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e7d8d2")
	env.ambient_light_energy = 0.95
	var world := WorldEnvironment.new()
	world.environment = env
	view.add_child(world)
	_light(Vector3(-40, -30, 0), Color("#ffe0b5"), 1.65)
	_light(Vector3(-22, 155, 0), Color("#9fcfef"), 1.8)
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = VIEW_HEIGHT
	resized.connect(_fit)
	camera.position = Vector3(0, 2.6, 7.0)
	camera.look_at(Vector3(0, 1.05, 0.35))
	_mark(WORK, Color("#f0a040"), 0.42)
	crew = FoxCrew.new()
	crew.auto_drive = false
	view.add_child(crew)
	for i in NAMES.size():
		var n: String = NAMES[i]
		var x := (i - 1.5) * SPACING
		crew.set_mark(crew.home_mark(n), Vector3(x, 0, HOME_Z), 0.0)
		# Each fox steps straight out of the row before crossing to the mark, and comes back the
		# same way, so nobody brushes a neighbour.
		crew.set_mark("lane_" + n, Vector3(x, 0, 0.5), NAN)
		# Off-stage, in line with the row, a spot-width further out than the row itself: each
		# side walks on in single file, a metre apart, and both arrive together.
		if i == 0 or i == 3:   # the middle two have a clear line to the mark
			crew.set_route(n, "work", ["lane_" + n])
			crew.set_route(n, crew.home_mark(n), ["lane_" + n])
		var m: Node3D = crew.add_fox(n, CAST[i], GAIT[i], crew.home_mark(n))
		_paint(m.fox)
		_shadow(m)
	crew.set_mark("work", WORK, 0.0)
	visibility_changed.connect(_shown)
	_shown()

## Fox `i` (0 Vig, 1 Blitzo, 2 Torque, 3 Claude) to the work mark; any other worker goes back.
func work(i: int, cheer := false) -> void:
	var n: String = NAMES[i]
	if worker >= 0 and worker != i:
		crew.home(NAMES[worker])
	worker = i
	var cue: Array = [["go", "work"]]
	if cheer:
		cue.append(["emote", "Celebrate"])
	crew.cue(n, cue)
	_wake()

## Celebrate where it stands (or once it gets where it's going).
func cheer(i: int) -> void:
	var n: String = NAMES[i]
	var cue: Array = crew.cues[n].duplicate()
	cue.append(["emote", "Celebrate"])
	crew.cues[n] = cue
	if not crew.movers[n].busy():
		crew.cue(n, cue)
	_wake()

func all_home() -> void:
	worker = -1
	crew.home_all()
	_wake()

## Everyone straight onto their spots, standing: loading a saved shift, or reduced motion.
func settle_home() -> void:
	worker = -1
	crew.place_all_home()
	_wake()

## The crew walks on from the wings to their spots, Blitzo leading Vig on the left and Torque
## leading Claude on the right.
func walk_in() -> void:
	worker = -1
	if reduced:
		settle_home()
		return
	_fit()
	for i in NAMES.size():
		var n: String = NAMES[i]
		# Just past the panel's edge, the far one in single file behind the near one.
		var wing := _half_width() + 0.7 + (SPACING if i == 0 or i == 3 else 0.0)
		crew.set_mark("wing_" + n, Vector3(-wing if i < 2 else wing, 0, HOME_Z), PI / 2 if i < 2 else -PI / 2)
		crew.place(n, "wing_" + n)
		crew.cue(n, [["wait", [0.1, 0.0, 0.05, 0.15][i]], ["hurry", true], ["path", [crew.home_mark(n)]],
			["hurry", false]])
	_wake()

func busy() -> bool:
	return crew.busy()

func set_reduced(on: bool) -> void:
	if reduced == on:
		return
	reduced = on
	crew.reduced = on
	if on:
		# Land every cue where it ends and hold still.
		for n in NAMES:
			if crew.movers[n].busy() or not crew.cues[n].is_empty():
				crew.cue(n, crew.cues[n] if not crew.cues[n].is_empty() else [["place", crew.where(n)]])
	_wake()

func _process(delta: float) -> void:
	if manual or not on_screen:
		return
	if reduced:
		if dirty:
			crew.step(0.0)
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			dirty = false
		return
	if crew.busy():
		idle_clock = 0.0
		crew.step(delta)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	# Standing about: breathe at a lower rate.
	idle_clock += delta
	if idle_clock >= 1.0 / IDLE_FPS or dirty:
		crew.step(idle_clock)
		idle_clock = 0.0
		dirty = false
		view.render_target_update_mode = SubViewport.UPDATE_ONCE

## Fits the camera to the panel: the whole fox top to bottom, and at least VIEW_WIDTH across.
func _fit() -> void:
	camera.size = maxf(VIEW_HEIGHT, VIEW_WIDTH / _aspect())
	_wake()

func _half_width() -> float:
	return camera.size * _aspect() / 2.0

## Width over height of the panel, or the widest the desk ever makes it before it is laid out.
func _aspect() -> float:
	if size.x < 1.0 or size.y < 1.0:
		return 3.6
	return size.x / size.y

func _wake() -> void:
	dirty = true

func _shown() -> void:
	on_screen = is_visible_in_tree()
	set_process(on_screen)
	dirty = true
	if not on_screen:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _light(angles: Vector3, tint: Color, energy: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angles
	lamp.light_color = tint
	lamp.light_energy = energy
	view.add_child(lamp)

## A soft dark disc under each fox, so it reads as standing on the floor of the painting.
func _shadow(m: Node3D) -> void:
	var blob := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.002
	disc.radial_segments = 24
	disc.rings = 1
	blob.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.05, 0.03, 0.08, 0.38)
	blob.material_override = mat
	blob.position.y = 0.003
	blob.scale = Vector3(0.8, 1, 1.25)   # foxes are longer than they are wide
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(blob)

func _mark(at: Vector3, tint: Color, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.002
	disc.radial_segments = 32
	disc.rings = 1
	ring.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint, 0.28)
	ring.material_override = mat
	ring.position = at + Vector3(0, 0.001, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(ring)

## The cast stage's painted look: vertex-colour toon with an ink outline (the GLBs' own
## material carries no colour).
func _paint(fox: Node3D) -> void:
	if paint == null:
		paint = StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 0.92
		paint.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		var outline := ShaderMaterial.new()
		var ink := Shader.new()
		ink.code = "shader_type spatial; render_mode cull_front, unshaded; void vertex(){VERTEX += NORMAL * 0.008;} void fragment(){ALBEDO = vec3(0.045,0.029,0.068);}"
		outline.shader = ink
		paint.next_pass = outline
	for part in fox.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			part.set_surface_override_material(surface, paint)
