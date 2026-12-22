extends Node3D
## The 3D stage the campaign is played on: the crew on their approved rigs (Vig, Blitzo, Torque,
## Claude; Draper on the cast rig in a scarf), the enemies (the delivered mob and boss models where
## there are any, greybox figures where there aren't), the camera, and every move's animation.
## Battles, story scenes, the field and the studio days all stand on this one floor.
##
## Motion is layered so it never snaps: the rig's own idle underneath, Acting's upper-body poses
## blended on top, and tweens on each actor's root for travel, lunges, hits and falls. The camera
## eases between shots. Hits land with a short hit-stop, a shake and sparks in the move's colour.

const D = preload("res://campaign/data.gd")
const Kit = preload("res://episode/kit.gd")
const Acting = preload("res://episode/acting.gd")
const Wardrobe = preload("res://episode/wardrobe.gd")
const RigMover = preload("res://fox_walk/rig_mover.gd")
const VigMover = preload("res://fox_walk/vig_mover.gd")
const FoxMover = preload("res://fox_walk/fox_mover.gd")
const Place = preload("res://sets/place.gd")
const Foe = preload("res://campaign/foe.gd")
const RIG := {"vig": "res://cast/vig_rig/vig_rig_lidfix.glb", "blitzo": "res://cast/rigs/Blitzo-35k-KinemIQ-talking.glb",
	"torque": "res://cast/rigs/Torque-35k-KinemIQ-talking.glb", "claude": "res://cast/rigs/Claude-35k-KinemIQ-talking.glb"}
const DRAPER_BODY := "res://cast/claude.glb"
const DRAPER_GAIT := "res://cast/gait/claude.res"
const ACT_INDEX := {"vig": 0, "blitzo": 1, "torque": 2, "claude": 3, "draper": 2}
const MODEL := {"tick": ["res://episode/mobs/ticket_tick.glb", 1.0], "leech": ["res://episode/mobs/context_leech.glb", 1.25],
	"brute": ["res://episode/mobs/backlog_brute.glb", 1.9], "falsegreen": ["res://episode/bosses/False-Green.glb", 2.1],
	"hydra": ["res://episode/bosses/Drift-Five.glb", 2.7], "creep": ["res://episode/bosses/Scope-Creep-70k-768-mobile.glb", 2.9],
	"fable": ["res://episode/bosses/fable_rigged.glb", 2.0]}
## Where the two sides stand: the crew in a shallow arc facing the enemy line.
const PARTY_SPOTS := [Vector3(-1.9, 0, 2.3), Vector3(-0.65, 0, 2.75), Vector3(0.65, 0, 2.75), Vector3(1.9, 0, 2.3)]
const BENCH_SPOT := Vector3(3.6, 0, 3.6)
const FOE_SPOTS := [[Vector3(0, 0, -2.2)], [Vector3(-1.3, 0, -2.2), Vector3(1.3, 0, -2.2)],
	[Vector3(-2.0, 0, -2.0), Vector3(0, 0, -2.5), Vector3(2.0, 0, -2.0)]]

var actors := {}               # key -> actor dictionary (see _actor)
var cam := Camera3D.new()
var cam_pos := Vector3(0, 4.5, 9.0)
var cam_look := Vector3(0, 1.0, 0)
var cam_tween: Tween
## The shot's field of view. Upright (and near-square) it is the angle across the picture, as it always
## was. Sideways it is the angle across a 16:9 picture: the camera keeps that much height, so a wider
## screen sees more at the sides instead of losing the top and bottom (the enemy went out of shot).
var fov_ref := 50.0
var last_shot := Callable()    # the last shot that depends on the screen's shape, made again if it turns
const REF_ASPECT := 16.0 / 9.0
const POOL := 0.42             # how bright the lamplight under each enemy is
const HAZE := 0.2              # how strong the lamp haze behind the enemy line is
var shake := 0.0
var clock := 0.0
var reduced := false
var base_speed := 1.0          # Engine.time_scale outside a hit-stop (autoplay runs faster)
var place_now := ""             # "studio", or the id of the arc whose set is up
var places := {}               # id -> Place, kept once built: a fight goes to the studio and back
var glow: MeshInstance3D       # the arc's colour in the studio window during a fight
var haze: MeshInstance3D       # lamp haze between the enemy line and the desks: dark enemies stand out on it
var sun_back: DirectionalLight3D
var soft_disc: GradientTexture2D
var env := Environment.new()
var deco := Node3D.new()
var fx := Node3D.new()

func _ready() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#120f18")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e7d8d2")
	env.ambient_light_energy = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color("#1d1826")
	env.fog_density = 0.035
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_sun(Vector3(-46, -30, 0), Color("#ffe0b5"), 1.5)
	sun_back = _sun(Vector3(-20, 150, 0), Color("#9fcfef"), 0.9)
	add_child(cam)
	cam.current = true
	cam.fov = 50
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	fov_ref = 50.0
	add_child(deco)
	add_child(fx)
	go_studio()

func _sun(angles: Vector3, tint: Color, energy: float) -> DirectionalLight3D:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = angles
	s.light_color = tint
	s.light_energy = energy
	add_child(s)
	return s

