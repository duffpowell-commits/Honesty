extends Node3D
## The studio: one oak office that the whole episode happens in. It starts tidy; every mistake
## leaves something on the floor; the cabinet on the right is where the trouble comes from. This
## node owns the room, the four foxes (walking on the fox_walk crew), the camera and the three
## things the team faces: the gray patties, the build board that says everything passed, the Drift
## Hydra, the backlog that crawls out in waves, the Scope Creep. It shows what it is told; the
## rules live in rules.gd.

const Foe = preload("res://campaign/foe.gd")
const FoxCrew = preload("res://fox_walk/fox_crew.gd")
const Acting = preload("res://episode/acting.gd")
const Kit = preload("res://episode/kit.gd")
const Wardrobe = preload("res://episode/wardrobe.gd")
const Rules = preload("res://episode/rules.gd")
const VigMover = preload("res://fox_walk/vig_mover.gd")
## The four foxes are the hand-built models the campaign uses (cast/hand/README.md), on the approved rigs' own
## 25 bones. Vig keeps his pilot mover and its walk; the other three stand on their talking clip and cut
## between spots until the studio's walk clips land (fox_walk/rig_mover.gd). Index -> model, as in NAMES.
## CAST[0] stays for anything that reads the old cast model.
const VIG_RIG := preload("res://cast/hand/vig.glb")
const RigMover = preload("res://fox_walk/rig_mover.gd")
const Place = preload("res://sets/place.gd")
const FoxMover = preload("res://fox_walk/fox_mover.gd")
const RIGS := {1: preload("res://cast/hand/blitzo.glb"), 2: preload("res://cast/hand/torque.glb"),
	3: preload("res://cast/hand/claude.glb")}
## Fable is rigged to the cast skeleton, so with Claude on his approved rig Fable copies a hidden cast
## Claude that stands where Claude stands, and the acting is mirrored onto it while Fable shows.
var fable_driver: Node3D
var fable_act: RefCounted
var grays := {}             # mesh -> its gray "switched off" materials, by surface
const NAMES := ["vig", "blitzo", "torque", "claude"]
const CAST := [preload("res://cast/vig.glb"), preload("res://cast/blitzo.glb"),
	preload("res://cast/torque.glb"), preload("res://cast/claude.glb")]
const GAIT := [preload("res://cast/gait/vig.res"), preload("res://cast/gait/blitzo.res"),
	preload("res://cast/gait/torque.res"), preload("res://cast/gait/claude.res")]
const RIGHT := PI / 2          # yaw that faces +X, where the cabinet is
const CAB := Vector3(3.2, 0, -0.45)
const TABLE := Vector3(1.75, 0, 0.35)
const SLOTS := [Vector3(2.0, 2.0, -1.2), Vector3(1.4, 1.55, 0.0), Vector3(1.95, 1.05, 1.05)]      # where the Creep holds its three cards
const HEADS_AT := [Vector3(0.95, 2.0, -1.2), Vector3(1.2, 1.4, 0.3), Vector3(1.75, 0.95, 1.35)]   # where the Hydra's heads hang
## Camera set-ups: where it stands, what it looks at, field of view.
static var SHOTS := {
	"office": [Vector3(0.1, 2.5, 7.4), Vector3(0.1, 1.1, -0.4), 40.0],
	"desk_row": [Vector3(-0.4, 1.8, 3.4), Vector3(-0.2, 1.25, -1.2), 42.0],
	"plate": [Vector3(0.5, 1.55, 2.6), Vector3(0.9, 1.15, -0.1), 34.0],
	"lunch": [Vector3(1.55, 2.15, 2.35), Vector3(1.75, 1.5, 0.3), 34.0],      # the table alone: both patties, both signs
	"claude": [Vector3(0.2, 1.6, 2.1), Vector3(1.2, 1.35, -0.3), 36.0],
	"cabinet": [Vector3(1.2, 1.5, 3.4), Vector3(3.0, 1.0, -0.4), 34.0],
	"cabinet_low": [Vector3(1.6, 0.6, 2.4), Vector3(3.0, 1.2, -0.5), 40.0],
	"battle": [Vector3(0.45, 2.15, 6.3), Vector3(0.45, 1.2, -0.1), 38.0],
	"party": [Vector3(-0.2, 1.7, 3.9), Vector3(-1.1, 1.2, 0.1), 36.0],
	"threat": [Vector3(0.4, 1.7, 3.6), Vector3(2.2, 1.5, -0.2), 40.0],
	"act": [Vector3(0.7, 1.65, 3.6), Vector3(1.45, 1.3, 0.1), 38.0],
	"hero": [Vector3(0.1, 1.0, 3.3), Vector3(-0.6, 1.35, 0.2), 44.0],
	"door": [Vector3(-0.8, 1.6, 2.6), Vector3(-2.4, 1.3, 0.9), 38.0],
	"finale": [Vector3(0.7, 1.5, 6.0), Vector3(0.7, 1.4, -0.1), 38.0],
	"label": [Vector3(-0.2, 1.6, -0.35), Vector3(2.9, 1.22, 0.3), 36.0],
	"ending": [Vector3(0.6, 2.0, 5.6), Vector3(0.9, 1.15, -0.3), 36.0],
}
const TALK_DISTANCES := [1.5, 1.8, 2.1]     # metres from a speaker's face a talk_shot may stand
const TALK_HALF_VIEW := 27.0   # degrees: about half a talk_shot's picture across, on a wide screen
const BOARD := Vector3(2.05, 0, 0.1)        # the build board is wheeled in where the patty table stood
const SLATE := Rect2(-1.25, 0.55, 2.5, 1.9)  # its dark face, in its own metres: nothing is written past it
const LIGHTS := {"green": Color("#3fd97f"), "red": Color("#ff5a4a"), "fixed": Color("#ffb432"), "proven": Color("#3fd97f")}
## The backlog: the campaign's own enemies (foes/), scaled to MOB_HEIGHT.
const MOB_HEIGHT := {"tick": 0.5, "leech": 1.15, "brute": 1.75}
## The small ones climb into the studio's IN tray, which stands at a height a phone can see over
## the talk strip; the fourth Tick stands on two others. The Brute is too big for it.
const INBOX := Vector3(1.4, 0, 0.55)
const INBOX_TOP := 1.05
const TICK_SPOTS := [Vector3(1.13, 1.05, 0.55), Vector3(1.58, 1.05, 0.55), Vector3(2.03, 1.05, 0.55), Vector3(1.35, 1.43, 0.55)]
const LEECH_SPOT := Vector3(0.73, 1.05, 0.5)
const BRUTE_SPOT := Vector3(2.95, 0, 0.45)
const TAG_COLORS := [Color("#f0843c"), Color("#ff6a5c"), Color("#c7ccd6"), Color("#e39a5a")]
const SCRAPS := [Color("#f2e6ba"), Color("#e9cd9f"), Color("#d6f0e6"), Color("#f7b7a3"), Color("#cfd8ff")]
const JUNK := [Color("#f2e6ba"), Color("#3fb37f"), Color("#e9695f"), Color("#5b6ee1"), Color("#f2bf73"), Color("#8f9aa8"),
	Color("#c98bd9")]

var crew: Node3D
var tags: Array = []           # a name over each fox, shown during an incident
var acts: Array = []           # Acting, by fox index
var fable_kit := {}
var cam := Camera3D.new()
var cam_pos := Vector3.ZERO
var cam_look := Vector3.ZERO
var cam_tween: Tween
var cam_fov := 40.0
var aspect := 1.78          # of the picture the stage is drawn into
var lift := 0.0             # metres the picture is raised, to clear the command bar
var shake := 0.0
var reduced := false
var clock := 0.0
var chaos_items: Array = []    # [node, home transform]
var chaos_shown := 0
var cabinet := Node3D.new()
var drawers: Array = []        # Node3D, bottom to top
var drawer_open: Array[float] = [0.0, 0.0, 0.0]
var drawer_goal: Array[float] = [0.0, 0.0, 0.0]
var rattle := 0.0
var printer: Node3D
var table := Node3D.new()
var patties: Array = []        # [{glint, sear, tag, wet}]
var brief_sheet: MeshInstance3D
var hydra := Node3D.new()
var necks: Array = []          # one dictionary per head
var creep := Node3D.new()
var creep_face := Node3D.new()
var creep_arms: Array = []
var creep_size := 0.0
var creep_goal := 0.0
var cards: Array = []          # the three ticket cards
var board := Node3D.new()
var board_sub: Label3D
var lights: Array = []         # one per check: {lamp, note, tag, seal}
var board_stamps: Array = []
var mob_nodes := {}            # mob id -> {node, kind, home, out, phase, jolt, spot}
var inbox := Node3D.new()
var graves := {}               # mob id -> where it was, for the word that pops when it goes
var offline_sign: Label3D
var draper: Node3D
var qa_label: Node3D
var paint: StandardMaterial3D
var gray_paint: StandardMaterial3D
var bursts: Array = []
var lamp: OmniLight3D
var room_set: Node3D

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#17151d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e7d8d2")
	env.ambient_light_energy = 0.9
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_sun(Vector3(-42, -32, 0), Color("#ffe0b5"), 1.55)
	_sun(Vector3(-24, 150, 0), Color("#9fcfef"), 1.1)
	add_child(cam)
	cam.current = true
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cut("office")
	_room()
	_cabinet()
	_table()
	_cast()
	_board()
	_inbox()
	_hydra()
	_creep()
	_chaos()
	_extras()

