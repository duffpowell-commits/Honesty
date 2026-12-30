extends Node3D
## The 3D stage the campaign is played on: the crew on their hand-built models (Vig, Blitzo, Torque,
## Claude, Draper), the enemies (foes/, each built in code
## out of the studio's own things), the camera, and every move's animation.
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
const FoxMover = preload("res://fox_walk/fox_mover.gd")
const Place = preload("res://sets/place.gd")
const Foe = preload("res://campaign/foe.gd")
const Moves = preload("res://campaign/fight_moves.gd")
const Swoosh = preload("res://campaign/swoosh.gd")
## The hand-built foxes: the approved designs on the approved 25-bone skeletons (cast/hand/README.md). The
## prologue uses them too.
const RIG := {"vig": "res://cast/hand/vig.glb", "blitzo": "res://cast/hand/blitzo.glb",
	"torque": "res://cast/hand/torque.glb", "claude": "res://cast/hand/claude.glb", "draper": "res://cast/hand/draper.glb"}
const ACT_INDEX := {"vig": 0, "blitzo": 1, "torque": 2, "claude": 3, "draper": 4}
## Where the two sides stand: the crew in a shallow arc facing the enemy line.
## (the field map, and the crew's line-up after a win).
const PARTY_SPOTS := [Vector3(-1.9, 0, 2.3), Vector3(-0.65, 0, 2.75), Vector3(0.65, 0, 2.75), Vector3(1.9, 0, 2.3)]
## A fight: the enemies in the middle of the ring rug and the crew boxing them in from its corners (Duff,
## Dec 21: "open up the combat arena and place the foxes surrounding the enemies and boxing them in").
## In card order, from the near left round the back to the near right. The near pair stands a little
## closer in than the far pair, so on a phone held upright the four read as two clear columns.
const FIGHT := Vector3(0, 0, 0.2)
const RING_SPOTS := [Vector3(-2.1, 0, 2.2), Vector3(-2.5, 0, -1.8), Vector3(2.5, 0, -1.8), Vector3(2.1, 0, 2.2)]
const BENCH_SPOT := Vector3(3.9, 0, -3.3)      # the Harness watches from outside it, at the back
const FOE_SPOTS := [[Vector3(0, 0, 0)], [Vector3(-1.0, 0, 0.15), Vector3(1.0, 0, -0.15)],
	[Vector3(-1.15, 0, 0.2), Vector3(0, 0, -0.75), Vector3(1.15, 0, 0.2)]]
## The most each enemy may take up there: half its width, clear of the next one, and its height. A trio stays low so
## the camera can come close enough for three target buttons.
const FOE_ROOM := [Vector2(1.5, 3.0), Vector2(0.92, 3.0), Vector2(0.64, 1.7)]

var swooshes := {}             # the marks strikes are leaving in the air now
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
var arrow: Label3D      # over whoever's turn it is
var marked := ""               # their key
var quiet := 0.0               # how long since anybody in the ring did anything
var last_fidget := 0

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

## The prologue happens in the morning, and the studio's windows are painted for the night: first light goes over them, just
## inside the glass and behind the bars. (tools/sets/morning.py paints it, tools/sets/office.py says where the panes are.)
func morning() -> void:
	for pane in [[Vector2(2.7, 3.75), Vector3(0, 3.2, -6.505), 0.0], [Vector2(1.8, 2.8), Vector3(-7.085, 2.8, 0.3), PI / 2.0], [Vector2(1.8, 2.8), Vector3(-7.085, 2.8, 2.9), PI / 2.0]]:
		var sky := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = pane[0]
		sky.mesh = quad
		sky.position = pane[1]
		sky.rotation.y = pane[2]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = preload("res://sets/morning.webp")
		sky.material_override = m
		places.office.add_child(sky)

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
	var pivot := Node3D.new()      # a fighting fox turns over and round inside his own spot (fight_moves.gd)
	root.add_child(pivot)
	var m := RigMover.new()
	pivot.add_child(m)
	m.setup(load(RIG[id]).instantiate())
	m.set_process(false)
	m.snap_to(Vector3.ZERO, 0.0)
	var act := Acting.new(m, ACT_INDEX[id])
	act.bind_hand_face()
	act.still = reduced
	var shadow := Kit.disc(root, 0.42, 0.002, Vector3(0, 0.04, 0), Color(0.05, 0.03, 0.08, 0.34), 20)
	shadow.material_override = Kit.mat(Color(0.05, 0.03, 0.08, 0.34), 0.0, true)
	var a := _actor(id, root, 1.85, "fox")
	a.mover = m
	a.act = act
	a.beats = Moves.new(id, act, pivot)
	place(id, at, yaw)
	return a

## Adds an enemy; `key` is unique per battle unit (an id can appear twice).
func add_enemy(key: String, id: String, at: Vector3, yaw := 0.0, room := Vector2(1.5, 3.0)) -> Dictionary:
	var root := Node3D.new()
	root.name = key
	add_child(root)
	var rig := Foe.new()
	root.add_child(rig)
	rig.setup(id, Kit.noise(actors.size(), 5) * 3.0, room)
	rig.still = reduced
	var h := rig.height
	var shadow := Kit.disc(root, 0.55 * clampf(h / 1.6, 0.6, 1.8), 0.002, Vector3(0, 0.04, 0), Color(0.05, 0.03, 0.08, 0.4), 20)
	shadow.material_override = Kit.mat(Color(0.05, 0.03, 0.08, 0.4), 0.0, true)
	_lamp_pool(root, h)
	var a := _actor(key, root, h, "enemy")
	a.rig = rig
	a.id = id
	a.girth = clampf(rig.girth, 0.3, 1.5)      # how close a paw can get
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
	var a := {"key": key, "id": key, "root": root, "height": h, "kind": kind, "mover": null, "act": null, "beats": null, "rig": null, "aim": h * 0.55,
		"home": Vector3.ZERO, "yaw": 0.0, "down": false, "ko": false,
		"stars": null, "ring": null, "girth": 0.35, "turning": null, "trip": null, "free": 0.0, "fights": false, "shut": false}
	var ring := Kit.disc(root, 0.75 if kind == "enemy" else 0.55, 0.01, Vector3(0, 0.05, 0), Color("#ffffff"), 32)
	ring.material_override = Kit.mat(Color(1, 1, 1, 0.0), 0.8, true).duplicate()
	ring.visible = false
	a.ring = ring
	actors[key] = a
	return a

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
			actors[k].act.reset_hand_face()
			stand_ready(k, false)
			actors[k].beats.reset()
			actors[k].root.visible = false