## The studio: title, studio days, and every fight (Duff, Dec 21: "In battle I want the view of the
## office to be seen, not the visual backgrounds"). `won` puts the arcs' trophies on the shelf. During an
## arc's fight its colour shows in the big window and on the foxes' edges, and nowhere else.
func go_studio(won := -1, arc_color := Color(0, 0, 0, 0)) -> void:
	_show_place("studio", "office")
	if won >= 0:
		places.office.trophies(won)
	env.background_color = Color("#120d10")
	env.fog_light_color = Color("#1d1512")
	env.fog_density = 0.022
	glow.visible = arc_color.a > 0.0
	haze.material_override.albedo_color = Color(Color("#ffd9a8").lerp(arc_color, 0.45 if glow.visible else 0.0), HAZE)
	if glow.visible:
		var m: StandardMaterial3D = glow.material_override
		m.albedo_color = Color(arc_color, 0.34)
	sun_back.light_color = Color("#9fcfef").lerp(arc_color, 0.55) if glow.visible else Color("#9fcfef")

## An arc's own place: its story scenes and the field map behind the glass.
func go_arc(a: Dictionary) -> void:
	_show_place(a.id, a.set)
	env.background_color = a.tint.darkened(0.45)
	env.fog_light_color = a.tint
	env.fog_density = 0.007
	glow.visible = false
	sun_back.light_color = Color("#9fcfef").lerp(a.accent, 0.5)

func _show_place(id: String, model: String) -> void:
	place_now = id
	if not places.has(model):
		# Two sets at most: the studio, and the arc being played.
		for k in places.keys():
			if k != "office":
				places[k].queue_free()
				places.erase(k)
		var p := Place.new()
		deco.add_child(p)
		p.build(model)
		places[model] = p
		if model == "office":
			_studio_signs(p)
	for k in places:
		places[k].visible = k == model

## The parts of the studio that are type or the exact studio mark, drawn by the engine, not baked.
func _studio_signs(p: Node3D) -> void:
	var south: Node3D = p.parts.s
	var frame := Kit.box(south, Vector3(1.5, 1.5, 0.08), Vector3(0, 4.35, 8.12), Color("#4a3226"))
	Kit.picture(frame, Wardrobe.LOGO, Vector2(1.32, 1.32), Vector3(0, 0, -0.05)).rotation.y = PI
	var words := Kit.sign(south, "3i’d Fox Studios", Vector3(0, 3.1, 8.1), 130, Color("#f2bf73"), Kit.TITLE_FONT, false)
	words.rotation.y = PI
	words.outline_size = 10
	glow = Kit.box(p, Vector3(2.7, 3.7, 0.01), Vector3(0, 3.2, -6.5), Color(0, 0, 0, 0.3))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.material_override = m
	glow.visible = false
	haze = MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(11.0, 5.6)
	haze.mesh = card
	haze.position = Vector3(0, 1.5, -4.0)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 128
	soft.height = 128
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 1, 1, 1))
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var hm: StandardMaterial3D = m.duplicate()
	hm.albedo_texture = soft
	haze.material_override = hm
	p.add_child(haze)

# ---------------------------------------------------------------- actors

## Adds a fox on its rig at `at`, facing `yaw`.
func add_fox(id: String, at: Vector3, yaw := PI) -> Dictionary:
	if actors.has(id):
		var a: Dictionary = actors[id]
		place(id, at, yaw)
		a.root.visible = true
		return a
	var root := Node3D.new()
	root.name = id
	add_child(root)
	var m: Node3D
	if RIG.has(id):
		m = (VigMover.new() if id == "vig" else RigMover.new())
		root.add_child(m)
		m.setup(load(RIG[id]).instantiate())
	else:
		m = FoxMover.new()
		root.add_child(m)
		m.setup(load(DRAPER_BODY).instantiate(), load(DRAPER_GAIT))
		_dress_draper(m.fox)
	m.set_process(false)
	m.snap_to(Vector3.ZERO, 0.0)
	var act := Acting.new(m, ACT_INDEX[id])
	var shadow := Kit.disc(root, 0.42, 0.002, Vector3(0, 0.04, 0), Color(0.05, 0.03, 0.08, 0.34), 20)
	shadow.material_override = Kit.mat(Color(0.05, 0.03, 0.08, 0.34), 0.0, true)
	var a := _actor(id, root, 1.85, "fox")
	a.mover = m
	a.act = act
	place(id, at, yaw)
	return a

func _dress_draper(fox: Node3D) -> void:
	# Draper is the cast rig in his own colours and the scarf he's known for, until his model lands.
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color("#e8c79a")
	paint.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	for part in fox.find_children("*", "MeshInstance3D", true, false):
		part.set_surface_override_material(0, paint)
	var neck := Wardrobe.attach(fox, "chest")
	var scarf := Node3D.new()
	neck.add_child(scarf)
	for k in 7:
		var a := TAU * k / 7.0
		Kit.box(scarf, Vector3(0.16, 0.12, 0.1), Vector3(cos(a) * 0.2, 0.34, sin(a) * 0.17), Color("#b8323a") if k % 2 == 0 else Color("#e7b04a"))
	var tail := Kit.box(scarf, Vector3(0.14, 0.5, 0.06), Vector3(0.12, 0.12, 0.2), Color("#b8323a"))
	tail.rotation_degrees = Vector3(12, 0, -14)

