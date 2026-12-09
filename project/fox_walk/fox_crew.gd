extends Node3D
## The four cast foxes on one floor, driven by name. Scenes say what should happen
## ("Torque to the work mark, then celebrate") and the crew turns that into walks, turns, waits
## and emotes for each fox's FoxMover. Nothing here touches game state: it only shows it.
##
##   crew.add_fox("torque", preload("res://cast/torque.glb"), preload("res://cast/gait/torque.res"))
##   crew.set_mark("work", Vector3(0, 0, 0.9), 0.0)
##   crew.cue("torque", [["go", "work"], ["emote", "Celebrate"]])
##
## Commands in a cue run in order: ["go", mark], ["path", [mark, ...]], ["face", yaw],
## ["emote", clip], ["wait", seconds], ["place", mark] (no walk), ["hurry", true/false] (run the
## long legs from here on). A new cue for a fox replaces
## what it had left. A mark can be held by one fox at a time: a fox sent to a held mark sends the
## holder home and waits until it has stepped clear. With `reduced` on, every cue lands at once.

signal settled   # every fox has finished its cue and stands still

const FoxMover = preload("res://fox_walk/fox_mover.gd")
const BODY := 0.7     # m, two foxes' centres closer than this would overlap
const CLEAR := 1.15   # m, how far a mark's holder must be before the next fox walks onto it

var movers := {}      # fox name -> FoxMover
var marks := {}       # mark name -> [point, yaw]
var cues := {}        # fox name -> remaining commands
var spots := {}       # fox name -> mark it stands on or is heading to ("" for none)
var left_from := {}   # fox name -> mark it last stood on, while it walks away from it
var waits := {}       # fox name -> seconds left on a "wait"
var vias := {}        # "fox>mark" -> marks a "go" passes through first (a lane, a doorway)
var reduced := false
var auto_drive := true   # off when a test or a parent steps the crew itself
var was_busy := false

func _process(delta: float) -> void:
	if auto_drive:
		step(delta)

## Adds one fox (a cast GLB and its baked gait library) standing on `mark`, or at the origin.
func add_fox(fox_name: String, scene: PackedScene, gait: AnimationLibrary, mark := "") -> Node3D:
	var m: Node3D = FoxMover.new()
	m.name = fox_name.capitalize()
	add_child(m)
	m.setup(scene.instantiate(), gait)
	m.set_process(false)
	movers[fox_name] = m
	cues[fox_name] = []
	spots[fox_name] = ""
	waits[fox_name] = 0.0
	m.arrived.connect(_next.bind(fox_name))
	m.emote_finished.connect(_next.bind(fox_name))
	if mark != "":
		place(fox_name, mark)
	return m

func set_mark(mark: String, point: Vector3, yaw: float) -> void:
	marks[mark] = [point, yaw]

## Every ["go", mark] for this fox walks through `through` first (marks, in order).
func set_route(fox_name: String, mark: String, through: Array) -> void:
	vias[fox_name + ">" + mark] = through.duplicate()

## Each fox's own home mark is "home_<name>".
func home_mark(fox_name: String) -> String:
	return "home_" + fox_name

func cue(fox_name: String, commands: Array) -> void:
	var m: Node3D = movers[fox_name]
	cues[fox_name] = commands.duplicate(true)
	waits[fox_name] = 0.0
	if reduced:
		_land(fox_name)
		return
	if m.emoting:
		return   # emote_finished starts the new cue
	if not m.done:
		m.stop()   # mid-walk: head for the new cue's first stop from where it is
	_next(fox_name)

func send(fox_name: String, mark: String) -> void:
	cue(fox_name, [["go", mark]])

func home(fox_name: String) -> void:
	send(fox_name, home_mark(fox_name))

func home_all() -> void:
	for n in movers:
		if spots[n] != home_mark(n):
			home(n)

## Every fox straight onto its home mark, standing (scene load, reduced motion).
func place_all_home() -> void:
	for n in movers:
		place(n, home_mark(n))