func _sun(angles: Vector3, tint: Color, energy: float) -> void:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = angles
	s.light_color = tint
	s.light_energy = energy
	add_child(s)

# ---------------------------------------------------------------- the room

func _room() -> void:
	# The same studio the campaign fights in, on this smaller stage: floor, walls, and each fox's own
	# things along them (tools/sets/prologue.py). Marks, boards, cabinet and cuts are where they were.
	room_set = Place.new()
	add_child(room_set)
	room_set.build("prologue")
	# The studio's mark, framed over Torque's board: the exact splash art.
	var frame := Kit.box(self, Vector3(0.86, 0.86, 0.05), Vector3(3.2, 2.25, -2.74), Color("#5c3b2a"))
	Kit.picture(frame, Wardrobe.LOGO, Vector2(0.76, 0.76), Vector3(0, 0, 0.03))
	Kit.sign(self, "3i’d Fox Studios", Vector3(3.2, 1.68, -2.72), 40, Color("#f2bf73"), Kit.TITLE_FONT, false)
	lamp = OmniLight3D.new()
	lamp.light_color = Color("#ffcf8a")
	lamp.light_energy = 0.0
	lamp.omni_range = 4.0
	lamp.position = CAB + Vector3(-0.9, 1.6, 0.2)
	add_child(lamp)

func _cabinet() -> void:
	add_child(cabinet)
	cabinet.position = CAB
	cabinet.rotation.y = -PI / 2      # its front (+Z of the model) faces the room
	printer = preload("res://models/scope-printer.glb").instantiate()
	cabinet.add_child(printer)
	# The model's pastels were picked for the old cream room; in lamp light they glared.
	for part in printer.find_children("*", "MeshInstance3D", true, false):
		for k in part.mesh.get_surface_count():
			var was: Material = part.get_active_material(k)
			if was is BaseMaterial3D:
				var m: BaseMaterial3D = was.duplicate()
				m.albedo_color = Color(m.albedo_color.r * 0.6, m.albedo_color.g * 0.55, m.albedo_color.b * 0.52, m.albedo_color.a)
				part.set_surface_override_material(k, m)
	for i in 3:
		var d := Node3D.new()
		cabinet.add_child(d)
		d.position = Vector3(0, 0.2 + i * 0.32, 0.5)
		Kit.box(d, Vector3(1.1, 0.27, 0.06), Vector3(0, 0, 0.03), Color("#a34a38"))
		Kit.box(d, Vector3(0.34, 0.045, 0.05), Vector3(0, 0.02, 0.08), Color("#c9a35a"))
		Kit.box(d, Vector3(1.02, 0.2, 0.5), Vector3(0, -0.02, -0.25), Color("#3a2a33"))
		drawers.append(d)
	qa_label = Node3D.new()
	drawers[2].add_child(qa_label)
	qa_label.position = Vector3(0.1, -0.01, 0.112)     # slapped on over the handle
	Kit.box(qa_label, Vector3(0.7, 0.25, 0.006), Vector3.ZERO, Color("#f7f2df"))
	var words := Kit.sign(qa_label, "QA: WORKING\nAS INTENDED", Vector3(0, 0, 0.006), 22, Color("#7a1f2b"), Kit.MONO_FONT, false)
	words.outline_size = 0
	words.pixel_size = 0.0037
	qa_label.rotation.z = -0.09
	qa_label.hide()

func drawer_point(i: int, out := 0.6) -> Vector3:
	return cabinet.to_global(Vector3(0, 0.2 + i * 0.32, 0.5 + out))

func open_drawer(i: int, amount: float) -> void:
	drawer_goal[i] = amount
	if reduced:
		drawer_open[i] = amount

func rattle_cabinet(strength: float) -> void:
	rattle = 0.0 if reduced else strength

# ---------------------------------------------------------------- the cast

func _cast() -> void:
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
	gray_paint = paint.duplicate()
	gray_paint.albedo_color = Color(0.42, 0.44, 0.5)
	crew = FoxCrew.new()
	crew.auto_drive = false
	add_child(crew)
	# Where everyone stands: at their desks, and in line when something comes out of the cabinet.
	var desks := [Vector3(-2.3, 0, -1.15), Vector3(-2.35, 0, 0.9), Vector3(0.1, 0, -1.15), Vector3(2.0, 0, -1.2)]
	# A diagonal, back-left to front-right, so the camera sees all four faces.
	# Vig, Blitzo, Torque, Claude: the same order as their buttons.
	var lines := [Vector3(-2.9, 0, -1.0), Vector3(-2.0, 0, -0.3), Vector3(-1.1, 0, 0.4), Vector3(-0.2, 0, 1.1)]
	var row := [Vector3(-0.55, 0, -0.7), Vector3(-1.1, 0, 0.75), Vector3(0.55, 0, -0.55), Vector3(0.05, 0, 0.9)]
	for i in 4:
		var n: String = NAMES[i]
		crew.set_mark("desk_" + n, desks[i], [0.5, 1.1, 0.3, -0.5][i])
		crew.set_mark("line_" + n, lines[i], 1.2)
		crew.set_mark("act_" + n, lines[i] + Vector3(0.75, 0, 0.12), 1.35)
		crew.set_mark("row_" + n, row[i], 0.5)
		crew.set_mark("bow_" + n, Vector3(-1.45 + i * 1.1, 0, 0.75), 0.25 - i * 0.12)
		crew.set_mark(crew.home_mark(n), desks[i], [0.5, 1.1, 0.3, -0.5][i])
		var m: Node3D
		if i == Rules.VIG:
			# His own materials and logo stay as delivered: no paint, no shoulder patch.
			m = crew.add_fox(n, VIG_RIG, null, crew.home_mark(n), VigMover)
		elif RIGS.has(i):
			m = crew.add_fox(n, RIGS[i], null, crew.home_mark(n), RigMover)
		else:
			m = crew.add_fox(n, CAST[i], GAIT[i], crew.home_mark(n))
			for part in m.fox.find_children("*", "MeshInstance3D", true, false):
				part.set_surface_override_material(0, paint)
			Wardrobe.patch(m.fox)
		var body: Node3D = m.get("ground") if m.get("ground") != null else m
		_shadow(body)
		acts.append(Acting.new(m, i))
		var tag := Kit.sign(body, n.capitalize(), Vector3(0, 2.08, 0), 30, TAG_COLORS[i], Kit.UI_FONT)
		tag.hide()
		tags.append(tag)
	var fable_on: Node3D = crew.movers["claude"].fox
	if RIGS.has(Rules.CLAUDE):
		fable_driver = FoxMover.new()
		var claude_m: Node3D = crew.movers["claude"]
		claude_m.ground.add_child(fable_driver)
		fable_driver.setup(CAST[Rules.CLAUDE].instantiate(), GAIT[Rules.CLAUDE])
		fable_driver.set_process(false)
		for part in fable_driver.fox.find_children("*", "MeshInstance3D", true, false):
			part.visible = false
		fable_on = fable_driver.fox
		fable_act = Acting.new(fable_driver, Rules.CLAUDE)
	fable_kit = Wardrobe.tailor_fable(fable_on)
	_fable_body(fable_on)
	# Where Vig's arrival (step_turn_settle) ends in the opening: the clip walks about 2 m and turns
	# 90 degrees left, so ending here, facing the room, starts him in open floor clear of every desk.
	crew.set_mark("arrive_vig", Vector3(-1.1, 0, 0.9), 0.3)
	crew.set_mark("act", Vector3(0.95, 0, 0.3), 1.35)
	crew.set_mark("plate", Vector3(0.85, 0, 0.35), 1.45)
	crew.set_mark("cab_front", Vector3(2.3, 0, 0.75), 2.3)
	crew.set_mark("cab_side", Vector3(2.55, 0, 0.75), -1.75)     # beside the drawers, facing the room
	crew.set_mark("stumble_in", Vector3(-3.1, 0, 2.3), 1.2)
	crew.set_mark("stumble_to", Vector3(-1.3, 0, 1.45), 1.25)
	offline_sign = Kit.sign(self, "OFFLINE", Vector3.ZERO, 44, Color("#c7ccd6"), Kit.MONO_FONT)
	offline_sign.hide()

func _shadow(m: Node3D) -> void:
	var blob := Kit.disc(m, 0.42, 0.002, Vector3(0, 0.034, 0), Color(0.05, 0.03, 0.08, 0.34), 20)
	blob.material_override = Kit.mat(Color(0.05, 0.03, 0.08, 0.34), 0.0, true)
	blob.scale = Vector3(0.8, 1, 1.25)

func mover(i: int) -> Node3D:
	return crew.movers[NAMES[i]]

func head_point(i: int) -> Vector3:
	var m := mover(i)
	return (m.body_position() if m.has_method("body_position") else m.global_position) + Vector3(0, 1.8, 0)

## Vig walks in, turns 90 degrees and settles at `mark`: Blitzo's authored step_turn_settle, started
## where it has to start to end on the mark. While it plays the clip owns his motion and his mover
## stands still; skipping (or any new cue) lands him on the same end. Reduced motion just puts him there.
func vig_settle_in(mark: String) -> void:
	var at: Array = crew.marks[mark]
	crew.place("vig", mark)
	if reduced:
		return
	var start: Array = VigMover.cine_start(at[0], at[1])
	mover(Rules.VIG).perform(start[0], start[1])