## Adds an enemy; `key` is unique per battle unit (an id can appear twice).
func add_enemy(key: String, id: String, at: Vector3, yaw := 0.0) -> Dictionary:
	var root := Node3D.new()
	root.name = key
	add_child(root)
	var e: Dictionary = D.ENEMY[id]
	var body := Node3D.new()
	root.add_child(body)
	var h := 1.4
	var rig: Foe = null
	if Foe.has(id):
		rig = Foe.new()
		body.add_child(rig)
		rig.setup(id, Kit.noise(actors.size(), 5) * 3.0)
		rig.still = reduced
		h = rig.height
	elif MODEL.has(e.model):
		h = MODEL[e.model][1]
		var inst: Node3D = load(MODEL[e.model][0]).instantiate()
		body.add_child(inst)
		_fit(inst, h)
		for p in inst.find_children("*", "AnimationPlayer", true, false):
			var list: PackedStringArray = p.get_animation_list()
			if list.size() > 0:
				p.get_animation(list[0]).loop_mode = Animation.LOOP_LINEAR
				p.play(list[0])
	else:
		h = _greybox(body, e.model.trim_prefix("grey:"))
	var shadow := Kit.disc(root, 0.55 * clampf(h / 1.6, 0.6, 1.8), 0.002, Vector3(0, 0.04, 0), Color(0.05, 0.03, 0.08, 0.4), 20)
	shadow.material_override = Kit.mat(Color(0.05, 0.03, 0.08, 0.4), 0.0, true)
	if rig != null:
		_lamp_pool(root, h)
	var a := _actor(key, root, h, "enemy")
	a.body = body
	a.rig = rig
	a.id = id
	a.float = e.get("villain", false) or e.model in ["grey:halluc", "grey:orb", "grey:loop", "grey:orphan"]
	place(key, at, yaw)
	return a

## A pool of lamplight on the rug under an enemy: held upright the enemies are small and the rug is dark, and
## this is what makes each one stand out of it.
func _lamp_pool(root: Node3D, h: float) -> void:
	var pool := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * (1.7 + h * 0.75)
	card.orientation = PlaneMesh.FACE_Y
	pool.mesh = card
	pool.position.y = 0.03
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _soft_disc()
	m.albedo_color = Color(1.0, 0.8, 0.5, POOL)
	pool.material_override = m
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pool)

func _soft_disc() -> GradientTexture2D:
	if soft_disc == null:
		soft_disc = GradientTexture2D.new()
		soft_disc.fill = GradientTexture2D.FILL_RADIAL
		soft_disc.fill_from = Vector2(0.5, 0.5)
		soft_disc.fill_to = Vector2(1.0, 0.5)
		soft_disc.width = 128
		soft_disc.height = 128
		soft_disc.gradient = Gradient.new()
		soft_disc.gradient.set_color(0, Color(1, 1, 1, 1))
		soft_disc.gradient.set_color(1, Color(1, 1, 1, 0))
		soft_disc.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	return soft_disc

func _actor(key: String, root: Node3D, h: float, kind: String) -> Dictionary:
	var a := {"key": key, "id": key, "root": root, "height": h, "kind": kind, "mover": null, "act": null, "body": null, "rig": null,
		"home": Vector3.ZERO, "yaw": 0.0, "down": false, "ko": false, "float": false, "phase": Kit.noise(actors.size(), 5) * TAU,
		"stars": null, "ring": null}
	var ring := Kit.disc(root, 0.75 if kind == "enemy" else 0.55, 0.01, Vector3(0, 0.05, 0), Color("#ffffff"), 32)
	ring.material_override = Kit.mat(Color(1, 1, 1, 0.0), 0.8, true).duplicate()
	ring.visible = false
	a.ring = ring
	actors[key] = a
	return a

func _fit(model: Node3D, height: float) -> void:
	var box := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var bb: AABB = _global_aabb(m, model)
		box = bb if first else box.merge(bb)
		first = false
	if first or box.size.y <= 0.0:
		return
	var k := height / box.size.y
	model.scale = Vector3.ONE * k
	model.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)

func _global_aabb(m: MeshInstance3D, top: Node3D) -> AABB:
	var t := Transform3D.IDENTITY
	var n: Node = m
	while n != null and n != top:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t * m.get_aabb()