func place(key: String, at: Vector3, yaw: float) -> void:
	var a: Dictionary = actors[key]
	a.home = at
	a.yaw = yaw
	a.root.position = at
	if a.mover is RigMover:
		a.mover.carried = 0.0
	a.rest = yaw
	if a.beats != null:
		stand_ready(key, false)
		a.beats.reset()
		a.act.mood("")
	if a.trip != null and a.trip.is_valid():
		a.trip.kill()
	a.free = 0.0
	a.shut = false
	if a.turning != null and a.turning.is_valid():
		a.turning.kill()
	a.root.rotation = Vector3(0, yaw, 0)
	a.down = false
	a.ko = false

func head(key: String) -> Vector3:
	var a: Dictionary = actors[key]
	return a.root.global_position + Vector3(0, a.height * 0.85, 0)

func chest(key: String) -> Vector3:
	var a: Dictionary = actors[key]
	return a.root.global_position + Vector3(0, a.aim, 0)

func pose(key: String, p: String, mood := "") -> void:
	var a: Dictionary = actors.get(key, {})
	if a.get("act") != null:
		a.beats.release()
		a.act.gesture(p)
		if mood != "":
			a.act.mood(mood)

## The fox's own version of a move, if he has one; false means the caller should use a plain pose.
func _beat(key: String, event: String, mood: String) -> bool:
	var a: Dictionary = actors[key]
	if a.beats == null or not a.beats.start(event, reduced):
		return false
	a.act.mood(mood)
	return true

## Up on his toes with his paws up, or not: only the ones in the ring stand ready.
func stand_ready(key: String, on := true) -> void:
	var a: Dictionary = actors.get(key, {})
	if a.get("beats") != null:
		a.fights = on
		a.beats.ready(on and not reduced)

## Nearly out of health, or not any more: it shows in how he stands.
func spent(key: String, on: bool) -> void:
	if actors.has(key) and actors[key].get("beats") != null:
		actors[key].beats.spent = on

## Nobody has asked anything of him for a while: he does what he does. One at a time, and never the one who's up.
const QUIET := 3.5
func _fidget(delta: float) -> void:
	if reduced:
		return
	quiet += delta
	var who := []
	for k in actors:
		var a: Dictionary = actors[k]
		if a.get("beats") == null or not a.get("fights", false):
			continue
		if a.beats.clip in a.beats.HELD:              # out cold, or behind his guard: that isn't anything going on
			continue
		if a.beats.clip != "" or a.act.pose_name != "" or (a.trip != null and a.trip.is_valid()):
			quiet = 0.0
			return
		if k != marked and not a.ko and not a.down and not a.beats.spent and a.root.visible:
			who.append(k)
	if who.is_empty() or quiet < QUIET:
		return
	last_fidget += 1
	actors[who[last_fidget % who.size()]].beats.start("fidget")
	quiet = 0.0

func talk(key: String, seconds: float, words := "") -> void:
	var a: Dictionary = actors.get(key, {})
	if a.get("act") != null:
		a.act.talk(seconds, words)

func look(key: String, point) -> void:
	var a: Dictionary = actors.get(key, {})
	if a.get("act") != null:
		a.act.look_at(point)

## Whose turn it is: a disc in the fox's colour under it and an arrow over it, wherever in the ring it is.
func select(key: String, on: bool, color := Color.WHITE) -> void:
	marked = key if on and actors.has(key) else ""
	if arrow == null:
		arrow = Kit.sign(self, "▼", Vector3.ZERO, 120, color, preload("res://fonts/FreeSansBoldOblique.ttf"))
		arrow.no_depth_test = true
		arrow.render_priority = 9
		arrow.outline_size = 26
		arrow.outline_modulate = Color("#17110f")
	arrow.visible = false
	arrow.modulate = color.lightened(0.35)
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
			# Reduced motion: a fox who is standing holds that pose; the idle's breathing doesn't run.
			if a.act.frozen.is_empty():
				a.mover.step(0.0 if reduced and a.mover.state() == "idle" else delta)
				a.beats.step(delta, reduced)
			a.act.apply(delta)
			_trail(a)
		if a.stars != null:
			a.stars.rotation.y += 0.0 if reduced else delta * 4.0
			if a.mover != null and a.beats.clip != "":      # round his head, wherever that has got to
				var s: Skeleton3D = a.mover.skel
				a.stars.global_position = s.global_transform * s.get_bone_global_pose(s.find_bone("Head")).origin + Vector3(0, 0.42, 0)
	if arrow != null:
		arrow.visible = marked != "" and actors.has(marked) and actors[marked].root.visible
		if arrow.visible:
			arrow.position = head(marked) + Vector3(sin(actors[marked].yaw), 0, cos(actors[marked].yaw)) * 0.12 + Vector3(0, actors[marked].height * 0.15 + 0.2 + (0.0 if reduced else absf(sin(clock * 3.2)) * 0.1), 0)
	_fidget(delta)
	shake = maxf(0.0, shake - delta * 2.5)
	var jitter := Vector3.ZERO
	if shake > 0.0 and not reduced:
		jitter = Vector3(sin(clock * 73.0), sin(clock * 91.0), 0) * shake * 0.12
	_aim(jitter)
	for k in places:
		if places[k].visible:
			places[k].still = reduced
			places[k].step(delta, cam.position)

## Puts the camera where the shot says it is, now. Anything placed on screen over an actor calls this first:
## a cut (reduced motion) otherwise only shows up on the camera a frame later.
func _aim(jitter := Vector3.ZERO) -> void:
	cam.position = cam_pos + jitter
	if cam.position.distance_to(cam_look) > 0.01:
		cam.look_at(cam_look + jitter * 0.5, Vector3.UP)
	_fit_camera()

## Where a point in the room is on the screen, 0 to 1 both ways.
func on_screen(at: Vector3) -> Vector2:
	_aim()
	return cam.unproject_position(at) / get_viewport().get_visible_rect().size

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

## The fight's own shots all stand on the south side, above the near pair's heads and looking down through
## the gap between them, so nobody on the ring stands in front of an enemy. (`lean` moves the camera toward
## the side of whoever is acting.)
func _ring_shot(lean: float, time: float) -> void:
	if tall():
		frame(FIGHT + Vector3(lean * 0.12, 4.5, 6.3), FIGHT + Vector3(lean * 0.08, -0.85, 0.25), time, 59)
	else:
		frame(FIGHT + Vector3(lean * 0.08, 4.0, 7.9), FIGHT + Vector3(lean * 0.05, 0.95, -0.3), time, 65)

func shot_wide(time := 0.8) -> void:
	_ring_shot(0.0, time)
	last_shot = shot_wide.bind(0.25)