## Vig stands where vig_settle_in(mark) will start him (the title screen, so the opening starts without a jump).
func vig_wait_for(mark: String) -> void:
	var at: Array = crew.marks[mark]
	crew.place("vig", mark)
	if not reduced:
		var start: Array = VigMover.cine_start(at[0], at[1])
		mover(Rules.VIG).snap_to(start[0], start[1])

func vig_settled() -> void:
	mover(Rules.VIG).finish_cinematic()

## A gesture with whichever arm the camera can see.
func gesture(i: int, pose: String, time := 0.22) -> void:
	acts[i].mirror = _far_side(i)
	acts[i].gesture(pose, time)

func play(i: int, steps: Array) -> void:
	acts[i].mirror = _far_side(i)
	acts[i].play(steps)

func _far_side(i: int) -> bool:
	# Poses are written for the R arm; true when the L arm is the one facing the camera.
	var m := mover(i)
	return m.global_transform.basis.x.dot(cam.global_position - m.global_position) < 0.0

func everyone(pose: String, mood := "") -> void:
	for i in 4:
		if acts[i].frozen.is_empty():
			gesture(i, pose)
			acts[i].mood(mood)

func watch(point) -> void:
	for i in 4:
		acts[i].look_at(point)

func go(i: int, mark: String, run := false) -> void:
	crew.cue(NAMES[i], [["hurry", run], ["go", mark], ["hurry", false]])

func place(i: int, mark: String) -> void:
	crew.place(NAMES[i], mark)

## The fox whose turn it is takes a step out of the line toward the trouble, and back after.
func step_out(i: int) -> void:
	if not reduced and acts[i].frozen.is_empty():
		crew.cue(NAMES[i], [["go", "act_" + NAMES[i]]])

func step_back(i: int) -> void:
	if not reduced and acts[i].frozen.is_empty():
		crew.cue(NAMES[i], [["go", "line_" + NAMES[i]]])

## How long each fox lets the others pass before he sets off for his mark, so nobody walks through anybody.
## Each one's way is a turn and a straight walk; he leaves at the first moment that keeps him clear of those before him.
const ELBOW_ROOM := 0.62
func _give_way(kind: String) -> Array:
	var ways := []
	var waits := []
	for i in 4:
		var from := mover(i).position
		var to: Vector3 = crew.marks[kind + "_" + NAMES[i]][0]
		var way := Vector3(to.x - from.x, 0, to.z - from.z)
		var brisk := RigMover.HURRY if kind == "line" and mover(i) is RigMover else 1.0      # as formation() sends them
		var turn := absf(wrapf(atan2(way.x, way.z) - mover(i).rotation.y, -PI, PI)) / (RigMover.TURN_RATE * (RigMover.HURRY_TURN if brisk > 1.0 else 1.0)) if way.length() > 0.05 else 0.0
		var pace := RigMover.PACE * brisk
		var best := 0.0
		var most := -1.0
		if acts[i].frozen.is_empty():
			for k in 16:
				var clear := INF
				for s in 100:
					var at := _on_way(from, way, turn + k * 0.2, s * 0.08, pace)
					for w in ways:
						var other: Vector3 = _on_way(w[0], w[1], w[2], s * 0.08, w[3])
						# Marks can stand closer than this; only the way there has to be clear.
						if other.distance_to(at) < minf(ELBOW_ROOM, (w[0] + w[1]).distance_to(from + way) - 0.02):
							clear = minf(clear, other.distance_to(at))
				if clear > most:
					most = clear
					best = k * 0.2
		else:
			way = Vector3.ZERO
		ways.append([from, way, turn + best, pace])
		waits.append(best)
	return waits

func _on_way(from: Vector3, way: Vector3, wait: float, time: float, pace: float) -> Vector3:
	var far := way.length()
	return from if far < 0.05 else from + way * clampf((time - wait) * pace / far, 0.0, 1.0)

## Everyone to the same kind of mark: "desk", "line" or "row".
func formation(kind: String, walk := true) -> void:
	var waits := _give_way(kind) if walk and not reduced else []
	for i in 4:
		if not acts[i].frozen.is_empty():
			continue
		if walk and not reduced:
			var mark: String = kind + "_" + NAMES[i]
			crew.cue(NAMES[i], [["hurry", kind == "line"]] + ([["wait", waits[i]]] if waits[i] > 0.0 else []) + [["go", mark], ["hurry", false]])
		else:
			place(i, kind + "_" + NAMES[i])

## Claude switched off where he stands, gray, with a sign over his head; or back on.
func set_offline(on: bool) -> void:
	if on == offline_sign.visible:
		return
	var m := mover(Rules.CLAUDE)
	if on:
		crew.cue("claude", [])
		m.stop()
		gesture(Rules.CLAUDE, "reach", 0.05)
		acts[Rules.CLAUDE].apply(0.2)
	acts[Rules.CLAUDE].freeze(on)
	if RIGS.has(Rules.CLAUDE):
		_gray(m.fox, on)
	else:
		Wardrobe.mesh_of(m.fox).set_surface_override_material(0, gray_paint if on else paint)
	offline_sign.visible = on
	offline_sign.position = m.global_position + Vector3(0, 2.42, 0)

## Fable is Vig's delivered model (`bosses/Fable-35k-768-mobile.glb`, from the approved v2 Meshy master),
## rigged here onto the cast's bone names (`bosses/fable_rigged.glb`, made by tools/rig_fable.py: arms
## dropped from the A-pose, distance weights, unrotated rests). It is not a second actor: every frame it
## copies Claude's skeleton, so the walk, the acting and the outage freeze all carry over. Claude's
## own mesh hides while Fable shows.
const FABLE_GLB := "res://episode/bosses/fable_rigged.glb"
var fable_body: Node3D
var fable_skel: Skeleton3D
var claude_skel: Skeleton3D
var fable_map: Array = []       # [fable bone, claude bone]
var fable_hip_k := 1.0
var claude_patches: Array = []  # the splash-mark shoulder patches on Claude's own arms

func _fable_body(fox: Node3D) -> void:
	claude_skel = Wardrobe.skeleton_of(fox)
	fable_body = load(FABLE_GLB).instantiate()
	fox.add_child(fable_body)
	fable_skel = fable_body.find_children("*", "Skeleton3D", true, false)[0]
	for b in fable_skel.get_bone_count():
		var c := claude_skel.find_bone(fable_skel.get_bone_name(b))
		if c >= 0:
			fable_map.append([b, c])
	var fh := fable_skel.find_bone("hips")
	var ch := claude_skel.find_bone("hips")
	var foot := fable_skel.get_bone_global_rest(fable_skel.find_bone("footL")).origin.y
	var cfoot := claude_skel.get_bone_global_rest(claude_skel.find_bone("footL")).origin.y
	fable_hip_k = (fable_skel.get_bone_global_rest(fh).origin.y - foot) / maxf(0.01, claude_skel.get_bone_global_rest(ch).origin.y - cfoot)
	for part in fable_body.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# The third-eye halo and the wrist read-outs move onto Fable's bones; the painted-on chest kit
	# was for Claude's mesh and stays off (the model has its own jacket and gear).
	for g in fable_kit.gear.slice(1):
		var name: String = g.bone_name
		g.get_parent().remove_child(g)
		fable_skel.add_child(g)
		g.bone_name = name
	# The exact splash mark on Fable's sleeves too (the brand lock: every fox, Fable included).
	for c in claude_skel.get_children():
		if c is BoneAttachment3D and c.bone_name in ["armL", "armR"]:
			claude_patches.append(c)
	for side in [-1.0, 1.0]:
		var arm := BoneAttachment3D.new()
		fable_skel.add_child(arm)
		arm.bone_name = "armL" if side < 0 else "armR"
		var backing := Kit.box(arm, Vector3(0.01, 0.1, 0.1), Vector3(side * 0.062, -0.09, 0.0), Color("#0c0c0e"))
		var mark := Kit.picture(backing, Wardrobe.LOGO, Vector2(0.092, 0.092), Vector3(side * 0.007, 0, 0))
		mark.rotation.y = side * PI / 2
	fable_body.hide()

## A rig fox switched off: its own textures, tinted gray (the cast foxes swap to gray paint instead).
func _gray(fox: Node3D, on: bool) -> void:
	for part in fox.find_children("*", "MeshInstance3D", true, false):
		var mi := part as MeshInstance3D
		if not grays.has(mi):
			var list: Array = []
			for k in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(k)
				var g: Material = mat.duplicate() if mat != null else null
				if g is BaseMaterial3D:
					(g as BaseMaterial3D).albedo_color = (g as BaseMaterial3D).albedo_color * Color(0.5, 0.52, 0.58)
				list.append(g)
			grays[mi] = list
		for k in mi.mesh.get_surface_count():
			mi.set_surface_override_material(k, grays[mi][k] if on else null)

## Fable's hidden cast Claude: stands, and while Fable shows wears Claude's acting.
func _step_fable_driver(delta: float) -> void:
	if fable_driver == null:
		return
	fable_driver.step(0.0 if reduced and not fable_driver.busy() else delta)
	if fable_body == null or not fable_body.visible:
		return
	var a = acts[Rules.CLAUDE]
	for f in ["from", "to", "t", "span", "pose_name", "face_now", "face_to", "talking", "look", "look_goal", "look_point", "mirror", "pop"]:
		fable_act.set(f, a.get(f))
	fable_act.still = reduced
	fable_act.queue = []
	fable_act.hold = 0.0
	fable_act.apply(0.0)