## Greybox figures for enemies with no delivered model. Returns the figure's height.
func _greybox(body: Node3D, key: String) -> float:
	var g: Array = D.GREY.get(key, ["blob", Color("#8f9aa8"), Color.WHITE, 1.0])
	var shape: String = g[0]
	var col: Color = g[1]
	var eye: Color = g[2]
	var h: float = g[3]
	match shape:
		"blob":
			var b := Kit.ball(body, h * 0.5, Vector3(0, h * 0.45, 0), col)
			b.scale = Vector3(1.15, 0.85, 1.0)
		"orb":
			Kit.ball(body, h * 0.36, Vector3(0, h * 0.6, 0), col, 0.6)
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = h * 0.45
			tm.outer_radius = h * 0.52
			ring.mesh = tm
			ring.material_override = Kit.mat(eye, 1.5)
			ring.position = Vector3(0, h * 0.6, 0)
			ring.rotation_degrees = Vector3(70, 0, 0)
			body.add_child(ring)
		"spiky":
			Kit.ball(body, h * 0.4, Vector3(0, h * 0.45, 0), col)
			for k in 8:
				var cone := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.0
				cm.bottom_radius = h * 0.12
				cm.height = h * 0.35
				cone.mesh = cm
				cone.material_override = Kit.mat(col.lightened(0.2))
				var a := TAU * k / 8.0
				cone.position = Vector3(cos(a) * h * 0.4, h * 0.45 + sin(a) * h * 0.4, 0)
				cone.rotation = Vector3(0, 0, a - PI / 2)
				body.add_child(cone)
		"block":
			Kit.box(body, Vector3(h * 0.7, h * 0.8, h * 0.5), Vector3(0, h * 0.4, 0), col)
			Kit.box(body, Vector3(h * 0.75, h * 0.18, h * 0.55), Vector3(0, h * 0.86, 0), col.darkened(0.3))
		"page":
			var p := Kit.box(body, Vector3(h * 0.7, h * 0.95, 0.06), Vector3(0, h * 0.55, 0), col)
			p.rotation_degrees.z = 8
			for k in 5:
				Kit.box(p, Vector3(h * 0.5, 0.03, 0.02), Vector3(0, h * (0.3 - k * 0.12), 0.04), Color("#3a3446"))
		"bar":
			for k in 4:
				var hh := h * (0.3 + k * 0.22)
				Kit.box(body, Vector3(h * 0.2, hh, h * 0.25), Vector3((k - 1.5) * h * 0.24, hh / 2, 0), col.lerp(Color.WHITE, k * 0.1), 0.3)
		"split":
			var l := Kit.box(body, Vector3(h * 0.4, h * 0.8, h * 0.5), Vector3(-h * 0.22, h * 0.42, 0), col)
			l.rotation_degrees.z = 6
			var r := Kit.box(body, Vector3(h * 0.4, h * 0.8, h * 0.5), Vector3(h * 0.22, h * 0.42, 0), eye)
			r.rotation_degrees.z = -6
		"robot":
			var cap := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.radius = h * 0.2
			cm.height = h * 0.62
			cap.mesh = cm
			cap.material_override = Kit.mat(col)
			cap.position = Vector3(0, h * 0.4, 0)
			body.add_child(cap)
			Kit.box(body, Vector3(h * 0.32, h * 0.24, h * 0.28), Vector3(0, h * 0.84, 0), col.lightened(0.15))
		"ring":
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = h * 0.3
			tm.outer_radius = h * 0.45
			ring.mesh = tm
			ring.material_override = Kit.mat(col, 0.5)
			ring.position = Vector3(0, h * 0.55, 0)
			body.add_child(ring)
		"serpent":
			for k in 9:
				var t := k / 8.0
				Kit.ball(body, h * (0.16 - t * 0.08), Vector3(sin(t * 5.0) * h * 0.25, h * (0.15 + t * 0.75), -t * h * 0.3), col.lerp(eye, t * 0.3))
		_:
			# The rival crew: tall, smooth, a visor instead of a face. Not foxes.
			var cap := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.radius = h * 0.17
			cm.height = h * 0.62
			cap.mesh = cm
			cap.material_override = Kit.mat(col)
			cap.position = Vector3(0, h * 0.38, 0)
			if shape == "villain_block":
				cap.scale = Vector3(1.35, 1.0, 1.1)
			body.add_child(cap)
			var head := Kit.ball(body, h * 0.13, Vector3(0, h * 0.82, 0), col.lightened(0.12))
			if shape == "villain_block":
				head.scale = Vector3(1.2, 1.0, 1.0)
			for s in [-1, 1]:
				var pad := Kit.box(body, Vector3(h * 0.16, h * 0.06, h * 0.18), Vector3(s * h * 0.22, h * 0.64, 0), col.darkened(0.35))
				pad.rotation_degrees.z = -s * 14
			Kit.box(body, Vector3(h * 0.3, h * 0.5, 0.04), Vector3(0, h * 0.46, -h * 0.14), col.darkened(0.5))
			if shape == "villain_ring":
				var halo := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = h * 0.2
				tm.outer_radius = h * 0.24
				halo.mesh = tm
				halo.material_override = Kit.mat(eye, 2.0)
				halo.position = Vector3(0, h * 1.02, 0)
				body.add_child(halo)
	# Every greybox enemy gets a glowing visor or eye so it reads as looking at you.
	if not shape in ["bar", "page", "ring", "orb"]:
		var visor := Kit.box(body, Vector3(h * 0.26, h * 0.05, 0.04), Vector3(0, h * (0.84 if shape.begins_with("villain") or shape == "robot" else 0.55), h * 0.16 if shape.begins_with("villain") else h * 0.38), eye, 2.0)
		visor.material_override = Kit.mat(eye, 2.0, true)
	return h

func remove(key: String) -> void:
	if actors.has(key):
		actors[key].root.queue_free()
		actors.erase(key)

func clear_enemies() -> void:
	for k in actors.keys():
		if actors[k].kind == "enemy":
			remove(k)

func hide_foxes() -> void:
	for k in actors:
		if actors[k].kind == "fox":
			actors[k].root.visible = false

func place(key: String, at: Vector3, yaw: float) -> void:
	var a: Dictionary = actors[key]
	a.home = at
	a.yaw = yaw
	a.root.position = at
	a.root.rotation = Vector3(0, yaw, 0)
	a.down = false
	a.ko = false

func head(key: String) -> Vector3:
	var a: Dictionary = actors[key]
	return a.root.global_position + Vector3(0, a.height * 0.85, 0)

