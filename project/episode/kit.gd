extends RefCounted
## Small builders the episode's stage shares: flat toon materials, boxes, discs, signs.

const TITLE_FONT := preload("res://fonts/DejaVuSerif-Bold.ttf")
const UI_FONT := preload("res://fonts/Lato-Bold.ttf")
const MONO_FONT := preload("res://fonts/DejaVuSansMono-Bold.ttf")
static var cache := {}

## Colours are written as they should look on screen.
static func mat(color: Color, glow := 0.0, unshaded := false) -> StandardMaterial3D:
	var key := "%s %s %s" % [color.to_html(), glow, unshaded]
	if cache.has(key):
		return cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	cache[key] = m
	return m

static func box(parent: Node, size: Vector3, at: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	n.mesh = b
	n.material_override = mat(color, glow)
	n.position = at
	parent.add_child(n)
	return n

static func disc(parent: Node, radius: float, height: float, at: Vector3, color: Color, sides := 20, glow := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = sides
	c.rings = 1
	n.mesh = c
	n.material_override = mat(color, glow)
	n.position = at
	parent.add_child(n)
	return n

static func ball(parent: Node, radius: float, at: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 12
	s.rings = 6
	n.mesh = s
	n.material_override = mat(color, glow)
	n.position = at
	parent.add_child(n)
	return n

## A flat picture facing +Z (both sides drawn), lit by nothing.
static func picture(parent: Node, tex: Texture2D, size: Vector2, at: Vector3, add := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	n.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if add:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	n.material_override = m
	n.position = at
	parent.add_child(n)
	return n

static func sign(parent: Node, words: String, at: Vector3, px: int, color: Color, font: Font = UI_FONT, billboard := true) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font = font
	l.font_size = px
	l.pixel_size = 0.004
	l.modulate = color
	l.outline_size = maxi(6, px / 5)
	l.outline_modulate = Color("#17121c")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	l.shaded = false
	l.double_sided = true
	l.no_depth_test = false
	l.position = at
	parent.add_child(l)
	return l

## 0..1 that looks random but is the same every run.
static func noise(i: int, salt := 0) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)