func _step_fable() -> void:
	if fable_body == null or not fable_body.visible:
		return
	for pair in fable_map:
		fable_skel.set_bone_pose_rotation(pair[0], claude_skel.get_bone_pose_rotation(pair[1]))
	var fh: int = fable_map[0][0]
	var ch: int = fable_map[0][1]
	var lift: Vector3 = claude_skel.get_bone_pose_position(ch) - claude_skel.get_bone_rest(ch).origin
	fable_skel.set_bone_pose_position(fh, fable_skel.get_bone_rest(fh).origin + lift * fable_hip_k)

func set_fable(on: bool) -> void:
	Wardrobe.wear(fable_kit, false)
	for k in fable_kit.gear.size():
		fable_kit.gear[k].visible = on and k > 0
	if RIGS.has(Rules.CLAUDE):
		for part in crew.movers["claude"].fox.find_children("*", "MeshInstance3D", true, false):
			part.visible = not on
	else:
		Wardrobe.mesh_of(crew.movers["claude"].fox).visible = not on
	for p in claude_patches:
		p.visible = not on
	fable_body.visible = on
	tags[Rules.CLAUDE].text = "Fable" if on else "Claude"
	tags[Rules.CLAUDE].modulate = Color("#3fe6ff") if on else TAG_COLORS[Rules.CLAUDE]

func show_tags(on: bool) -> void:
	for t in tags:
		t.visible = on

# ---------------------------------------------------------------- the gray patties

func _table() -> void:
	add_child(table)
	table.position = TABLE
	table.scale = Vector3.ONE * 1.3      # the patties have to read on a phone
	Kit.disc(table, 0.07, 0.92, Vector3(0, 0.46, 0), Color("#5c3b2a"), 8)
	Kit.disc(table, 0.34, 0.05, Vector3(0, 0.03, 0), Color("#5c3b2a"), 14)
	Kit.disc(table, 0.62, 0.06, Vector3(0, 0.95, 0), Color("#7d5437"), 22)
	Kit.disc(table, 0.52, 0.03, Vector3(0, 1.0, 0), Color("#f7f2df"), 22)
	for p in 2:
		var at := Vector3(-0.24 + p * 0.48, 1.06, 0.02)
		var patty := Kit.disc(table, 0.19, 0.09, at, Color("#8f8b8d"), 16)
		Kit.disc(patty, 0.195, 0.03, Vector3(0, -0.035, 0), Color("#5d5558"), 16)
		var glint := Kit.box(patty, Vector3(0.16, 0.012, 0.035), Vector3(-0.03, 0.05, 0.05), Color("#ffffff"), 0.6)
		glint.rotation.y = 0.5
		var sear := Node3D.new()
		patty.add_child(sear)
		for b in 3:
			Kit.box(sear, Vector3(0.03, 0.012, 0.26), Vector3(-0.09 + b * 0.09, 0.05, 0), Color("#3a2620")).rotation.y = 0.35
		var card := Kit.box(table, Vector3(0.45, 0.2, 0.02), at + Vector3(0, 0.2, -0.3), Color("#f2dfb5"))
		card.rotation.x = -0.25
		var name_tag := Kit.sign(card, "?", Vector3(0, 0.035, 0.012), 30, Color("#493530"), Kit.MONO_FONT, false)
		name_tag.outline_size = 0
		var tag := Kit.sign(card, "WHICH ONE?", Vector3(0, -0.05, 0.012), 13, Color("#685449"), Kit.MONO_FONT, false)
		tag.outline_size = 0
		patties.append({"node": patty, "glint": glint, "sear": sear, "tag": tag, "name": name_tag, "card": card, "at": at, "card_at": card.position})
	brief_sheet = Kit.box(table, Vector3(0.3, 0.012, 0.22), Vector3(0, 1.022, 0.36), Color("#fff6d8"))
	Kit.box(brief_sheet, Vector3(0.2, 0.004, 0.02), Vector3(0, 0.008, -0.05), Color("#b05e18"))
	Kit.box(brief_sheet, Vector3(0.2, 0.004, 0.02), Vector3(0, 0.008, 0.02), Color("#493530"))
	sync_patty(false, [false, false], [false, false])

## The plate as the rules have it. `wrong` 0 or 1 marks the patty somebody just did the wrong thing to.
## Nobody knows which patty is which until Torque has looked: until then both signs say "?".
func sync_patty(brief: bool, made: Array, verified: Array, wrong := -1, scanned := false) -> void:
	brief_sheet.visible = brief
	for p in 2:
		var bit: Dictionary = patties[p]
		bit.glint.visible = (p == 0 and made[0]) or (wrong == p and p == 1)
		bit.sear.visible = (p == 1 and made[1]) or (wrong == p and p == 0)
		bit.node.material_override = Kit.mat(Color("#c97474") if p == 0 and made[0] else (Color("#995b39") if p == 1 and made[1] else Color("#8f8b8d")))
		var looked: bool = scanned or made[p] or verified[p]
		bit.name.text = Rules.PATTIES[p] if looked else "?"
		bit.tag.text = "WHICH ONE?" if not looked else "NO MARK YET"
		if made[p]:
			bit.tag.text = "CHECKED" if verified[p] else "NOT CHECKED"
		elif looked and brief:           # the plan says who does what
			bit.tag.text = ["SHINE: BLITZO", "LINES: CLAUDE"][p]
		bit.tag.modulate = Color("#235f48") if verified[p] else Color("#685449")

func show_table(on: bool) -> void:
	table.visible = on
	for bit in patties:
		bit.node.position = bit.at
		bit.card.position = bit.card_at
		bit.card.rotation = Vector3(-0.25, 0, 0)

## The printer's last word on lunch: the signs flip over, face down, and the two patties change places. Only the
## marks on the patties still say which is which (a sign left readable would now name the wrong one).
const FACE_DOWN := -PI * 1.5 + 0.07
func shuffle_table(time := 0.6) -> void:
	for p in 2:
		var bit: Dictionary = patties[p]
		var there: Vector3 = patties[1 - p].at
		var flat: Vector3 = bit.card_at + Vector3(0, -0.13, -0.06)
		if reduced or time <= 0.0:
			bit.node.position = there
			bit.card.position = flat
			bit.card.rotation = Vector3(FACE_DOWN, 0, 0)
			continue
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(bit.card, "rotation", Vector3(FACE_DOWN, 0, 0), time * 0.5).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(bit.card, "position", flat, time * 0.5)
		# Round each other, one in front and one behind, so they never pass through.
		var mid: Vector3 = (bit.at + there) / 2.0 + Vector3(0, 0, 0.21 if p == 0 else -0.13)
		tw.tween_property(bit.node, "position", mid, time * 0.5).set_ease(Tween.EASE_IN)
		tw.tween_property(bit.node, "position", there, time * 0.5).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------- False Green: the build board

## False Green is the campaign's (foes/): a red signal lamp with a tin of green paint and an audit of zero
## checks. It stands by the build board while the board is out, flinches when a pass is shown to fail, and
## sits down once both fakes are proven, its head swung round to the side it never painted.
const FALSE_GREEN_AT := Vector3(3.62, 0, 0.55)
var false_green := Node3D.new()
var false_green_foe: Foe
var false_green_jolt := 0.0
var false_green_reds := 0

func _false_green() -> void:
	add_child(false_green)
	false_green.hide()
	false_green_foe = Foe.new()
	false_green.add_child(false_green_foe)
	false_green_foe.setup("false_green")
	false_green_foe.stand(2.0)
	false_green.position = FALSE_GREEN_AT
	false_green.rotation.y = -0.75

func _board() -> void:
	_false_green()
	add_child(board)
	board.position = BOARD
	board.rotation.y = -0.62          # turned to the line of foxes and the camera
	board.scale = Vector3.ONE * 0.88  # so its heading clears the meters on a phone held sideways
	board.hide()
	for side in [-1.0, 1.0]:
		Kit.box(board, Vector3(0.08, 2.52, 0.08), Vector3(side * 1.27, 1.26, -0.07), Color("#5a3a2a"))
		Kit.box(board, Vector3(0.12, 0.07, 0.8), Vector3(side * 1.27, 0.035, -0.07), Color("#3a2a33"))
	Kit.box(board, Vector3(2.66, 2.06, 0.06), Vector3(0, 1.5, 0), Color("#a9683f"))
	Kit.box(board, Vector3(SLATE.size.x, SLATE.size.y, 0.03), Vector3(0, SLATE.get_center().y, 0.03), Color("#232a3a"))
	var head := Kit.sign(board, "BUILD BOARD", Vector3(-0.55, 2.28, 0.052), 38, Color("#f2bf73"), Kit.MONO_FONT, false)
	head.outline_size = 0
	board_sub = Kit.sign(board, "", Vector3(0.6, 2.28, 0.052), 26, LIGHTS.green, Kit.MONO_FONT, false)
	board_sub.outline_size = 0
	for c in Rules.CHECKS.size():
		var y := 1.94 - c * 0.39
		Kit.box(board, Vector3(2.4, 0.004, 0.01), Vector3(0, y + 0.2, 0.05), Color("#3d465c"))
		var lamp := Kit.ball(board, 0.13, Vector3(-1.02, y, 0.11), LIGHTS.green, 1.4)
		Kit.disc(board, 0.16, 0.03, Vector3(-1.02, y, 0.05), Color("#141018"), 16).rotation.x = PI / 2
		var title := Kit.sign(board, Rules.CHECKS[c].name, Vector3(-0.8, y + 0.06, 0.052), 40, Color("#f7f2df"), Kit.UI_FONT, false)
		var note := Kit.sign(board, "", Vector3(-0.8, y - 0.11, 0.052), 23, Color("#c7ccd6"), Kit.MONO_FONT, false)
		var tag := Kit.sign(board, "PASS", Vector3(1.17, y + 0.04, 0.052), 34, LIGHTS.green, Kit.MONO_FONT, false)
		for l in [title, note, tag]:
			l.outline_size = 0
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if l == tag else HORIZONTAL_ALIGNMENT_LEFT
		lights.append({"lamp": lamp, "note": note, "tag": tag, "state": "green"})
	for k in 3:
		var ink := Kit.sign(board, "PROOF OK", Vector3([0.42, 0.3, 0.5][k], [1.76, 0.96, 1.36][k], 0.07), 44, Color("#d8404e"), Kit.TITLE_FONT, false)
		ink.outline_size = 8
		ink.outline_modulate = Color("#f7f2df")
		ink.rotation.z = [0.22, -0.16, 0.1][k]
		ink.hide()
		board_stamps.append(ink)