func chest(key: String) -> Vector3:
	var a: Dictionary = actors[key]
	return a.root.global_position + Vector3(0, a.height * 0.55, 0)

func pose(key: String, p: String, mood := "") -> void:
	var a: Dictionary = actors.get(key, {})
	if a.get("act") != null:
		a.act.gesture(p)
		if mood != "":
			a.act.mood(mood)

func talk(key: String, seconds: float) -> void:
	var a: Dictionary = actors.get(key, {})
	if a.get("act") != null:
		a.act.talk(seconds)

func look(key: String, point) -> void:
	var a: Dictionary = actors.get(key, {})
	if a.get("act") != null:
		a.act.look_at(point)

func select(key: String, on: bool, color := Color.WHITE) -> void:
	for k in actors:
		var a: Dictionary = actors[k]
		var show: bool = on and k == key
		a.ring.visible = show
		if show:
			var m: StandardMaterial3D = a.ring.material_override
			m.albedo_color = Color(color, 0.75)
			m.emission = color

# ---------------------------------------------------------------- frame

func _process(delta: float) -> void:
	clock += delta
	for k in actors:
		var a: Dictionary = actors[k]
		if not is_instance_valid(a.root) or not a.root.visible:
			continue
		if a.mover != null:
			a.mover.step(delta)
			a.act.apply(delta)
		elif a.rig == null and a.body != null and not a.ko:
			# Enemies breathe: a slow bob, a squash on the down beat; floaters hover higher.
			var t: float = clock * (1.6 if a.float else 2.2) + a.phase
			var bob := sin(t) * (0.09 if a.float else 0.025) * (0.2 if reduced else 1.0)
			a.body.position.y = (0.25 if a.float else 0.0) + bob
			var sq := 1.0 + (0.0 if reduced else sin(t * 2.0) * 0.018)
			a.body.scale = Vector3(1.0 / sq, sq, 1.0 / sq) if not a.down else a.body.scale
		if a.stars != null:
			a.stars.rotation.y += delta * 4.0
	shake = maxf(0.0, shake - delta * 2.5)
	var jitter := Vector3.ZERO
	if shake > 0.0 and not reduced:
		jitter = Vector3(sin(clock * 73.0), sin(clock * 91.0), 0) * shake * 0.12
	cam.position = cam_pos + jitter
	if cam.position.distance_to(cam_look) > 0.01:
		cam.look_at(cam_look + jitter * 0.5, Vector3.UP)
	_fit_camera()
	for k in places:
		if places[k].visible:
			places[k].still = reduced
			places[k].step(delta, cam.position)

## Upright: the camera keeps its width at fov_ref (unchanged). Sideways, at 16:9 or wider: it keeps the
## height a 16:9 picture at fov_ref would have. Between 1.15 and 16:9 the width is kept (more height shows).
func _fit_camera() -> void:
	var s := get_viewport().get_visible_rect().size
	if s.y < 1.0:
		return
	if wide() and s.x / s.y >= REF_ASPECT:
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_ref) / 2.0) / REF_ASPECT))
	else:
		cam.keep_aspect = Camera3D.KEEP_WIDTH
		cam.fov = fov_ref

## The phone turned: make the last shape-dependent shot again (quickly) for the new shape.
func reshoot() -> void:
	if last_shot.is_valid():
		last_shot.call()
	_fit_camera()

## Eases the camera to a new framing. `time` 0 cuts.
func frame(pos: Vector3, look_at_point: Vector3, time := 0.6, fov := 50.0) -> Tween:
	last_shot = Callable()
	if cam_tween != null and cam_tween.is_valid():
		cam_tween.kill()
	if time <= 0.0 or reduced:
		cam_pos = pos
		cam_look = look_at_point
		fov_ref = fov
		_fit_camera()
		return null
	cam_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cam_tween.tween_property(self, "cam_pos", pos, time)
	cam_tween.tween_property(self, "cam_look", look_at_point, time)
	cam_tween.tween_property(self, "fov_ref", fov, time)
	return cam_tween

func shot_wide(time := 0.8) -> void:
	if tall():
		frame(Vector3(0, 4.6, 8.6), Vector3(0, 0.6, -0.4), time, 70)
	else:
		frame(Vector3(0, 4.2, 9.2), Vector3(0, 0.9, -0.6), time, 52)
	last_shot = shot_wide.bind(0.25)

## Picking an enemy. Upright, the wide shot is so far off that three enemies share the space of one
## button, and a tap on the first hit the second. This one steps in front of the crew, so they spread out.
func shot_targets(time := 0.35) -> void:
	if tall():
		frame(Vector3(0, 2.7, 2.2), Vector3(0, 0.35, -2.2), time, 64)
		last_shot = shot_targets.bind(0.25)
	else:
		shot_wide(time)

## A fight's resting shot, behind the crew looking at the enemy line.
func shot_settle(time := 1.1) -> void:
	if tall():
		frame(Vector3(0, 3.8, 7.4), Vector3(0, -0.3, -2.0), time, 64)
	else:
		# Sideways: high enough over the crew that their backs sit low and the enemy line is clear.
		frame(Vector3(0, 4.3, 7.6), Vector3(0, 0.3, -2.0), time, 60)
	last_shot = shot_settle.bind(0.25)