## Picking an enemy: in over the near pair, as close as shows every enemy whole, so three of them spread out
## enough for each to have its own button (a tap on the first used to hit the second). Sideways they are
## kept clear of the crew's cards down the left.
func shot_targets(time := 0.35) -> void:
	var at := FIGHT + (Vector3(0, 3.7, 4.1) if tall() else Vector3(-0.45, 3.5, 5.0))
	var to := FIGHT + (Vector3(0, 0.0, 0) if tall() else Vector3(-0.45, 1.15, 0))
	var ahead := (to - at).normalized()
	var right := ahead.cross(Vector3.UP).normalized()
	var up := right.cross(ahead)
	var side := 0.0                # how far out the enemies reach from the middle of the picture, how far up and how far down
	var tip := 0.0
	var toe := 0.0
	for k in actors:
		if actors[k].kind != "enemy" or actors[k].ko:
			continue
		var g: float = actors[k].girth
		for c in 8:
			var p: Vector3 = actors[k].home + Vector3(g if c & 1 else -g, actors[k].height if c & 2 else 0.0, g if c & 4 else -g) - at
			side = maxf(side, absf(p.dot(right)) / p.dot(ahead))
			tip = maxf(tip, p.dot(up) / p.dot(ahead))
			toe = maxf(toe, -p.dot(up) / p.dot(ahead))
	var s := get_viewport().get_visible_rect().size
	var need := 0.0
	if tall():
		need = maxf(side / 0.96, 0.44)
	else:      # clear of the enemies' bars across the top; frame() takes the angle of a 16:9 picture
		need = maxf(maxf(side / 0.72 * s.y / s.x, maxf(tip / 0.58, toe / 0.96)) * REF_ASPECT, 0.50)
	frame(at, to, time, rad_to_deg(2.0 * atan(need)))
	last_shot = shot_targets.bind(0.25)

## A fight's resting shot.
func shot_settle(time := 1.1) -> void:
	_ring_shot(0.0, time)
	last_shot = shot_settle.bind(0.25)

## Whose turn it is: the ring from their side of the room.
func shot_turn(key: String, time := 0.55) -> void:
	_ring_shot(clampf(actors[key].home.x - FIGHT.x, -2.5, 2.5), time)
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

## Sideways, a line said with the paws: far enough back to hold the fox from the ears to under the lowest paw a
## gesture has, all of it above the dialogue box (Codex on PR 33: the box hid the paws). `above` gives the share of
## the screen over the box, asked again if the phone turns. Upright, the face shot already has the paws in it.
const SPEAKER_TOP := 1.97      # metres: the ear tips, and a little air
const SPEAKER_LOW := 0.80      # under the lowest paw that is doing something (an arm just hanging can go lower)
const SPEAKER_BACK := 3.4      # how far off the camera stands: nearer, whoever is beside him looms
func shot_speaker(key: String, above: Callable, time := 0.5) -> void:
	if tall():
		shot_face(key, time)
		# Turned sideways during the line, it has to come back here, not to the close-up (Codex on PR 36).
		last_shot = func(): if actors.has(key): shot_speaker(key, above, 0.25)
		return
	var a: Dictionary = actors[key]
	var fwd := Vector3(sin(a.yaw), 0, cos(a.yaw))
	var at := head(key)
	var high := (SPEAKER_TOP - SPEAKER_LOW) / (float(above.call()) - 0.02)      # metres the whole picture is high
	var mid := SPEAKER_TOP + 0.02 * high - high / 2.0
	var s := get_viewport().get_visible_rect().size
	at.y = a.root.position.y + mid
	var half := atan(high / 2.0 / SPEAKER_BACK * s.x / s.y)
	frame(at + _clear_side(key, fwd, half) * SPEAKER_BACK, at, time,
		rad_to_deg(2.0 * atan(high / 2.0 / SPEAKER_BACK * minf(s.x / s.y, REF_ASPECT))))
	last_shot = func(): if actors.has(key): shot_speaker(key, above, 0.25)

## Which way from `key` to stand to look at him: near his front, a little to one side, and round further if that
## keeps someone else from standing in front of him or coming out bigger than he does. `half`: half the picture's width, as an angle.
func _clear_side(key: String, fwd: Vector3, half: float) -> Vector3:
	var home: Vector3 = actors[key].root.position
	var best := fwd
	var least := INF
	for turn in [-10.0, 10.0, -20.0, 20.0, -30.0, 30.0, -40.0, 40.0]:
		var way := fwd.rotated(Vector3.UP, deg_to_rad(turn))
		var cost := absf(turn) / 60.0
		for k in actors:
			if k == key or not actors[k].root.visible:
				continue
			var there: Vector3 = actors[k].root.position - (home + way * SPEAKER_BACK)
			var off := absf(angle_difference(atan2(-way.x, -way.z), atan2(there.x, there.z)))
			var far := Vector2(there.x, there.z).length()
			var wide_ := atan(0.4 / maxf(far, 0.1))
			if off - wide_ > half or off > PI / 2.0:
				continue                    # out of the picture, or behind the camera
			cost += maxf(0.0, SPEAKER_BACK / maxf(far, 0.3) - 1.0) * 3.0
			if far < SPEAKER_BACK and off < wide_ + atan(0.42 / SPEAKER_BACK):
				cost += 3.0                 # across him, or across a paw held out
		if cost < least:
			least = cost
			best = way
	return best

## A low shot of an enemy, from the crew's side.
func shot_enemy(key: String, time := 0.5) -> void:
	var a: Dictionary = actors[key]
	var p: Vector3 = a.root.position
	frame(Vector3(p.x * 0.6 + 0.8, 1.0 + a.height * 0.35, p.z + 3.4 + a.height * 0.6), p + Vector3(0, a.height * 0.55, 0), time, 58 if tall() else 46)
	last_shot = func(): if actors.has(key): shot_enemy(key, 0.25)

## The same in a fight: from inside the ring, between the near pair, and never from behind `by`, whoever is
## standing over it.
func shot_foe(key: String, time := 0.5, by := "") -> void:
	var a: Dictionary = actors[key]
	var p: Vector3 = a.home
	var x := p.x * 0.4
	if actors.has(by):
		x = p.x + (-1.2 if actors[by].home.x > p.x else 1.2)
	x = clampf(x, -0.75, 0.75)      # the gap between the near pair
	if tall():
		frame(Vector3(x, 1.6 + a.height * 0.5, FIGHT.z + 3.2 + a.height * 0.6), p + Vector3(0, a.height * 0.5, 0), time, 60)
	else:      # the cards are down the left and the enemies' bars across the top: hold it right and low of the middle
		frame(Vector3(x, 1.7 + a.height * 0.5, FIGHT.z + 3.8 + a.height * 0.9), p + Vector3(-0.45, a.height * 0.5, 0), time, 64)
	last_shot = func(): if actors.has(key): shot_foe(key, 0.25, by)