## The board as the rules have it. A fake pass looks exactly like a real one until it is shown to fail.
func sync_board(checks: Array, scanned: bool, stamped := 0) -> void:
	board.show()
	var open := 0
	for c in lights.size():
		var l: Dictionary = lights[c]
		var st: String = checks[c]
		l.state = st
		l.lamp.material_override = Kit.mat(LIGHTS[st], 1.6 if st != "red" else 1.1)
		l.tag.text = {"green": "PASS", "red": "FAIL", "fixed": "RE-RUN?", "proven": "PROVEN"}[st]
		l.tag.modulate = LIGHTS[st]
		l.note.text = ""
		if st == "red":
			l.note.text = "Bug: " + Rules.CHECKS[c].bug
		elif st == "fixed":
			l.note.text = "Fixed. Not re-run yet."
		elif scanned:
			l.note.text = ("Evidence: " + Rules.CHECKS[c].evidence) if st == "green" else "Re-run with evidence."
		l.note.modulate = Color("#ffb7a8") if st == "red" else Color("#c7ccd6")
		open += int(st == "red" or st == "fixed")
	var reds := 0
	var fakes := 0
	for c in lights.size():
		reds += int(checks[c] == "red")
		fakes += int(Rules.CHECKS[c].fake and checks[c] != "proven")
	if reds > false_green_reds:
		false_green_jolt = 0.0 if reduced else 1.0
		false_green_foe.act("hit")
	false_green_reds = reds
	false_green.visible = true
	false_green_foe.still = reduced
	if fakes == 0 and not false_green_foe.down:
		false_green_foe.act("down")
	elif fakes > 0 and false_green_foe.down:
		false_green_foe.rise()
	board_sub.text = "ALL PASSED  0.0 s" if open == 0 else "%d NOT PASSING" % open
	board_sub.modulate = LIGHTS.green if open == 0 else LIGHTS.red
	for k in board_stamps.size():
		board_stamps[k].visible = k < stamped

func hide_board() -> void:
	board.hide()
	false_green.hide()
	false_green_reds = 0

func light_at(c: int) -> Vector3:
	return board.to_global(Vector3(-0.2, 1.94 - clampi(c, 0, 3) * 0.39 + 0.25, 0.3))

func _step_board(delta: float) -> void:
	if not board.visible:
		return
	false_green_jolt = maxf(0.0, false_green_jolt - delta * 1.8)
	var j := false_green_jolt
	false_green.position = FALSE_GREEN_AT + Vector3(sin(clock * 47.0) * 0.05 * j, 0, 0)
	false_green.rotation = Vector3(0, -0.75 + 0.25 * sin(clock * 31.0) * j, 0)
	for c in lights.size():
		var l: Dictionary = lights[c]
		# A pass hums steadily; a red one blinks like it means it.
		var beat: float = 1.0 if reduced else 1.0 + (0.22 * signf(sin(clock * 7.0 + c)) if l.state == "red" else 0.06 * sin(clock * 2.2 + c * 1.7))
		l.lamp.scale = Vector3.ONE * beat

# ---------------------------------------------------------------- Backlog Wave

## What is on the floor, as the rules have it. New ones come out of the cabinet; gone ones pop.
func _inbox() -> void:
	add_child(inbox)
	inbox.position = INBOX
	inbox.hide()
	var wood := Color("#5c3b2a")
	Kit.box(inbox, Vector3(1.86, 0.07, 0.66), Vector3(0, INBOX_TOP - 0.035, 0), Color("#7d5437"))
	Kit.box(inbox, Vector3(1.86, 0.2, 0.04), Vector3(0, INBOX_TOP + 0.07, -0.33), wood)
	for side in [-1.0, 1.0]:
		Kit.box(inbox, Vector3(0.04, 0.2, 0.66), Vector3(side * 0.93, INBOX_TOP + 0.07, 0), wood)
		for depth in [-1.0, 1.0]:
			Kit.box(inbox, Vector3(0.07, INBOX_TOP - 0.07, 0.07), Vector3(side * 0.85, (INBOX_TOP - 0.07) / 2.0, depth * 0.26), wood)
	Kit.box(inbox, Vector3(1.86, 0.05, 0.04), Vector3(0, INBOX_TOP + 0.0, 0.33), wood)
	var card := Kit.box(inbox, Vector3(0.36, 0.2, 0.02), Vector3(0, INBOX_TOP - 0.17, 0.345), Color("#fff6d8"))
	var word := Kit.sign(card, "IN", Vector3(0, 0, 0.012), 44, Color("#493530"), Kit.MONO_FONT, false)
	word.outline_size = 0

func sync_mobs(mobs: Array, animate := true) -> void:
	inbox.show()
	var live := {}
	var ticks := 0
	for m in mobs:
		live[m.id] = true
		if not mob_nodes.has(m.id):
			_add_mob(m, animate and not reduced)
		var e: Dictionary = mob_nodes[m.id]
		if m.kind == "tick":             # they close ranks as the ones in front go
			e.home = TICK_SPOTS[mini(ticks, TICK_SPOTS.size() - 1)]
			ticks += 1
		if e.has("count"):
			e.count.text = "%d LAYER%s" % [m.size, "" if m.size == 1 else "S"]
	for id in mob_nodes.keys():
		if not live.has(id):
			var e: Dictionary = mob_nodes[id]
			graves[id] = e.node.position + Vector3(0, MOB_HEIGHT[e.kind], 0)
			mob_nodes.erase(id)
			if animate and not reduced:
				var tw := create_tween()
				tw.tween_property(e.node, "scale", Vector3(1.25, 0.05, 1.25), 0.16)
				tw.tween_callback(e.node.queue_free)
			else:
				e.node.queue_free()

func hide_mobs() -> void:
	sync_mobs([], false)
	inbox.hide()
	graves = {}

func _add_mob(m: Dictionary, animate: bool) -> void:
	var node := Node3D.new()
	add_child(node)
	var e := {"node": node, "kind": m.kind, "out": 0.0 if animate else 1.0, "phase": m.id * 1.7, "jolt": 0.0, "at": null,
		"home": BRUTE_SPOT}
	var foe := Foe.new()
	node.add_child(foe)
	foe.setup(m.kind, m.id * 0.7)
	foe.stand(MOB_HEIGHT[m.kind])
	foe.still = reduced
	e["foe"] = foe
	if m.kind == "brute":
		e["count"] = Kit.sign(node, "", Vector3(0, MOB_HEIGHT.brute + 0.2, 0), 34, Color("#f2bf73"), Kit.MONO_FONT)
	if m.kind == "leech":
		e.home = LEECH_SPOT               # a Tick's place is given by sync_mobs, by its turn in line
	node.rotation.y = -1.0            # looking at the foxes, a little toward the camera
	node.position = e.home
	mob_nodes[m.id] = e

## The top of a mob, for a word to pop over (it still answers just after the mob has gone).
func mob_point(id: int) -> Vector3:
	if mob_nodes.has(id):
		return mob_nodes[id].node.position + Vector3(0, MOB_HEIGHT[mob_nodes[id].kind] + 0.25, 0.2)
	return graves.get(id, CAB + Vector3(-1.4, 1.2, 0.4)) + Vector3(0, 0.25, 0.2)

func kind_point(kind: String) -> Vector3:
	for id in mob_nodes:
		if mob_nodes[id].kind == kind:
			return mob_point(id)
	return CAB + Vector3(-1.6, 1.3, 0.5)

func jolt_mob(id: int) -> void:
	if mob_nodes.has(id) and not reduced:
		mob_nodes[id].jolt = 1.0
		mob_nodes[id].foe.act("hit")

func jolt_kind(kind: String) -> void:
	for id in mob_nodes:
		if mob_nodes[id].kind == kind:
			jolt_mob(id)

func _step_mobs(delta: float) -> void:
	var mouth := CAB + Vector3(-0.75, 0.55, 0.1)
	for id in mob_nodes:
		var e: Dictionary = mob_nodes[id]
		var node: Node3D = e.node
		e.out = minf(1.0, e.out + delta * 1.7)
		e.jolt = maxf(0.0, e.jolt - delta * 2.4)
		var t: float = clock + e.phase
		e.at = e.home if e.at == null or reduced else e.at.lerp(e.home, minf(1.0, delta * 7.0))
		var at: Vector3 = e.at
		var sway := 0.0
		match "" if reduced else e.kind:      # reduced motion: it stands where it is
			"": pass
			"tick":
				at += Vector3(sin(t * 3.1) * 0.04, absf(sin(t * 9.0)) * 0.035, cos(t * 2.3) * 0.03)
				sway = sin(t * 3.1) * 0.25
			"leech":
				at += Vector3(0, 0, sin(t * 1.3) * 0.05)
				sway = sin(t * 1.3) * 0.14
			_:
				at += Vector3(0, absf(sin(t * 1.1)) * 0.02, 0)
		var grown: float = e.out * (2.0 - e.out)
		node.position = mouth.lerp(at, grown) + Vector3(0, sin(e.out * PI) * 0.5, 0)
		node.rotation.y = (-0.6 if e.kind == "tick" else -1.0) + (0.0 if reduced else sway)
		var squash: float = 1.0 + 0.3 * e.jolt
		node.scale = Vector3(squash, 1.0 / squash, squash) * maxf(0.08, grown)