## Over the shoulder of a fox, looking at the enemy line: whose turn it is.
func shot_turn(key: String, time := 0.55) -> void:
	var p: Vector3 = actors[key].root.position
	var side := 1.0 if p.x <= 0.5 else -1.0
	if tall():
		# A phone held upright sees much less across: stand further back and higher, so the
		# fox is a shoulder in the corner and the enemy line is the picture.
		frame(p + Vector3(side * 1.0, 2.9, 3.9), Vector3(p.x * 0.25, -0.35, -2.6), time, 64)
	else:
		# Sideways: further back and higher than a TV shot, so the fox is a shoulder at the edge and the
		# enemies sit in the middle, clear of the crew column and the commands.
		frame(p + Vector3(side * 1.3, 2.6, 3.8), Vector3(p.x * 0.25, 0.5, -2.4), time, 56)
	last_shot = func(): if actors.has(key): shot_turn(key, 0.25)

## Sideways: wider than 1.15x the height (the episode HUD's rule). Anything else uses the upright shots.
func wide() -> bool:
	var s := get_viewport().get_visible_rect().size
	return s.x > s.y * 1.15

func tall() -> bool:
	return not wide()

## A face shot of whoever is speaking, from the front.
const WIDE_FACE_LIFT := 0.12    # sideways face shot: how far the face sits above centre (of half the picture)
const WIDE_FACE_FOV := 50.0     # sideways face shot: a little wider, so the ears stay in
func shot_face(key: String, time := 0.5) -> void:
	var a: Dictionary = actors[key]
	var fwd := Vector3(sin(a.yaw), 0, cos(a.yaw))
	var h := head(key)
	var side := fwd.cross(Vector3.UP).normalized()
	var drop := Vector3.ZERO
	if tall():
		# Upright phone: the camera keeps its width, so the face sat mid-screen under a tall band of
		# empty wall. Move camera and target down together so the face lands about a third of the
		# way down, above the dialogue box, and the paws and gesture fill the rest (Duff, Dec 18).
		var s := get_viewport().get_visible_rect().size
		var dist: float = 1.6 + a.height * 0.25
		var half: float = tan(deg_to_rad(42.0 / 2.0)) * s.y / s.x * dist
		drop = Vector3(0, -half * 0.26, 0)
	else:
		# Sideways the dialogue band covers about the bottom third: lift the face a little above centre.
		var dist: float = 1.6 + a.height * 0.25
		var vfov := 2.0 * atan(tan(deg_to_rad(WIDE_FACE_FOV) / 2.0) / REF_ASPECT)
		drop = Vector3(0, -tan(vfov / 2.0) * dist * WIDE_FACE_LIFT, 0)
	frame(h + fwd * (1.6 + a.height * 0.25) + side * 0.45 + Vector3(0, 0.05, 0) + drop, h - Vector3(0, 0.12, 0) + drop, time, 42 if tall() else WIDE_FACE_FOV)
	last_shot = func(): if actors.has(key): shot_face(key, 0.25)

## A low shot of an enemy, from the crew's side.
func shot_enemy(key: String, time := 0.5) -> void:
	var a: Dictionary = actors[key]
	var p: Vector3 = a.root.position
	frame(Vector3(p.x * 0.6 + 0.8, 1.0 + a.height * 0.35, p.z + 3.4 + a.height * 0.6), p + Vector3(0, a.height * 0.55, 0), time, 58 if tall() else 46)
	last_shot = func(): if actors.has(key): shot_enemy(key, 0.25)

func shot_party(time := 0.6) -> void:
	frame(Vector3(0.0, 2.0, -1.2), Vector3(0, 1.1, 2.6), time, 55)

# ---------------------------------------------------------------- moves
## Each returns how long it takes, so a caller can await a timer of that length.

func hit_stop(seconds := 0.06) -> void:
	if reduced:
		return
	Engine.time_scale = base_speed * 0.08
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = base_speed

## A fox (or enemy) runs at `target` and strikes, then steps back home.
func lunge(key: String, target_key: String, kind := "melee") -> float:
	var a: Dictionary = actors[key]
	var from: Vector3 = a.home
	var to: Vector3 = actors[target_key].root.position if actors.has(target_key) else from + Vector3(0, 0, -2)
	var dir := (to - from)
	dir.y = 0
	var go := from + dir * (0.62 if kind == "melee" else 0.12)
	pose(key, "reach" if kind == "melee" else "point", "angry")
	var t := create_tween()
	t.tween_property(a.root, "position", from - dir.normalized() * 0.25 + Vector3(0, 0.05, 0), 0.12).set_trans(Tween.TRANS_SINE)
	t.tween_property(a.root, "position", go + Vector3(0, 0.25 if kind == "melee" else 0.0, 0), 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_property(a.root, "position", go, 0.06)
	t.tween_callback(func(): pose(key, "stamp_down" if kind == "melee" else "present"))
	t.tween_interval(0.22)
	t.tween_property(a.root, "position", from, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): pose(key, ""))
	if a.rig != null:
		a.rig.act("attack")
	elif a.kind == "enemy":
		var lean := create_tween()
		lean.tween_property(a.body, "rotation:x", 0.35, 0.28).set_trans(Tween.TRANS_BACK)
		lean.tween_property(a.body, "rotation:x", 0.0, 0.4)
	return 0.34   # the moment of impact