## A blow, from the side: whoever throws it and whoever gets it, both in the picture from the wind-up to the hit.
## (From behind the crew, a fox hid his own paws and the hit itself; Duff, Dec 30: "they need combat animations".)
const STRIKE_BACK := 4.3
const FUR := 0.15              # from the middle of a fox to the front of him
const ROOM := Rect2(-4.3, -3.2, 8.6, 9.0)      # where a camera can stand: x and z, clear of the desks and the walls
func shot_strike(key: String, target_key: String, time := 0.3, move := "attack") -> void:
	var a: Dictionary = actors[key]
	var room: bool = not actors.has(target_key)      # it's for all of them: him and the middle of the ring
	var b: Dictionary = actors[target_key] if not room else {"home": FIGHT, "girth": 0.9, "height": 1.6}
	var way: Vector3 = b.home - a.home
	way.y = 0.0
	var gap := way.length()
	way = way.normalized()
	var at: Vector3 = b.home - way * minf(gap * 0.5, b.girth + 0.55)      # between the two when it lands
	at.y = maxf(1.0, b.height * 0.5)
	var lift := 0.0                    # room over him for a leap, his own or over whoever is in the way
	if a.beats != null:
		lift = clampf(maxf(a.beats.facts(move).get("hop", 0.0), 0.0 if room else _over(key, target_key, a.home, at * Vector3(1, 0, 1))) - 0.25, 0.0, 1.1)
	at.y += lift * 0.4
	var back := (STRIKE_BACK if not tall() else 3.3) + maxf(b.height - 1.9, 0.0) * 1.1 + lift * 1.3 + ((1.9 if tall() else 0.9) if room else 0.0)
	var best := Vector3.ZERO
	var least := INF
	var land: Vector3 = b.home - way * minf(gap * 0.7, a.girth + 0.25 + b.girth)      # where he stands as it lands
	for up: float in [0.0, 0.8, 1.6]:                # over their heads, when somebody is in front from every side
		if least < 4.0:
			break
		for k in 24:
			var turn := (30.0 + (k / 2) * 10.0) * (1.0 if k % 2 == 0 else -1.0)      # 30 to 140 degrees round from behind him
			for near: float in [1.0, 0.85]:
				var off: Vector3 = (-way).rotated(Vector3.UP, deg_to_rad(turn)) * back * near
				var eye: Vector3 = at + off + Vector3(0, 0.75 + up, 0)
				var cost: float = (1.0 - near) * 3.0 + absf(absf(turn) - 72.0) / 30.0 + up * 1.5
				var from := Vector2(eye.x, eye.z)
				if not ROOM.has_point(from):
					cost += 2.0 + from.distance_to(from.clamp(ROOM.position, ROOM.end)) * 6.0
				cost += from.distance_to(Vector2(cam_pos.x, cam_pos.z)) * 0.12      # and the camera shouldn't have to fly
				if cost < least:                 # only then is it worth looking along
					cost += 9.0 * _hidden(eye, land, a.height, key, target_key)
				if cost < least and not room:
					cost += 9.0 * _hidden(eye, b.home, b.height, key, target_key)
				if cost < least:
					least = cost
					best = eye
	if _in_the_way(best):
		time = 0.0
	if tall():
		frame(best, at + Vector3(0, 0.1, 0), time, 62)
	else:                              # clear of the crew's cards down the left and the bars along the top
		var right := (at - best).cross(Vector3.UP).normalized()
		frame(best, at - right * 0.4 + Vector3(0, 0.48, 0), time, 62)
	last_shot = func(): if actors.has(key) and (room or actors.has(target_key)): shot_strike(key, target_key, 0.2, move)

## How much of somebody standing at `spot` is behind the others from `eye`, 0 to 1: everybody but the two in it.
func _hidden(eye: Vector3, spot: Vector3, height: float, key: String, target_key: String) -> float:
	var from := Vector2(eye.x, eye.z)
	var to := Vector2(spot.x, spot.z)
	var far := from.distance_to(to)
	var lost := 0.0
	for o in actors:
		var it: Dictionary = actors[o]
		if o == key or o == target_key or not it.root.visible or (it.ko and it.kind == "enemy"):
			continue
		var there := Vector2(it.home.x, it.home.z)
		var ahead := (there - from).dot((to - from) / far)
		if from.distance_to(there) < 0.8:
			lost += 1.0
		if ahead <= 0.0 or ahead >= far - 0.1:
			continue
		var wide: float = it.girth + 0.25 if it.kind == "enemy" else 0.6
		var aside := absf((there - from).cross((to - from) / far))
		if aside > wide:
			continue
		var top: float = eye.y + (it.height - eye.y) * far / ahead      # as high up him as the one in front reaches
		lost += clampf(top / height, 0.0, 1.0) * clampf((wide - aside) / 0.35, 0.0, 1.0)
	return minf(lost, 1.0)

## The camera would fly right across the room, or through somebody: then the shot is a cut.
func _in_the_way(to: Vector3) -> bool:
	if Vector2(to.x - cam_pos.x, to.z - cam_pos.z).length() > 4.2:
		return true
	for k in actors:
		if actors[k].root.visible:
			var body: Vector3 = actors[k].home + Vector3(0, minf(actors[k].height, 1.6), 0)
			if Geometry3D.get_closest_point_to_segment(body, cam_pos, to).distance_to(body) < actors[k].girth + 0.6:
				return true
	return false

## One of the crew on his own, from inside the ring: shutting his guard, or doing something for the others.
func shot_fox(key: String, time := 0.3) -> void:
	var a: Dictionary = actors[key]
	var fwd := (FIGHT - (a.home as Vector3))
	fwd.y = 0.0
	fwd = fwd.normalized().rotated(Vector3.UP, 0.5 if a.home.x * a.home.z > 0.0 else -0.5)
	var at: Vector3 = a.home + Vector3(0, 1.0, 0)
	if _in_the_way(at + fwd * 3.4):
		time = 0.0
	if tall():
		frame(at + fwd * 3.3 + Vector3(0, 0.6, 0), at + Vector3(0, 0.05, 0), time, 56)
	else:
		var right := (-fwd).cross(Vector3.UP).normalized()
		frame(at + fwd * 4.1 + Vector3(0, 0.6, 0), at - right * 0.4 + Vector3(0, 0.46, 0), time, 62)
	last_shot = func(): if actors.has(key): shot_fox(key, 0.2)

## The crew after a win, with the studio's own wall and the trophies behind them.
func shot_party(time := 0.6) -> void:
	if tall():
		frame(Vector3(0.0, 2.1, -1.5), Vector3(0, 1.0, 2.6), time, 68)
	else:
		frame(Vector3(0.65, 2.1, -1.9), Vector3(0.65, 1.35, 2.6), time, 66)
	last_shot = shot_party.bind(0.25)

# ---------------------------------------------------------------- moves
## Each returns how long it takes, so a caller can await a timer of that length.