# ---------------------------------------------------------------- Drift Hydra

## The Drift Hydra is the campaign's (foes/): a copier whose five heads are each a copy of the last copy of a
## fox. The rules' three heads are the three at the front: Logo Drift is the orange one, Button Drift the grey,
## Green Drift the pink. The two behind only sway. The wrong geometric emblem is on this creature and nowhere else.
const HYDRA_AT := Vector3(2.15, 0, 0.0)      # where it stands once it is out of the cabinet
const HYDRA_TALL := 3.0
var hydra_body: Node3D
var hydra_out := 0.0
var hydra_goal := 0.0
var hydra_foe: Foe
var hydra_bones: Skeleton3D

func _hydra() -> void:
	add_child(hydra)
	hydra.hide()
	hydra_body = Node3D.new()
	hydra.add_child(hydra_body)
	hydra_foe = Foe.new()
	hydra_body.add_child(hydra_foe)
	hydra_foe.setup("hydra")
	hydra_foe.stand(HYDRA_TALL)
	hydra_foe.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL     # _step_hydra bends the necks after it
	hydra_bones = hydra_foe.find_children("*", "Skeleton3D", true, false)[0]
	hydra_body.rotation.y = -0.65      # its front (+Z) to the camera, turned toward the foxes
	for h in 3:
		var neck := {"out": 0.0, "goal": 0.0, "droop": 0.0, "droop_goal": 0.0, "state": "drift", "tape": false,
			"splits": 0, "jolt": 0.0, "phase": h * 2.1}
		var head := BoneAttachment3D.new()  # follows the head; what the rules hang on it lives here
		head.bone_name = "h%d3" % h
		hydra_bones.add_child(head)
		var k: float = 1.0 / (hydra_foe.scale.x * hydra_foe.k)    # labels and tape in metres, whatever the model's scale
		var plate := Kit.box(head, Vector3(0.26, 0.26, 0.02) * k, Vector3(0, -0.36, 0.26) * k, Color("#141018"))
		Kit.picture(plate, Wardrobe.WRONG, Vector2(0.24, 0.24) * k, Vector3(0, 0, 0.012) * k)
		var tape := Kit.box(head, Vector3(0.56, 0.13, 0.7) * k, Vector3(0, -0.06, 0.16) * k, Color("#d9c38a"))
		tape.hide()
		var note := Kit.sign(head, "", Vector3(0, 0.75, 0) * k, 40, Color("#abe5cf"), Kit.UI_FONT)
		note.scale = Vector3.ONE * k
		var minis: Array = []
		var copy := hydra_foe.cutting("h%d3" % h)
		for m in 3:
			var mini := MeshInstance3D.new()
			mini.mesh = copy
			mini.material_override = hydra_foe.find_children("body", "MeshInstance3D", true, false)[0].material_override
			mini.scale = Vector3.ONE * 0.45
			mini.position = Vector3([-0.4, 0.4, 0.0][m], [0.32, 0.22, 0.6][m], -0.05) * k
			mini.rotation.z = [0.5, -0.5, 0.0][m]
			mini.hide()
			head.add_child(mini)
			minis.append(mini)
		neck["head"] = head
		neck["tape_node"] = tape
		neck["note"] = note
		neck["minis"] = minis
		necks.append(neck)

## The three heads as the rules have them. `emerged` false tucks the creature back in the cabinet.
func sync_hydra(heads: Array, scanned: bool, emerged := true, fable := false) -> void:
	hydra.visible = true
	var any_open := false
	for h in 3:
		var neck: Dictionary = necks[h]
		var st: String = heads[h].state
		neck.state = st
		neck.goal = 0.0 if not emerged or st == "verified" else 1.0
		any_open = any_open or neck.goal > 0.0
		neck.droop_goal = 1.0 if st == "fixed" else 0.0
		neck.tape = heads[h].tape > 0
		neck.splits = mini(3, heads[h].splits)
		neck.tape_node.visible = neck.tape
		for k in 3:
			neck.minis[k].visible = k < neck.splits and st != "verified"
		neck.note.text = "FIXED?  NOT VERIFIED" if st == "fixed" else ("SIGNED OFF" if st == "verified" else "")
		neck.note.modulate = Color("#ffe2a3") if st == "fixed" else Color("#7fe3a8")
		if reduced:
			neck.out = neck.goal
			neck.droop = neck.droop_goal
	hydra_goal = 1.0 if any_open else 0.0
	for i in 3:
		drawer_goal[i] = 1.0 if any_open else 0.0
	if reduced:
		hydra_out = hydra_goal

func hide_hydra() -> void:
	hydra.hide()

func jolt_head(h: int) -> void:
	necks[h].jolt = 0.0 if reduced else 1.0

func head_at(h: int) -> Vector3:
	return necks[h].head.global_position

func _step_hydra(delta: float) -> void:
	if not hydra.visible:
		return
	hydra_out = move_toward(hydra_out, hydra_goal, delta * (1.1 if hydra_goal > hydra_out else 1.6))
	var live := 0.0 if reduced else 1.0
	var mouth := drawer_point(1, 0.4)
	var e := hydra_out * hydra_out * (3.0 - 2.0 * hydra_out)          # it climbs out, then settles
	hydra_body.position = Vector3(mouth.x, 0, mouth.z).lerp(HYDRA_AT, e) + Vector3(0, sin(clock * 2.2) * 0.02 * e * live, 0)
	hydra_body.scale = Vector3.ONE * maxf(0.02, e)
	hydra_body.rotation.z = sin(clock * 1.6) * 0.03 * e * live
	hydra_body.visible = hydra_out > 0.02
	hydra_foe.player.advance(0.0 if reduced else delta)
	for h in 3:
		var neck: Dictionary = necks[h]
		neck.out = move_toward(neck.out, neck.goal, delta * (1.6 if neck.goal > neck.out else 2.4))
		neck.droop = move_toward(neck.droop, neck.droop_goal, delta * 2.0)
		neck.jolt = maxf(0.0, neck.jolt - delta * 2.2)
		var tuck: float = 1.0 - neck.out                         # a signed-off head bows and shrinks against the body
		var still_: float = 0.75 if neck.tape or neck.state == "fixed" else 0.0      # taped or fixed, it hardly moves
		for q in 4:
			var b := hydra_bones.find_bone("h%d%d" % [h, q])
			var tilt := Quaternion.from_euler(Vector3((0.16 if q < 3 else 0.2) * neck.droop + 0.2 * tuck - 0.14 * neck.jolt, 0, 0.1 * neck.jolt))
			hydra_bones.set_bone_pose_rotation(b, tilt * hydra_bones.get_bone_pose_rotation(b).slerp(Quaternion.IDENTITY, still_))
		hydra_bones.set_bone_pose_scale(hydra_bones.find_bone("h%d0" % h), Vector3.ONE * (1.0 - 0.45 * tuck))

# ---------------------------------------------------------------- Scope Creep

const CREEP_AT := Vector3(3.35, 0, 0.6)
var creep_model := Node3D.new()
var creep_foe: Foe

func _creep() -> void:
	add_child(creep)
	creep.hide()
	for a in 6:
		var arm: Array = []
		for s in 7:
			arm.append(Kit.box(creep, Vector3(0.26, 0.012, 0.34), Vector3.ZERO, SCRAPS[(a + s) % SCRAPS.size()]))
		creep_arms.append(arm)
	printer.add_child(creep_face)
	creep_face.hide()
	# The Creep itself is the campaign's (foes/): a filing cabinet that has grown another cabinet, two arms and a
	# kitchen sink, rising as the tray fills. The paper arms and cards still come from the printer.
	add_child(creep_model)
	creep_foe = Foe.new()
	creep_model.add_child(creep_foe)
	creep_foe.setup("creep")
	creep_foe.stand(1.0)
	creep_model.hide()
	for e in 2:
		var eye := Kit.ball(creep_face, 0.1, Vector3(-0.36 + e * 0.72, 1.49, 0.53), Color("#ff5a4a"), 2.0)
		Kit.box(eye, Vector3(0.3, 0.06, 0.06), Vector3(0, 0.12, 0.04), Color("#2a2230")).rotation.z = 0.45 - e * 0.9
	for tooth in 9:
		Kit.box(creep_face, Vector3(0.07, 0.11, 0.05), Vector3(-0.36 + tooth * 0.09, 1.3 + (tooth % 2) * 0.08, 0.6), Color("#fffdf2")).rotation.z = 0.2 - (tooth % 2) * 0.4
	for c in 3:
		var card := Kit.box(creep, Vector3(1.05, 0.5, 0.02), SLOTS[c], Color("#fff6d8"))
		var title := Kit.sign(card, "", Vector3(0, 0.07, 0.014), 30, Color("#2a2230"), Kit.UI_FONT, false)
		title.outline_size = 0
		title.width = 250
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.pixel_size = 0.0036
		var tag := Kit.sign(card, "", Vector3(0, -0.16, 0.014), 22, Color("#7a1f2b"), Kit.MONO_FONT, false)
		tag.outline_size = 0
		var slot := Kit.sign(card, str(c + 1), Vector3(-0.44, 0.17, 0.014), 30, Color("#b05e18"), Kit.MONO_FONT, false)
		slot.outline_size = 0
		cards.append({"node": card, "title": title, "tag": tag, "show": 0.0, "goal": 0.0})