## A spell-like move: wind-up pose and a hop, a ring of the move's colour.
func cast(key: String, color: Color) -> float:
	var a: Dictionary = actors[key]
	if a.rig != null:
		a.rig.act("cast")
	pose(key, "point_up" if Kit.noise(int(clock * 10)) < 0.5 else "arms_up", "angry")
	var t := create_tween()
	t.tween_property(a.root, "position", a.home + Vector3(0, 0.35, 0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(a.root, "position", a.home, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.25)
	t.tween_callback(func(): pose(key, ""))
	ring_burst(a.root.position + Vector3(0, 0.05, 0), color, 1.4)
	return 0.38

## Taking a hit: a flinch backwards, a twist, sparks; `big` for weak hits and crits.
func flinch(key: String, color: Color, big := false) -> void:
	var a: Dictionary = actors[key]
	var back := Vector3(sin(a.yaw), 0, cos(a.yaw)) * -0.35 * (1.6 if big else 1.0)
	pose(key, "recoil", "worried")
	var t := create_tween()
	t.tween_property(a.root, "position", a.home + back, 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(a.root, "position", a.home, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): pose(key, "slump" if a.down else ""))
	if a.rig != null:
		a.rig.act("hit")
	elif a.body != null:
		var w := create_tween()
		w.tween_property(a.body, "rotation:z", 0.25 if big else 0.12, 0.06)
		w.tween_property(a.body, "rotation:z", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	sparks(chest(key), color, 14 if big else 8)
	shake = maxf(shake, 0.7 if big else 0.35)

func knock_down(key: String) -> void:
	var a: Dictionary = actors[key]
	a.down = true
	if a.kind == "fox":
		pose(key, "slump", "worried")
		var t := create_tween()
		t.tween_property(a.root, "rotation:x", -0.32, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	elif a.rig != null:
		a.rig.act("down")
	else:
		var t := create_tween()
		t.tween_property(a.body, "rotation:z", 1.1, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(a.body, "position:y", 0.0, 0.3)
	_stars(a, true)

func stand_up(key: String) -> void:
	var a: Dictionary = actors[key]
	a.down = false
	_stars(a, false)
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if a.kind == "fox":
		t.tween_property(a.root, "rotation:x", 0.0, 0.35)
		pose(key, "")
	elif a.rig != null:
		a.rig.rise()
		t.tween_interval(0.01)
	else:
		t.tween_property(a.body, "rotation:z", 0.0, 0.4)

func _stars(a: Dictionary, on: bool) -> void:
	if a.stars != null:
		a.stars.queue_free()
		a.stars = null
	if not on:
		return
	var s := Node3D.new()
	a.root.add_child(s)
	s.position = Vector3(0, a.height + 0.15, 0)
	for k in 4:
		var ang := TAU * k / 4.0
		Kit.ball(s, 0.06, Vector3(cos(ang) * 0.3, 0, sin(ang) * 0.3), Color("#ffe27a"), 2.0)
	a.stars = s

func knock_out(key: String) -> void:
	var a: Dictionary = actors[key]
	a.ko = true
	_stars(a, false)
	if a.kind == "fox":
		pose(key, "slump", "worried")
		var t := create_tween()
		t.tween_property(a.root, "rotation:x", -0.55, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	elif a.rig != null:
		# It goes down its own way, then what is left of it folds into the floor.
		a.rig.act("ko")
		sparks(chest(key), Color("#ffe9c4"), 16)
		var t := create_tween()
		t.tween_interval(a.rig.player.get_animation("ko").length)
		t.tween_property(a.body, "scale", Vector3(1.15, 0.05, 1.15), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): a.root.visible = false)
		ring_burst(a.root.position, Color("#ffe9c4"), 2.0)
	else:
		# Enemies come apart: a squash, a pop of the arc's colour, and they sink away.
		var t := create_tween()
		t.tween_property(a.body, "scale", Vector3(1.3, 0.4, 1.3), 0.14).set_trans(Tween.TRANS_QUAD)
		t.tween_property(a.body, "scale", Vector3(0.05, 1.6, 0.05), 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): a.root.visible = false)
		sparks(chest(key), Color("#ffe9c4"), 22)
		ring_burst(a.root.position, Color("#ffe9c4"), 2.0)

func revive(key: String) -> void:
	var a: Dictionary = actors[key]
	a.ko = false
	a.down = false
	a.root.visible = true
	var t := create_tween()
	t.tween_property(a.root, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_BACK)
	pose(key, "hero", "happy")
	ring_burst(a.root.position, Color("#8fe3b4"), 1.5)

func heal_fx(key: String) -> void:
	var a: Dictionary = actors[key]
	for k in 10:
		var b := Kit.ball(fx, 0.05, a.root.position + Vector3(Kit.noise(k, 1) - 0.5, 0.2, Kit.noise(k, 2) - 0.5), Color("#8fe3b4"), 2.0)
		var t := b.create_tween()
		t.tween_property(b, "position:y", 2.2, 0.8 + Kit.noise(k, 3) * 0.4).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(b, "scale", Vector3.ZERO, 0.9)
		t.tween_callback(b.queue_free)

func hop(key: String) -> void:
	var a: Dictionary = actors[key]
	var t := create_tween()
	t.tween_property(a.root, "position", a.home + Vector3(0, 0.4, 0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(a.root, "position", a.home, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## Walks an actor to a new home with a stepping bob (the rigs have no walk clips yet).
func stroll(key: String, to: Vector3, yaw: float, time := 0.9) -> void:
	var a: Dictionary = actors[key]
	var from: Vector3 = a.root.position
	a.home = to
	a.yaw = yaw
	var t := create_tween().set_parallel(true)
	t.tween_method(func(k: float):
		var p := from.lerp(to, k)
		p.y = absf(sin(k * PI * maxf(2.0, from.distance_to(to) * 2.5))) * 0.07
		a.root.position = p, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(a.root, "rotation:y", yaw, minf(0.35, time)).set_trans(Tween.TRANS_SINE)

func swap_places(a_key: String, b_key: String) -> void:
	var a: Dictionary = actors[a_key]
	var b: Dictionary = actors[b_key]
	var ah: Vector3 = a.home
	var ay: float = a.yaw
	stroll(a_key, b.home, b.yaw, 0.5)
	stroll(b_key, ah, ay, 0.5)

# ---------------------------------------------------------------- effects

func sparks(at: Vector3, color: Color, n := 10) -> void:
	if reduced:
		n = mini(n, 3)
	for k in n:
		var b := Kit.box(fx, Vector3.ONE * 0.07, at, color, 2.5)
		b.material_override = Kit.mat(color, 2.5, true)
		var dir := Vector3(Kit.noise(k + int(clock * 100), 1) - 0.5, Kit.noise(k, 2) * 0.8, Kit.noise(k + 3, 3) - 0.5).normalized()
		var t := b.create_tween().set_parallel(true)
		t.tween_property(b, "position", at + dir * (0.8 + Kit.noise(k, 4)), 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.tween_property(b, "scale", Vector3.ZERO, 0.4)
		t.tween_property(b, "rotation", Vector3(3, 2, 1), 0.4)
		t.chain().tween_callback(b.queue_free)

func ring_burst(at: Vector3, color: Color, size := 1.5) -> void:
	var r := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.45
	tm.outer_radius = 0.5
	r.mesh = tm
	var m := Kit.mat(color, 2.0, true).duplicate()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r.material_override = m
	r.position = at + Vector3(0, 0.06, 0)
	fx.add_child(r)
	var t := r.create_tween().set_parallel(true)
	t.tween_property(r, "scale", Vector3(size, 1, size) * 2.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "albedo_color:a", 0.0, 0.45)
	t.chain().tween_callback(r.queue_free)

## A number or a word that pops out of a hit and floats up.
func number(at: Vector3, text: String, color: Color, px := 72) -> void:
	var l := Kit.sign(fx, text, at, px, color, preload("res://fonts/FreeSansBoldOblique.ttf"))
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_size = 18
	l.scale = Vector3.ONE * 0.3
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector3.ONE * 1.25, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "scale", Vector3.ONE, 0.1)
	t.tween_property(l, "position", at + Vector3(0, 0.55, 0), 0.7).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.45)
	t.tween_callback(l.queue_free)

## The SHIP IT dust cloud: the crew vanishes into a whirl of paper over the enemy line.
func all_out_cloud(crew: Array, center: Vector3) -> float:
	for key in crew:
		var a: Dictionary = actors[key]
		var t := create_tween()
		t.tween_property(a.root, "position", center + Vector3(Kit.noise(a.root.get_index(), 2) - 0.5, 0.0, 0.6), 0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): a.root.visible = false)
	var cloud := Node3D.new()
	cloud.position = center
	fx.add_child(cloud)
	for k in 40:
		var c: Color = [Color("#f7f2df"), Color("#f2bf73"), Color("#ff5a4a"), Color("#3fe6ff")][k % 4]
		var b := Kit.box(cloud, Vector3(0.22, 0.03, 0.3), Vector3(cos(k) * (0.5 + Kit.noise(k, 3) * 1.2), 0.3 + Kit.noise(k, 4) * 2.0, sin(k) * (0.5 + Kit.noise(k, 5))), c, 0.6)
		b.rotation = Vector3(k, k * 0.7, k * 1.3)
	var spin := cloud.create_tween()
	spin.tween_property(cloud, "rotation:y", TAU * 3.0, 1.6).set_trans(Tween.TRANS_SINE)
	spin.parallel().tween_property(cloud, "scale", Vector3(1.4, 1.2, 1.4), 1.6)
	spin.tween_property(cloud, "scale", Vector3.ZERO, 0.2)
	spin.tween_callback(cloud.queue_free)
	for k in 6:
		get_tree().create_timer(0.2 + k * 0.22).timeout.connect(func():
			sparks(center + Vector3(Kit.noise(k, 8) * 2 - 1, 1.0, Kit.noise(k, 9) - 0.5), Color("#ffe27a"), 10)
			shake = 0.6)
	get_tree().create_timer(1.85).timeout.connect(func():
		for key in crew:
			var a: Dictionary = actors[key]
			a.root.visible = true
			a.root.position = a.home + Vector3(0, 0.6, 0)
			var t := create_tween()
			t.tween_property(a.root, "position", a.home, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			pose(key, "hero", "smug"))
	return 1.6

func set_reduced(on: bool) -> void:
	reduced = on
	for k in actors:
		if actors[k].act != null:
			actors[k].act.still = on
		if actors[k].rig != null:
			actors[k].rig.still = on
