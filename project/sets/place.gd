extends Node3D
## One finished place: a studio, a prologue room or an arc's set. Built and lit by the scripts in
## tools/sets (Blender, run from code); the light is baked into the textures, so nothing here costs a
## light on a phone: a handful of unshaded meshes, one or two textures.
##
## A GLB's node names say what it is: "room", "n" (everything that is always there), "s" (the wall
## behind the camera, only drawn when the camera looks at it), "pendulum" and "bugbag" (they swing),
## "trophyN" (on the shelf once arc N is won).

const TEX := {
	"office": {"room": "office_room", "": "office_props"},
	"prologue": {"room": "prologue_room", "": "prologue_props"}}
const SOUTH_FROM := 4.8        # the south wall shows only while the camera stands north of this

var mats := {}                 # its own, so an arc's texture goes when the arc does
var parts := {}                # node name -> MeshInstance3D
var clock := 0.0
var still := false             # reduced motion

func _mat(tex: String) -> StandardMaterial3D:
	if not mats.has(tex):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = load("res://sets/%s.webp" % tex)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mats[tex] = m
	return mats[tex]

func build(id: String) -> void:
	name = id
	var scene: Node3D = load("res://sets/%s.glb" % id).instantiate()
	add_child(scene)
	var table: Dictionary = TEX.get(id, {})
	for m in scene.find_children("*", "MeshInstance3D", true, false):
		parts[String(m.name)] = m
		m.material_override = _mat(table.get(String(m.name), table.get("", id)))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Which trophies are on the shelf: one for each arc won.
func trophies(won: int) -> void:
	for k in range(1, 5):
		if parts.has("trophy%d" % k):
			parts["trophy%d" % k].set_meta("won", k <= won)

func step(delta: float, cam: Vector3) -> void:
	clock += delta
	if parts.has("pendulum"):
		parts.pendulum.rotation.z = 0.0 if still else sin(clock * PI) * 0.09
	if parts.has("bugbag"):
		parts.bugbag.rotation = Vector3.ZERO if still else Vector3(sin(clock * 1.3) * 0.035, sin(clock * 0.45) * 0.3, sin(clock * 1.7) * 0.05)
	if parts.has("s"):
		var on := cam.z < SOUTH_FROM
		parts.s.visible = on
		for k in range(1, 5):
			if parts.has("trophy%d" % k):
				parts["trophy%d" % k].visible = on and parts["trophy%d" % k].get_meta("won", false)