## The tray as the rules have it: up to three ticket cards held out, the rest still in the printer.
func sync_creep(rules: Rules) -> void:
	creep.visible = true
	var shown := rules.visible_tray()
	for c in 3:
		var card: Dictionary = cards[c]
		card.goal = 1.0 if c < shown.size() else 0.0
		if c < shown.size():
			var id: String = shown[c]
			card.title.text = Rules.TICKETS[id].title
			if id in rules.known:
				card.tag.text = "MUST SHIP" if Rules.TICKETS[id].must else "NOBODY ASKED"
				card.tag.modulate = Color("#235f48") if Rules.TICKETS[id].must else Color("#7a1f2b")
			else:
				card.tag.text = "? ? ?"
				card.tag.modulate = Color("#685449")
		if reduced:
			card.show = card.goal
	creep_goal = clampf(0.35 + 0.13 * rules.tray.size() + 0.05 * rules.deck.size(), 0.0, 1.4)
	creep_model.show()

func hide_creep() -> void:
	creep.hide()
	creep_model.hide()
	creep_goal = 0.0
	creep_size = 0.0
	printer.scale = Vector3.ONE
	printer.position = Vector3.ZERO
	printer.rotation = Vector3.ZERO
	creep_face.hide()

func _step_creep(delta: float) -> void:
	creep_size = move_toward(creep_size, creep_goal, delta * 0.8)
	if not creep.visible:
		return
	var t := 0.0 if reduced else clock      # reduced motion: it looms, and holds that pose
	printer.position.y = creep_size * 0.5 + sin(t * 2.1) * 0.03 * creep_size
	printer.rotation.z = sin(t * 1.3) * 0.07 * creep_size
	printer.rotation.x = sin(t * 0.9) * 0.05 * creep_size
	printer.scale = Vector3.ONE * (1.0 + 0.22 * creep_size)
	creep_model.position = CREEP_AT + Vector3(0, 0, 0)
	creep_model.rotation = Vector3(sin(t * 0.9) * 0.04 * creep_size, -0.7 + sin(t * 0.6) * 0.12, sin(t * 1.3) * 0.05 * creep_size)
	creep_model.scale = Vector3.ONE * (1.55 + 0.45 * creep_size) * (1.0 + 0.02 * sin(t * 2.1))
	var lid: Node3D = printer.get_node_or_null("stapler top")
	if lid:
		lid.rotation.x = -absf(sin(t * 3.0)) * 0.5 * minf(1.0, creep_size)
	var slot: Vector3 = cabinet.to_global(Vector3(0, 1.75 + creep_size * 0.6, 0.15))
	for a in creep_arms.size():
		var arm: Array = creep_arms[a]
		var card: Dictionary = cards[a] if a < 3 else {}
		if a < 3:
			card.show = move_toward(card.show, card.goal, delta * 2.5)
		var reach: float = card.show if a < 3 else clampf(creep_size - 0.5 - (a - 3) * 0.25, 0.0, 1.0)
		var tip: Vector3 = (SLOTS[a] + Vector3(0.55, 0, 0)) if a < 3 else Vector3(2.4 - (a - 3) * 0.5, 2.7 - (a - 3) * 0.35, -1.6 + (a - 3) * 1.4)
		tip += Vector3(sin(t * 1.4 + a) * 0.06, cos(t * 1.1 + a * 2.0) * 0.06, 0)
		var bend: Vector3 = slot + Vector3(-0.5, 0.7 - a * 0.15, (a - 1) * 0.35)
		for s in arm.size():
			var u: float = (s + 0.5) / arm.size()
			var bit: MeshInstance3D = arm[s]
			bit.visible = reach > 0.02 and u <= reach
			bit.position = slot.lerp(bend, u).lerp(bend.lerp(tip, u), u)
			bit.rotation = Vector3(0.4 + sin(t * 2.0 + s) * 0.2, 0.3 * s, 1.2)
		if a < 3:
			var node: MeshInstance3D = card.node
			node.visible = card.show > 0.02
			node.position = slot.lerp(SLOTS[a] + Vector3(0, sin(t * 1.6 + a * 2.0) * 0.04, 0), card.show)
			node.scale = Vector3.ONE * maxf(0.05, card.show)
			node.rotation = Vector3(0, -0.35, sin(t * 1.2 + a) * 0.04)

# ---------------------------------------------------------------- chaos, and tidying it

func _chaos() -> void:
	# Thirty-six things that end up where they shouldn't, in the order they turn up.
	for i in 36:
		var kind := i % 4
		var node: Node3D
		var at := Vector3(-3.2 + Kit.noise(i) * 6.2, 0.07, -1.5 + Kit.noise(i, 3) * 3.9)
		match kind:
			0, 1:   # paper on the floor
				node = Kit.box(self, Vector3(0.3, 0.008, 0.4), at, SCRAPS[i % SCRAPS.size()])
				Kit.box(node, Vector3(0.2, 0.003, 0.02), Vector3(0, 0.006, -0.08), Color("#765d44"))
				Kit.box(node, Vector3(0.16, 0.003, 0.02), Vector3(0.02, 0.006, 0.0), Color("#765d44"))
				node.rotation.y = Kit.noise(i, 7) * TAU
			2:      # a sticky note on the back wall
				node = Kit.box(self, Vector3(0.24, 0.24, 0.01), Vector3(-3.4 + Kit.noise(i, 5) * 6.4, 0.9 + Kit.noise(i, 11) * 1.6, -2.74), [Color("#ffe27a"), Color("#ff9fb1"), Color("#9fe0ff")][i % 3])
				node.rotation.z = (Kit.noise(i, 13) - 0.5) * 0.5
			_:      # a rejected asset piece
				node = Kit.box(self, Vector3(0.22, 0.22, 0.22) * (0.7 + Kit.noise(i, 17)), at + Vector3(0, 0.1, 0), JUNK[i % JUNK.size()])
				node.rotation = Vector3(Kit.noise(i, 19), Kit.noise(i, 23), Kit.noise(i, 29)) * TAU
		node.hide()
		chaos_items.append([node, node.transform])

