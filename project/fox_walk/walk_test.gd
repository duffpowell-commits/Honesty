extends Node3D
## In-engine walk / turn test stage for the four cast foxes. Not reachable from the game.
## Each fox turns around, walks to its mark, turns to face the camera, then walks a second leg
## (a diagonal and back) so walking, steering, turning both ways and stopping all show.
## Open res://fox_walk/walk_test.tscn and run it, or drive `step()` from a test.

const FoxMover = preload("res://fox_walk/fox_mover.gd")
const NAMES := ["vig", "blitzo", "torque", "claude"]
const CAST := [preload("res://cast/vig.glb"), preload("res://cast/blitzo.glb"),
	preload("res://cast/torque.glb"), preload("res://cast/claude.glb")]
const GAIT := [preload("res://cast/gait/vig.res"), preload("res://cast/gait/blitzo.res"),
	preload("res://cast/gait/torque.res"), preload("res://cast/gait/claude.res")]
const START_Z := -1.3
const MARK_Z := 0.9

## Course for fox i: a list of [point, face_yaw] stops.
static func course(i: int) -> Array:
	var x := (i - 1.5) * 1.15
	var side := -1.0 if i < 2 else 1.0
	return [
		[Vector3(x, 0, MARK_Z), 0.0],
		[Vector3(x + side * 0.6, 0, MARK_Z - 1.2), NAN],
		[Vector3(x, 0, MARK_Z), 0.0],
	]

var movers: Array = []
var legs: Array[int] = []
var auto_drive := true   # off in tests that call step() themselves
var dressed := true      # lights, floor, camera and paint; tests can skip them
var paint: StandardMaterial3D

func _ready() -> void:
	build()

func build() -> void:
	if dressed:
		_dress()
	for i in NAMES.size():
		var m: Node3D = FoxMover.new()
		m.name = NAMES[i].capitalize()
		add_child(m)
		m.setup(CAST[i].instantiate(), GAIT[i])
		if dressed:
			_paint(m.fox)
		m.position = Vector3((i - 1.5) * 1.15, 0, START_Z)
		m.rotation.y = PI
		movers.append(m)
		legs.append(0)
		m.arrived.connect(_next.bind(i))
		m.set_process(auto_drive)
		var stop: Array = course(i)[0]
		m.go_to(stop[0], stop[1])

func _next(i: int) -> void:
	legs[i] += 1
	var c := course(i)
	if legs[i] < c.size():
		movers[i].go_to(c[legs[i]][0], c[legs[i]][1])

func finished() -> bool:
	for i in movers.size():
		if legs[i] < course(i).size():
			return false
	return true

## Advance every fox by one fixed step (tests and captures).
func step(delta: float) -> void:
	for m in movers:
		m.step(delta)

func _dress() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#5d6478")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e7d8d2")
	env.ambient_light_energy = 0.95
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	for spec in [[Vector3(-40, -30, 0), Color("#ffe0b5"), 1.65], [Vector3(-22, 155, 0), Color("#9fcfef"), 1.8]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = spec[0]
		sun.light_color = spec[1]
		sun.light_energy = spec[2]
		add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(8, 6)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#9aa0ae")
	mat.roughness = 1.0
	ground.material_override = mat
	ground.position.y = 0.046
	add_child(ground)
	# Marks the foxes walk to, so a stop reads as deliberate.
	for i in NAMES.size():
		var mark := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.3
		disc.bottom_radius = 0.3
		disc.height = 0.004
		mark.mesh = disc
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color("#c2602f")
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mark.material_override = mm
		mark.position = Vector3((i - 1.5) * 1.15, 0.047, MARK_Z)
		add_child(mark)
	var cam := Camera3D.new()
	cam.position = Vector3(2.2, 2.2, 5.0)
	add_child(cam)
	cam.look_at(Vector3(0, 0.7, -0.2))
	cam.fov = 40.0
	cam.current = true

## Same painted look the cast stage gives its foxes: vertex-colour toon with an ink outline.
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