func place(fox_name: String, mark: String) -> void:
	var at: Array = marks[mark]
	cues[fox_name] = []
	waits[fox_name] = 0.0
	spots[fox_name] = mark
	left_from.erase(fox_name)
	var m: Node3D = movers[fox_name]
	m.snap_to(at[0], m.rotation.y if is_nan(at[1]) else at[1])

func where(fox_name: String) -> String:
	return spots[fox_name]

func holder(mark: String) -> String:
	for n in spots:
		if spots[n] == mark:
			return n
	return ""

func busy() -> bool:
	for n in movers:
		if movers[n].busy() or not cues[n].is_empty() or waits[n] > 0.0:
			return true
	return false

## One update for every fox. Public so a parent or a test can drive it at any rate.
func step(delta: float) -> void:
	for n in movers:
		if waits[n] > 0.0:
			waits[n] -= delta
			if waits[n] <= 0.0:
				waits[n] = 0.0
				_next(n)
		elif not movers[n].busy() and not cues[n].is_empty():
			_next(n)   # waiting for a held mark to clear, or for the paws to settle before an emote
		elif not movers[n].busy():
			left_from.erase(n)
		movers[n].step(delta)
	var now := busy()
	if was_busy and not now:
		settled.emit()
	was_busy = now

func _next(fox_name: String) -> void:
	var m: Node3D = movers[fox_name]
	if cues[fox_name].is_empty():
		return
	var c: Array = cues[fox_name][0]
	match str(c[0]):
		"go", "path":
			var stops: Array = [c[1]] if str(c[0]) == "go" else c[1]
			var last: String = stops[-1]
			if str(c[0]) == "go":
				stops = vias.get(fox_name + ">" + last, []) + stops
			if _blocked(fox_name, last):
				return   # wait here; step() tries again
			cues[fox_name].pop_front()
			if spots[fox_name] != last:
				left_from[fox_name] = spots[fox_name]
			spots[fox_name] = last
			var points: Array = []
			for s in stops:
				points.append(marks[s][0])
			if _flat(m.position - points[-1]) <= 0.05:   # already there: just face the mark's way
				m.face_to(marks[last][1])
			else:
				m.follow(points, marks[last][1])
		"face":
			cues[fox_name].pop_front()
			m.face_to(float(c[1]))
		"emote":
			if m.busy():
				return   # still settling its paws; step() tries again
			cues[fox_name].pop_front()
			if not m.emote(str(c[1])):
				_next(fox_name)
		"wait":
			cues[fox_name].pop_front()
			waits[fox_name] = float(c[1])
		"hurry":
			cues[fox_name].pop_front()
			m.hurry = bool(c[1])
			_next(fox_name)
		"place":
			cues[fox_name].pop_front()
			place(fox_name, str(c[1]))
			_next(fox_name)

## True while another fox stands on `mark` or is still leaving it (within CLEAR), or any other fox
## is standing on the spot itself (within BODY). One that stands on the mark with nothing else to
## do is sent home first.
func _blocked(fox_name: String, mark: String) -> bool:
	var at: Vector3 = marks[mark][0]
	var blocked := false
	for other in movers:
		if other == fox_name:
			continue
		var gap := _flat(movers[other].position - at)
		if spots[other] == mark:
			if cues[other].is_empty() and waits[other] <= 0.0:
				home(other)
			blocked = blocked or gap < CLEAR
		elif left_from.get(other, "") == mark:
			blocked = blocked or gap < CLEAR
		else:
			blocked = blocked or gap < BODY
	return blocked

## Reduced motion: skip to where the cue ends, standing, no emote.
func _land(fox_name: String) -> void:
	var end := ""
	var yaw := NAN
	for c in cues[fox_name]:
		match str(c[0]):
			"go", "place": end = str(c[1])
			"path": end = str(c[1][-1])
			"face": yaw = float(c[1])
	cues[fox_name] = []
	if end != "":
		var other := holder(end)
		if other != "" and other != fox_name:
			place(other, home_mark(other))
		place(fox_name, end)
	if not is_nan(yaw):
		var m: Node3D = movers[fox_name]
		m.snap_to(m.position, yaw)

static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()