## Shows `level` points of mess (three things each). New things drop in from the cabinet.
func set_chaos(level: int, animate := true) -> void:
	var want := clampi(level * 3, 0, chaos_items.size())
	for i in chaos_items.size():
		var node: Node3D = chaos_items[i][0]
		var home: Transform3D = chaos_items[i][1]
		if i < want and not node.visible:
			node.show()
			node.transform = home
			if animate and not reduced:
				node.position = CAB + Vector3(-0.6, 1.7, 0)
				node.scale = Vector3.ONE * 0.2
				var tw := create_tween().set_parallel()
				tw.tween_property(node, "position", home.origin, 0.55 + Kit.noise(i) * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(node, "scale", Vector3.ONE, 0.3)
		elif i >= want and node.visible:
			if animate and not reduced:
				var tw := create_tween().set_parallel()
				tw.tween_property(node, "position", CAB + Vector3(-0.5, 0.9, 0), 0.5 + Kit.noise(i) * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(node, "scale", Vector3.ONE * 0.1, 0.6)
				tw.chain().tween_callback(node.hide)
			else:
				node.hide()
	chaos_shown = level

## Paper out of the cabinet. `big` is the opening and the belch.
func burst(big := false, from = null) -> void:
	if reduced:
		return
	var p := CPUParticles3D.new()
	add_child(p)
	p.position = from if from != null else CAB + Vector3(-0.75, 1.0, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.3)
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	p.material_override = m
	p.amount = 90 if big else 26
	p.lifetime = 2.6 if big else 1.6
	p.one_shot = true
	p.explosiveness = 0.92
	p.direction = Vector3(-1, 0.9, 0)
	p.spread = 48.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 7.5 if big else 4.5
	p.gravity = Vector3(0, -5.5, 0)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.angle_max = 360.0
	p.damping_min = 0.6
	p.damping_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color("#fff6d8"))
	ramp.set_color(1, Color("#f2dfb5"))
	p.color_initial_ramp = ramp
	p.emitting = true
	_keep(p)
	if big:
		_debris(p.position)

func _keep(p: CPUParticles3D) -> void:
	bursts.append(p)
	get_tree().create_timer(p.lifetime + 0.5).timeout.connect(func():
		if is_instance_valid(p):
			bursts.erase(p)
			p.queue_free())

## The dark half of a big blast, so it reads against a cream wall: drawer splinters, and smoke.
func _debris(from: Vector3) -> void:
	var bits := CPUParticles3D.new()
	add_child(bits)
	bits.position = from
	var cube := BoxMesh.new()
	cube.size = Vector3(0.13, 0.05, 0.09)
	bits.mesh = cube
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	bits.material_override = m
	bits.amount = 46
	bits.lifetime = 2.2
	bits.one_shot = true
	bits.explosiveness = 0.95
	bits.direction = Vector3(-1, 1.1, 0)
	bits.spread = 60.0
	bits.initial_velocity_min = 3.0
	bits.initial_velocity_max = 8.5
	bits.gravity = Vector3(0, -7.5, 0)
	bits.angular_velocity_min = -500.0
	bits.angular_velocity_max = 500.0
	bits.angle_max = 360.0
	var tones := Gradient.new()
	tones.set_color(0, Color("#3a2a33"))
	tones.set_color(1, Color("#b0452f"))
	bits.color_initial_ramp = tones
	bits.emitting = true
	_keep(bits)
	var smoke := CPUParticles3D.new()
	add_child(smoke)
	smoke.position = from
	var ball := SphereMesh.new()
	ball.radius = 0.32
	ball.height = 0.64
	ball.radial_segments = 10
	ball.rings = 5
	smoke.mesh = ball
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	smoke.material_override = sm
	smoke.amount = 16
	smoke.lifetime = 1.7
	smoke.one_shot = true
	smoke.explosiveness = 0.85
	smoke.direction = Vector3(-0.6, 1, 0)
	smoke.spread = 70.0
	smoke.initial_velocity_min = 0.8
	smoke.initial_velocity_max = 2.6
	smoke.gravity = Vector3(0, 0.9, 0)
	smoke.damping_min = 1.2
	smoke.damping_max = 2.0
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.7
	var fade := Gradient.new()
	fade.set_color(0, Color(0.16, 0.12, 0.15, 0.9))
	fade.set_color(1, Color(0.3, 0.26, 0.28, 0.0))
	smoke.color_ramp = fade
	smoke.emitting = true
	_keep(smoke)

## A word that pops over a point and fades: STAMP, REJECTED, PROOF OK.
func pop_word(words: String, at: Vector3, color: Color, px := 56) -> void:
	var l := Kit.sign(self, words, at, px, color, Kit.TITLE_FONT)
	l.no_depth_test = true
	if reduced:
		get_tree().create_timer(1.2).timeout.connect(l.queue_free)
		return
	l.scale = Vector3.ONE * 0.3
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * 1.15, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE, 0.1)
	tw.tween_property(l, "position:y", at.y + 0.5, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.tween_callback(l.queue_free)

## Torque's scanner: a sheet of light across whatever the team is facing.
func sweep(color := Color(0.25, 0.9, 1.0, 0.35)) -> void:
	if reduced:
		return
	var beam := Kit.box(self, Vector3(0.04, 2.6, 3.2), Vector3(0.9, 1.4, 0), color, 1.5)
	beam.material_override = Kit.mat(color, 1.5, true)
	var tw := create_tween()
	tw.tween_property(beam, "position:x", 3.4, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(beam.queue_free)

func _extras() -> void:
	# Draper: only ever a shape passing the window, with a great deal of scarf.
	draper = Node3D.new()
	add_child(draper)
	draper.position = Vector3(-4.2, 1.2, -2.66)
	var dark := Color("#141018")
	Kit.disc(draper, 0.26, 0.9, Vector3(0, 0.35, 0), dark, 10)
	Kit.ball(draper, 0.3, Vector3(0, 1.05, 0), dark)
	Kit.box(draper, Vector3(0.12, 0.34, 0.05), Vector3(-0.2, 1.38, 0), dark).rotation.z = 0.35
	Kit.box(draper, Vector3(0.12, 0.34, 0.05), Vector3(0.2, 1.38, 0), dark).rotation.z = -0.35
	Kit.box(draper, Vector3(0.9, 0.12, 0.05), Vector3(-0.5, 0.78, 0), dark).rotation.z = 0.2
	draper.hide()

## The shape crosses the window once.
func draper_pass() -> void:
	if reduced:
		return
	draper.show()
	draper.position.x = -2.5
	var tw := create_tween()
	tw.tween_property(draper, "position:x", 0.5, 2.6)
	tw.tween_callback(draper.hide)

# ---------------------------------------------------------------- the camera

func cut(name: String) -> void:
	if cam_tween:
		cam_tween.kill()
	var s: Array = SHOTS[name]
	cam_pos = s[0]
	cam_look = s[1]
	cam_fov = s[2]
	_aim()

func shot(name: String, time := 0.8) -> void:
	if reduced or time <= 0.0:
		cut(name)
		return
	if cam_tween:
		cam_tween.kill()
	var s: Array = SHOTS[name]
	cam_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cam_tween.tween_property(self, "cam_pos", s[0], time)
	cam_tween.tween_property(self, "cam_look", s[1], time)
	cam_tween.tween_property(self, "cam_fov", s[2], time)

## The camera on one fox, from the open side of the line. The fox turns to it.
func close_up(i: int, time := 0.6, wide := false) -> void:
	var at := mover(i).global_position
	SHOTS["close"] = [at + Vector3(-0.7, 1.25, 3.4 if wide else 2.7), at + Vector3(0.1, 1.38, 0), 38.0 if wide else 33.0]
	shot("close", time)

## A speaking shot (round 1, Gate 2): the camera close on one fox's face, from the angle and distance
## where no other fox stands in front of the lens or crowds the frame, leaning toward the way the
## speaker faces so the face reads. Keeps the lens inside the room, off the back wall.
func talk_shot(i: int, time := 0.35) -> void:
	var face := head_point(i) - Vector3(0, 0.12, 0)
	var forward: Vector3 = acts[i].body.global_basis.z
	forward = Vector3(forward.x, 0, forward.z).normalized()
	var best: Vector3
	var best_score := -INF
	for reach in TALK_DISTANCES:
		for a in range(-180, 180, 10):
			var dir := Vector3(sin(deg_to_rad(a)), 0.0, cos(deg_to_rad(a)))
			var eye: Vector3 = face + dir * reach + Vector3(0, 0.05, 0)
			if absf(eye.x) > 3.4 or eye.z > 4.2 or eye.z < -1.5:
				continue
			# Facing the lens matters most; then a mid distance; then the room side of the set.
			var score: float = dir.dot(forward) * 0.8 - absf(reach - 1.8) * 0.3 + dir.z * 0.15
			for j in 4:
				if j == i:
					continue
				for drop in [0.0, 0.45, 0.9]:      # head, chest and belly of the other fox
					var p := head_point(j) - Vector3(0, drop, 0)
					if eye.distance_to(p) < 0.6:
						score -= 5.0             # the lens would be inside someone
					if eye.distance_to(p) > reach + 0.3:
						continue                 # behind the speaker: background, not in the way
					# Clear of the frame by the other fox's own width as seen from the lens.
					var off := rad_to_deg((p - eye).angle_to(face - eye))
					var need := TALK_HALF_VIEW + rad_to_deg(atan(0.4 / maxf(eye.distance_to(p), 0.1)))
					if off < need:
						score -= 1.0 + (need - off) / need
			if score > best_score:
				best_score = score
				best = eye
	SHOTS["talk"] = [best, face, 30.0]
	shot("talk", time)

## The camera in front of one fox, looking back at its face and whatever hangs over its head.
func face_up(i: int, time := 0.6) -> void:
	var at := mover(i).global_position
	SHOTS["close"] = [at + Vector3(1.9, 1.5, 2.3), at + Vector3(0, 1.72, 0), 40.0]
	shot("close", time)

func jolt(amount := 0.25) -> void:
	shake = 0.0 if reduced else amount

func _aim() -> void:
	var wobble := Vector3(sin(clock * 47.0), cos(clock * 53.0), 0) * shake
	cam.look_at_from_position(cam_pos + wobble, cam_look + wobble * 0.5)
	# Shots are framed for 16:9. Narrower pictures keep the same width; the view gets taller instead.
	var f := cam_fov
	if aspect < 1.7:
		f = rad_to_deg(2.0 * atan(tan(deg_to_rad(cam_fov) / 2.0) * 1.7 / aspect))
	cam.fov = clampf(f, 10.0, 100.0)
	cam.v_offset = -lift * clampf(cam_pos.distance_to(cam_look) / 6.4, 0.1, 1.2)   # close shots need less of it

func set_reduced(on: bool) -> void:
	reduced = on
	crew.reduced = on
	for foe in [false_green_foe, creep_foe] + mob_nodes.values().map(func(e): return e.foe):
		foe.still = on      # also the ones already in the room
	for a in acts:
		a.still = on

func _process(delta: float) -> void:
	step(delta)

func step(delta: float) -> void:
	clock += delta
	crew.step(delta)
	for a in acts:
		a.apply(delta)
	_step_fable_driver(delta)
	_step_fable()
	shake = maxf(0.0, shake - delta * 0.9)
	rattle = maxf(0.0, rattle - delta * 0.6)
	cabinet.position = CAB + Vector3(sin(clock * 61.0), 0, cos(clock * 57.0)) * 0.03 * rattle
	cabinet.rotation.z = sin(clock * 43.0) * 0.04 * rattle
	for i in 3:
		drawer_open[i] = move_toward(drawer_open[i], drawer_goal[i], delta * 3.0)
		drawers[i].position.z = 0.5 + drawer_open[i] * 0.5 + (sin(clock * 50.0 + i) * 0.04 * rattle)
	lamp.light_energy = rattle * 3.0
	_step_board(delta)
	_step_mobs(delta)
	_step_hydra(delta)
	_step_creep(delta)
	if offline_sign.visible:
		offline_sign.modulate.a = 1.0 if reduced else 0.65 + 0.35 * sin(clock * 3.0)
	var halo: Node3D = fable_kit.gear[1].get_node("halo")
	halo.scale = Vector3.ONE * (1.0 if reduced else 1.0 + 0.15 * sin(clock * 2.4))
	_aim()