func hit_stop(seconds := 0.06) -> void:
	if reduced:
		return
	Engine.time_scale = base_speed * 0.08
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = base_speed

## Turns an actor to face a point, the short way round. `keep` also makes it the way it rests.
func face(key: String, point: Vector3, time := 0.18, keep := false) -> void:
	if not actors.has(key) or actors[key].ko:
		return
	var a: Dictionary = actors[key]
	var d: Vector3 = point - a.home
	if Vector2(d.x, d.z).length() < 0.05:
		return
	face_yaw(key, atan2(d.x, d.z), time, keep)

func face_yaw(key: String, yaw: float, time := 0.18, keep := false) -> void:
	var a: Dictionary = actors[key]
	if keep:
		a.rest = yaw
	a.yaw = yaw
	if a.turning != null and a.turning.is_valid():
		a.turning.kill()
	var to: float = a.root.rotation.y + wrapf(yaw - a.root.rotation.y, -PI, PI)
	if time <= 0.0 or reduced:
		a.root.rotation.y = to
		return
	a.turning = create_tween()
	a.turning.tween_property(a.root, "rotation:y", to, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Enemies in the ring have nowhere safe to look. All of them turn to `point`; with no point each one
## goes back to watching the fox nearest to it that nobody else is watching.
func hem_in(point = null, but := "") -> void:
	var foxes := []
	for k in actors:
		if actors[k].kind == "fox" and actors[k].root.visible and not actors[k].ko and actors[k].home.distance_to(FIGHT) < 3.6:
			foxes.append(actors[k].home)
	for k in actors:
		if actors[k].kind != "enemy" or k == but or actors[k].ko or actors[k].down:
			continue
		if point != null:
			face(k, point, 0.3 + Kit.noise(k.hash() % 97) * 0.15, true)
		elif foxes.size() > 0:
			foxes.sort_custom(func(x, y): return x.distance_squared_to(actors[k].home) < y.distance_squared_to(actors[k].home))
			face(k, foxes[0], 0.4, true)
			if foxes.size() > 1:
				foxes.remove_at(0)

## A fox (or enemy) runs at `target` and strikes, then goes back to its own spot. It lands on its own side
## of the target, just clear of it, and jumps anyone standing in the way. `move` is which of a fox's own blows it is
## (fight_book.gd): "attack", "skill", "smash", or "all", which goes for the middle of the ring and hits everybody.
## `late` holds him back a little, so that two foxes land together. Returns the moment of impact.
func lunge(key: String, target_key: String, kind := "melee", move := "attack", late := 0.0) -> float:
	var a: Dictionary = actors[key]
	var from: Vector3 = a.home
	var fwd := Vector3(sin(a.yaw), 0, cos(a.yaw))
	var own: bool = a.beats != null and not reduced and kind == "melee"
	var to: Vector3 = actors[target_key].home if actors.has(target_key) else from + fwd * 2.0
	if own and move == "all":
		to = FIGHT
	var dir := to - from
	dir.y = 0
	var gap: float = dir.length()
	dir = dir.normalized()
	var far := gap * 0.12
	if kind == "melee":
		far = maxf(gap * 0.3, gap - a.girth - 0.25 - (actors[target_key].girth if actors.has(target_key) else 0.4))
	face(key, to, 0.1)
	if a.rig != null and actors.has(target_key) and kind == "melee":      # so that what it hits with is what touches him
		far = clampf(gap - FUR - a.rig.reach("heavy" if move == "heavy" else "attack"), gap * 0.06, gap - a.girth * 0.55 - 0.3)
	if own:
		return _strike(key, target_key, move, dir, far, late)
	var go := from + dir * far
	var over := _over(key, target_key, from, go)
	pose(key, "reach" if kind == "melee" else "point", "angry")
	var t := create_tween()
	t.tween_property(a.root, "position", from - dir * 0.25 + Vector3(0, 0.05, 0), 0.12).set_trans(Tween.TRANS_SINE)
	t.tween_method(_leap.bind(a.root, from - dir * 0.25, go, over), 0.0, 1.0, 0.16).set_trans(Tween.TRANS_EXPO if over == 0.0 else Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(a.root, "position", go, 0.06)
	t.tween_callback(func(): pose(key, "stamp_down" if kind == "melee" else "present"))
	t.tween_interval(0.22)
	t.tween_method(_leap.bind(a.root, go, from, over), 0.0, 1.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		pose(key, "")
		_calm(key)
		if a.has("rest") and not a.ko:
			face_yaw(key, a.rest, 0.25))
	if a.rig != null:
		a.rig.act("heavy" if move == "heavy" else "attack")
	return 0.34   # the moment of impact

## A fox's own blow. He plants, winds up, leaves the floor, lands and lets go; his spot only travels while his paws
## are in the air, so nothing slides.
func _strike(key: String, target_key: String, move: String, dir: Vector3, far: float, late: float) -> float:
	var a: Dictionary = actors[key]
	var f: Dictionary = a.beats.facts(move)
	var from: Vector3 = a.home
	var go: Vector3 = from + dir * (f.get("reach", 0.0) if move == "all" else far - f.get("near", 0.0))
	var over := maxf(_over(key, target_key, from, go) if move != "all" else 0.0, f.hop)
	if a.trip != null and a.trip.is_valid():
		a.trip.kill()
	a.free = clock + late + f.len
	a.trip = create_tween()
	if late > 0.0:
		a.trip.tween_interval(late)
	a.trip.tween_callback(func(): _beat(key, move, "angry"))
	a.trip.tween_interval(f.go[0])
	a.trip.tween_callback(dust.bind(from, 4))
	a.trip.tween_method(_leap.bind(a.root, from, go, over), 0.0, 1.0, f.go[1] - f.go[0])
	a.trip.tween_callback(dust.bind(go, 6))
	a.trip.tween_interval(f.back[0] + 0.03 - f.go[1])
	a.trip.tween_method(_leap.bind(a.root, go, from, maxf(over * 0.6, 0.16)), 0.0, 1.0, f.back[1] - f.back[0] - 0.03)
	a.trip.tween_callback(func():
		dust(from, 3)
		_calm(key)
		if a.has("rest") and not a.ko:
			face_yaw(key, a.rest, 0.25))
	return late + f.hit

## When a fox's blow lands, and how long until he is back in his place and ready again.
func hits_at(key: String, move: String) -> float:
	var a: Dictionary = actors[key]
	return a.beats.facts(move).hit if a.beats != null and not reduced else 0.34

func busy_for(key: String) -> float:
	return maxf(0.0, actors[key].free - clock)

## The move is over: his face goes back to resting, unless he is down or out.
func _calm(key: String) -> void:
	var a: Dictionary = actors.get(key, {})
	if a.get("act") != null and not a.down and not a.ko:
		a.act.mood("")

func _leap(k: float, node: Node3D, from: Vector3, to: Vector3, high: float) -> void:
	if is_instance_valid(node):
		node.position = from.lerp(to, k) + Vector3(0, 4.0 * maxf(high, 0.06) * k * (1.0 - k), 0)

## How high a leap from one point to another has to go to clear whoever is between them.
func _over(key: String, target_key: String, from: Vector3, to: Vector3) -> float:
	var high := 0.0
	for k in actors:
		var b: Dictionary = actors[k]
		if k == key or k == target_key or b.kind != "enemy" or b.ko or not b.root.visible:
			continue
		var near := Geometry3D.get_closest_point_to_segment(b.home, from, to)
		if near.distance_to(b.home) < b.girth + 0.3:
			high = maxf(high, b.height * 1.1)
	return high

## A spell-like move: wind-up pose and a hop, a ring of the move's colour.
func cast(key: String, color: Color, clip := "cast", move := "help") -> float:
	var a: Dictionary = actors[key]
	if a.rig != null:
		a.rig.act(clip)
		if clip != "cast":                      # it does its own jumping
			var after := create_tween()
			after.tween_interval(0.38 if clip == "big" else 0.0)
			after.tween_callback(func():
				ring_burst(a.root.position + Vector3(0, 0.05, 0), color, 3.0 if clip == "big" else 1.4)
				if clip == "big":
					dust(a.home, 10)
					shake = maxf(shake, 0.9))
			return 0.38
	if _beat(key, move, "happy"):
		var f: Dictionary = a.beats.facts(move)
		a.free = clock + f.len
		var then := create_tween()
		then.tween_interval(f.hit)
		then.tween_callback(ring_burst.bind(a.root.position + Vector3(0, 0.05, 0), color, 1.4))
		then.tween_interval(f.len - f.hit)
		then.tween_callback(_calm.bind(key))
		return f.hit
	pose(key, "point_up" if Kit.noise(int(clock * 10)) < 0.5 else "arms_up", "angry")
	var t := create_tween()
	if reduced:
		t.tween_interval(0.38)
	else:
		t.tween_property(a.root, "position", a.home + Vector3(0, 0.35, 0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(a.root, "position", a.home, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.25)
	t.tween_callback(func():
		pose(key, "")
		_calm(key))
	ring_burst(a.root.position + Vector3(0, 0.05, 0), color, 1.4)
	return 0.38

## Taking a hit: a flinch backwards, a twist, sparks; `big` for weak hits and crits. `soft` is a blow he has the
## measure of. The flinch is away from `by`, whoever landed it.
func flinch(key: String, color: Color, big := false, by := "", soft := false) -> void:
	var a: Dictionary = actors[key]
	var away := Vector3(sin(a.yaw), 0, cos(a.yaw)) * -1.0
	if actors.has(by) and by != key and actors[by].home.distance_to(a.home) > 0.1:
		away = (a.home - actors[by].home).normalized()
	var back := away * 0.35 * (1.6 if big else 1.0)
	# One who is down or out stays as he lies: the shove and the sparks say it.
	var lying: bool = a.beats != null and a.beats.clip in ["down", "ko"] and (a.down or a.ko)
	var shut: bool = soft or guarding(key)
	if a.beats != null:
		a.beats.keep = guarding(key)      # a blow he only shrugs off doesn't leave his guard up for the next one
	var own: bool = lying or (a.beats != null and _beat(key, "block" if shut else ("stagger" if big else "hit"), "angry" if shut else "worried"))
	if not own:
		pose(key, "recoil" if not guarding(key) else "cross", "worried" if not guarding(key) else "angry")
	if a.trip != null and a.trip.is_valid():
		a.trip.kill()
	var t := create_tween()
	a.trip = t
	if own and not lying:
		# He is shoved, keeps his feet, and steps back up.
		back *= 0.5 if shut else 0.9
		t.tween_property(a.root, "position", a.home + back, 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.12)
		t.tween_property(a.root, "position", a.home, 0.56 if big else 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		dust(a.home, 5 if big else 3)
	else:
		t.tween_property(a.root, "position", a.home + back, 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.tween_property(a.root, "position", a.home, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		if not own:
			pose(key, "slump" if a.down else ("cross" if guarding(key) else ""))
		_calm(key))
	if a.rig != null:
		a.rig.act("shrug" if soft else ("stagger" if big else "hit"))
	var at := chest(key)
	if actors.has(by) and by != key:              # on the side it came from; a fox's, where his paw is
		at += (actors[by].root.global_position - a.root.global_position).normalized() * a.girth * 0.7
		var paw = _paw(by)
		if paw != null and paw.distance_to(at) < 1.4:
			at = paw
	burst(at, color if not shut else Color("#e9dcc0"), big)
	sparks(at, color, 14 if big else 8)
	shake = maxf(shake, 0.7 if big else 0.35)

## An enemy does something about it without being shoved: a blow that did nothing, or one it liked, or good news.
func react(key: String, clip: String) -> void:
	if actors[key].rig != null:
		actors[key].rig.act(clip)

## It stands there holding a big one, until it lets go or is knocked out of it.
func wind_up(key: String) -> void:
	if actors[key].rig != null:
		actors[key].rig.wind_up()

## Nobody is left to stop them.
func gloat() -> void:
	for k in actors:
		if actors[k].rig != null and not actors[k].ko:
			actors[k].rig.cheer()

## A move with nothing to land: the baton, a Scan. In reduced motion it is the pose he had for it before.
func gesture(key: String, move: String, still: String, mood := "") -> void:
	quiet = 0.0
	if not _beat(key, move, mood):
		pose(key, still, mood)

## Shut up tight until his next turn.
func guard(key: String) -> void:
	actors[key].shut = true
	if not _beat(key, "guard", "angry"):
		pose(key, "cross")

func guarding(key: String) -> bool:
	return actors[key].shut

func open_up(key: String) -> void:
	if guarding(key):
		actors[key].shut = false
		if actors[key].beats.clip in ["guard", "block"]:
			actors[key].beats.end()
		if actors[key].act.pose_name == "cross":      # reduced motion's guard is a pose
			pose(key, "")
		_calm(key)

func knock_down(key: String) -> void:
	var a: Dictionary = actors[key]
	a.down = true
	a.shut = false
	if a.kind == "fox":
		if not _beat(key, "down", "worried"):
			pose(key, "slump", "worried")
			_tip(a, -0.32, 0.25, Tween.TRANS_BOUNCE)
	else:
		a.rig.act("down")
	_stars(a, true)

func stand_up(key: String) -> void:
	var a: Dictionary = actors[key]
	a.down = false
	_stars(a, false)
	if a.kind == "fox":
		_tip(a, 0.0, 0.35)
		if not _beat(key, "rise", ""):
			pose(key, "")
		_calm(key)
	else:
		a.rig.rise()

## Leans a fox back (down, out) or up again. Reduced motion: he is simply that way.
func _tip(a: Dictionary, to: float, time: float, how := Tween.TRANS_BACK) -> void:
	if reduced:
		a.root.rotation.x = to
		return
	create_tween().tween_property(a.root, "rotation:x", to, time).set_trans(how).set_ease(Tween.EASE_OUT)

func _stars(a: Dictionary, on: bool) -> void:
	if a.stars != null:
		a.stars.queue_free()
		a.stars = null
	if not on:
		return
	var s := Node3D.new()
	a.root.add_child(s)
	s.position = Vector3(0, a.height + 0.15 if a.kind == "fox" else a.height * 0.6, 0)      # over an enemy that is lying down
	for k in 4:
		var ang := TAU * k / 4.0
		Kit.star(s, 0.11, Vector3(cos(ang) * 0.32, 0, sin(ang) * 0.32)).rotation.y = -ang + PI / 2.0
	a.stars = s

func knock_out(key: String) -> void:
	var a: Dictionary = actors[key]
	a.ko = true
	a.shut = false
	_stars(a, false)
	if a.kind == "fox":
		if not _beat(key, "ko", "worried"):
			pose(key, "slump", "worried")
			_tip(a, -0.55, 0.4, Tween.TRANS_BOUNCE)
	else:
		# It goes down its own way, then what is left of it folds into the floor.
		var last: float = a.rig.lasts("fold" if a.rig.down else "ko")
		a.rig.act("ko")
		sparks(chest(key), Color("#ffe9c4"), 16)
		var t := create_tween()
		t.tween_interval(last)
		t.tween_property(a.rig, "scale", Vector3(1.15, 0.05, 1.15), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): a.root.visible = false)
		ring_burst(a.root.position, Color("#ffe9c4"), 2.0)

func revive(key: String) -> void:
	var a: Dictionary = actors[key]
	a.ko = false
	a.down = false
	a.root.visible = true
	_tip(a, 0.0, 0.4)
	if not _beat(key, "revive", "happy"):
		pose(key, "hero", "happy")
	ring_burst(a.root.position, Color("#8fe3b4"), 1.5)

## Claude's outage: he stops where he stands, gray, until he is switched on again.
func switch_off(key: String, on: bool) -> void:
	var a: Dictionary = actors[key]
	if on:
		a.beats.reset()
		a.act.apply(0.0)
	a.act.freeze(on)
	Wardrobe.gray(a.mover.skel.get_parent(), on)

## He came back as Fable: his third eye is lit.
func light_eye(key: String, on: bool) -> void:
	var a: Dictionary = actors[key]
	var was: Node = a.mover.skel.get_node_or_null("lit_eye")
	if was != null:
		was.name = "gone"
		was.queue_free()
	if on:
		var eye := Wardrobe.lit_eye(a.mover.skel)
		eye.name = "lit_eye"

func heal_fx(key: String) -> void:
	if reduced:      # the number says it
		return
	var a: Dictionary = actors[key]
	for k in 10:
		var b := Kit.ball(fx, 0.05, a.root.position + Vector3(Kit.noise(k, 1) - 0.5, 0.2, Kit.noise(k, 2) - 0.5), Color("#8fe3b4"), 2.0)
		var t := b.create_tween()
		t.tween_property(b, "position:y", 2.2, 0.8 + Kit.noise(k, 3) * 0.4).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(b, "scale", Vector3.ZERO, 0.9)
		t.tween_callback(b.queue_free)

func hop(key: String) -> void:
	if reduced:
		return
	var a: Dictionary = actors[key]
	var t := create_tween()
	t.tween_property(a.root, "position", a.home + Vector3(0, 0.4, 0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(a.root, "position", a.home, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## Walks an actor to a new home: a fox with a walk of its own steps there, anyone else goes with a stepping bob.
func stroll(key: String, to: Vector3, yaw: float, time := 0.9) -> void:
	var a: Dictionary = actors[key]
	var from: Vector3 = a.root.position
	a.home = to
	a.yaw = yaw
	if reduced:                          # reduced motion: he is simply there
		a.root.position = to
		face_yaw(key, yaw, 0.0, true)
		return
	var way := to - from
	var steps: bool = a.mover is RigMover and a.mover.walk_clip != "" \
		and way.normalized().dot(Vector3(sin(yaw), 0, cos(yaw))) > 0.5
	var t := create_tween().set_parallel(true)
	t.tween_method(func(k: float):
		var p := from.lerp(to, k)
		if steps:
			# A sine ease covers the ground at this pace; the walk clip is hurried or slowed to match it.
			a.mover.carried = sqrt(maxf(k * (1.0 - k), 0.0)) * PI * way.length() / time if k < 1.0 else 0.0
		else:
			p.y = absf(sin(k * PI * maxf(2.0, from.distance_to(to) * 2.5))) * 0.07
		a.root.position = p, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	face_yaw(key, yaw, minf(0.35, time), true)

## The Harness and a fox trade places round the outside of the ring, never through the middle of it, each in
## a lane of their own: they pass shoulder to shoulder, not through each other.
func swap_places(a_key: String, b_key: String) -> void:
	var a: Dictionary = actors[a_key]
	var b: Dictionary = actors[b_key]
	var ah: Vector3 = a.home
	var ay: float = a.get("rest", a.yaw)
	go_round(a_key, b.home, b.get("rest", b.yaw), 0.6, LANE)
	go_round(b_key, ah, ay, 0.6, LANE)

## The path bows out round whoever stands between, and `lane` is how far to its own right it keeps.
const LANE := 0.5
const BOW := 0.55
func go_round(key: String, to: Vector3, yaw: float, time := 0.6, lane := 0.0) -> void:
	var a: Dictionary = actors[key]
	var p: Vector3 = a.root.position - FIGHT
	var q := to - FIGHT
	var a0 := atan2(p.x, p.z)
	var turn := wrapf(atan2(q.x, q.z) - a0, -PI, PI)
	var r0 := Vector2(p.x, p.z).length()
	var r1 := Vector2(q.x, q.z).length()
	var on := func(k: float) -> Vector3:
		var ang := a0 + turn * k
		var r := lerpf(r0, r1, k) + sin(k * PI) * BOW * minf(absf(turn), 1.0)
		return FIGHT + Vector3(sin(ang) * r, 0, cos(ang) * r)
	a.home = to
	if reduced:
		a.root.position = to
		face_yaw(key, yaw, 0.0, true)
		return
	var t := create_tween()
	t.tween_method(func(k: float):
		var ahead: Vector3 = (on.call(minf(k + 0.01, 1.0)) - on.call(maxf(k - 0.01, 0.0))).normalized()
		a.root.position = on.call(k) + ahead.cross(Vector3.UP) * lane * sin(k * PI) + Vector3(0, absf(sin(k * PI * 5.0)) * 0.08, 0),
		0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	face_yaw(key, yaw, time, true)

## The crew closes in: each fox starts a few steps outside its corner and walks in to it.
func close_in(keys: Array, time := 1.0) -> void:
	for key in keys:
		var a: Dictionary = actors[key]
		var at: Vector3 = a.home
		var out := (at - FIGHT).normalized() * 0.85
		a.root.position = at + out
		stroll(key, at, a.yaw, time)

## After a win: a cut to the crew landing in a line for the picture. (Walking there took them through the camera.)
func line_up(keys: Array) -> void:
	for k in keys.size():
		var a: Dictionary = actors[keys[k]]
		var out: bool = a.ko
		var fell: float = a.root.rotation.x
		place(keys[k], PARTY_SPOTS[k % 4], PI)
		a.ko = out
		if out:
			if _beat(keys[k], "ko", "worried"):
				a.beats.at = a.beats.length      # he was lying there already
			else:
				a.root.rotation.x = fell
				pose(keys[k], "slump", "worried")
		else:
			_stars(a, false)
			if not _beat(keys[k], "win", "happy"):
				a.act.mood("happy")
	shot_party(0.0)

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

## Where it lands: a flash with points, gone in a blink. Bigger when it matters.
func burst(at: Vector3, color: Color, big := false) -> void:
	if reduced:
		return
	for k in 2:
		var s := MeshInstance3D.new()
		s.mesh = Swoosh.star(9 if k == 0 else 7, 0.34)
		s.material_override = Swoosh.paint(color.lightened(0.25) if k == 0 else Color("#fff6e0"), true)
		s.position = at
		s.rotation.z = clock * 7.0 + k
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(s)
		var size := (1.2 if big else 0.75) * (1.0 if k == 0 else 0.55)
		s.scale = Vector3.ONE * size * 0.35
		var t := s.create_tween()
		t.tween_property(s, "scale", Vector3.ONE * size, 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.04)
		t.tween_property(s, "scale", Vector3.ONE * size * 1.25, 0.16)
		t.parallel().tween_property(s.material_override, "albedo_color:a", 0.0, 0.16)
		t.tween_callback(s.queue_free)

## Puffs off the rug where paws leave it or land.
func dust(at: Vector3, n := 4) -> void:
	if reduced:
		return
	for k in n:
		var p := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size = Vector2.ONE * 0.42
		p.mesh = card
		var m := Swoosh.paint(Color(0.80, 0.70, 0.56, 0.34), false)
		m.albedo_texture = _soft_disc()
		p.material_override = m
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(p)
		var ang := TAU * (k + Kit.noise(k, 11)) / n
		var out := Vector3(cos(ang), 0, sin(ang))
		p.position = at + out * 0.16 + Vector3(0, 0.1, 0)
		p.scale = Vector3.ONE * 0.4
		var t := p.create_tween().set_parallel(true)
		t.tween_property(p, "position", at + out * (0.5 + Kit.noise(k, 12) * 0.25) + Vector3(0, 0.22, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(p, "scale", Vector3.ONE * 1.3, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(m, "albedo_color:a", 0.0, 0.45)
		t.chain().tween_callback(p.queue_free)

## Where the paw or foot a fox is striking with has got to; null when he isn't striking.
func _paw(key: String) -> Variant:
	var a: Dictionary = actors[key]
	if a.beats == null or a.beats.clip == "" or a.beats.facts(a.beats.clip).get("trail", []).is_empty():
		return null
	var skel: Skeleton3D = a.mover.skel
	var b := skel.find_bone(a.beats.facts(a.beats.clip).trail[-1][0])
	var at: Transform3D = skel.global_transform * skel.get_bone_global_pose(b)
	return at.origin + (at.origin - (skel.global_transform * skel.get_bone_global_pose(skel.get_bone_parent(b))).origin).normalized() * 0.12

## What a paw draws in the air while it strikes, in the colour of the move.
func _trail(a: Dictionary) -> void:
	if a.beats.clip == "" or reduced:
		return
	var f: Dictionary = a.beats.facts(a.beats.clip)
	for tr in f.get("trail", []):
		# Not on the way in: a paw that is only being carried there would leave a sheet across the room.
		if a.beats.at < (tr[1] if f.hop > 0.25 else maxf(tr[1], f.go[1] + 0.02)) or a.beats.at > tr[2]:
			continue
		var id: String = "%s %s %.2f" % [a.key, tr[0], tr[1]]
		var s = swooshes.get(id)
		if not is_instance_valid(s) or s.closed:
			s = Swoosh.new()
			fx.add_child(s)
			s.begin(a.get("trail_color", Color("#ffe2a8")), 0.17 if tr[0].begins_with("hand") else 0.24)
			swooshes[id] = s
		var skel: Skeleton3D = a.mover.skel
		var at: Transform3D = skel.global_transform * skel.get_bone_global_pose(skel.find_bone(tr[0]))
		var root_bone := skel.find_bone(tr[0].replace("hand", "lowerarm").replace("foot", "calf"))
		var from: Vector3 = skel.global_transform * skel.get_bone_global_pose(root_bone).origin
		s.add(at.origin, (at.origin - from).normalized())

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
	if reduced:
		r.scale = Vector3(size, 1, size) * 2.0
	else:
		t.tween_property(r, "scale", Vector3(size, 1, size) * 2.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "albedo_color:a", 0.0, 0.45)
	t.chain().tween_callback(r.queue_free)

## A number or a word that pops out of a hit and floats up. Reduced motion: it is there, then it fades.
func number(at: Vector3, text: String, color: Color, px := 72) -> void:
	var l := Kit.sign(fx, text, at, px, color, preload("res://fonts/FreeSansBoldOblique.ttf"))
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_size = 18
	var t := l.create_tween()
	if reduced:
		t.tween_interval(0.7)
		t.tween_property(l, "modulate:a", 0.0, 0.35)
		t.tween_callback(l.queue_free)
		return
	l.scale = Vector3.ONE * 0.3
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
		t.tween_property(a.root, "position", center + (a.home - center).normalized() * 0.6, 0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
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
			actors[k].beats.ready(actors[k].fights and not on)
			if on:
				var clip: String = actors[k].beats.clip
				actors[k].beats.reset()
				if clip != "" and (actors[k].down or actors[k].ko):
					pose(k, "slump", "worried")
					_tip(actors[k], -0.55 if actors[k].ko else -0.32, 0.0)
				elif guarding(k):
					pose(k, "cross", "angry")
		if actors[k].rig != null:
			actors[k].rig.still = on
