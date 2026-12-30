extends MeshInstance3D
## The mark a paw leaves in the air: a ribbon through where it has just been, thin at the old end, gone in a moment.
## Also the pointed flash where a blow lands.
const LIFE := 0.2
const SMOOTH := 5              # ribbon steps between two frames, on a curve: a fast paw is only seen three times

var points := []               # [where, which way the paw points, when]
var clock := 0.0
var half := 0.17               # metres either side of the paw
var last := 0.0
var closed := false            # nothing more is coming: it fades and goes
var strip := ImmediateMesh.new()

static func paint(color: Color, see := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_color = color
	m.disable_fog = true
	if see:
		m.no_depth_test = true
		m.render_priority = 6
	return m

static func star(tips: int, inner: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in tips * 2:
		var r0 := (0.5 if k % 4 == 0 else 0.38) if k % 2 == 0 else inner * 0.5
		var r1 := (0.5 if (k + 1) % 4 == 0 else 0.38) if (k + 1) % 2 == 0 else inner * 0.5
		var a0 := PI * k / tips
		var a1 := PI * (k + 1) / tips
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(cos(a0), sin(a0), 0) * r0)
		st.add_vertex(Vector3(cos(a1), sin(a1), 0) * r1)
	return st.commit()

func begin(color: Color, reach: float) -> void:
	half = reach
	mesh = strip
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.albedo_color = color.lightened(0.3)
	material_override = m

func add(at: Vector3, way: Vector3) -> void:
	points.append([at, way, clock])
	last = clock

func _process(delta: float) -> void:
	clock += delta
	closed = clock - last > 0.06
	while not points.is_empty() and clock - points[0][2] > LIFE:
		points.pop_front()
	strip.clear_surfaces()
	if points.size() < 2:
		if closed:
			queue_free()
		return
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in points.size() - 1:
		var a: Array = points[i]
		var b: Array = points[i + 1]
		var before: Vector3 = points[maxi(i - 1, 0)][0]
		var after: Vector3 = points[mini(i + 2, points.size() - 1)][0]
		for k in SMOOTH + (1 if i == points.size() - 2 else 0):
			var w := float(k) / SMOOTH
			var at: Vector3 = (a[0] as Vector3).cubic_interpolate(b[0], before, after, w)
			var way: Vector3 = (a[1] as Vector3).lerp(b[1], w)
			var left := clampf(1.0 - (clock - lerpf(a[2], b[2], w)) / LIFE, 0.0, 1.0)
			strip.surface_set_color(Color(1, 1, 1, 0.95 * left))
			strip.surface_add_vertex(at + way * half * 0.75)
			strip.surface_set_color(Color(1, 1, 1, 0.0))
			strip.surface_add_vertex(at - way * half * (0.6 + 1.6 * left))
	strip.surface_end()
