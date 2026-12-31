extends Node
## One incident's fight on the screen: the campaign's arena and its battle view, put up over the prologue's room and
## taken down again, with the introductions, the tips and Claude's outage that only this morning has. fights.gd says
## what is fought. The room (episode.gd) goes on behind it, unseen, and gets the screen back for a scene in the middle.

const D = preload("res://campaign/data.gd")
const UI = preload("res://campaign/ui.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Fights = preload("res://episode/fights.gd")
const State = preload("res://campaign/state.gd")
const TALL_BASE := Vector2i(540, 960)      # the campaign's two canvases (campaign.gd): the same buttons at the same size
const WIDE_BASE := Vector2i(900, 500)

signal shape_changed           # battle_view.gd draws its bars and buttons again on this
signal met                     # an introduction has been tapped past

var ep: Node                   # episode.gd: its sounds, its switches, its scenes
var arena: Arena
var layer := CanvasLayer.new()
var screen := Control.new()
var view: BattleView
var told := {}                 # which ideas have been explained in this incident, and how often (fights.gd)
var left_on := -1              # the round Claude went offline in
var back := false              # he has come back, as Fable
var to_meet: Array = []
var card := ""                 # whose introduction is up

func _ready() -> void:
	arena = Arena.new()
	add_child(arena)
	add_child(layer)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	get_window().size_changed.connect(_on_resize)
	arena.go_studio()
	arena.morning()
	reduce(ep.prefs.reduce)
	show_fight(false)

func _exit_tree() -> void:
	get_window().content_scale_size = TALL_BASE
	UI.still = false

func reduce(on: bool) -> void:
	arena.set_reduced(on)
	UI.still = on

func sfx(n: String, pitch := 1.0) -> void:
	ep.sfx(n, pitch)

## The fight has the screen, or the room does.
func show_fight(on: bool) -> void:
	layer.visible = on
	arena.visible = on
	arena.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	arena.cam.current = on
	ep.give_way(on)
	_shape()
	if on:
		arena.reshoot()

func _shape() -> void:
	var s := get_window().size
	get_window().content_scale_size = WIDE_BASE if layer.visible and s.x > s.y * 1.15 else TALL_BASE

func _on_resize() -> void:
	_shape()
	await get_tree().process_frame
	if not is_inside_tree() or not layer.visible:
		return
	arena.reshoot()
	shape_changed.emit()
	if card != "":
		_shot(card, 0.0)
		_draw_meet(card, false)

## Plays one wave to its end. Returns true if the crew won it.
func play(enc: String, wave: int, st: State, seed: int) -> bool:
	var b := Fights.core_for(enc, wave, st, seed)
	left_on = -1
	back = enc in ["backlog", "scope"]          # by then he has been Fable for a while
	told = {} if wave == 0 else told
	to_meet = Fights.LIST[enc].waves[wave].get("meet", []).duplicate()
	if view != null:
		view.queue_free()
	view = BattleView.new()
	view.core = b
	view.arena = arena
	view.game = self
	view.legend = true
	view.bench_seen = false
	view.between = _between.bind(enc)
	view.coach = _coach.bind(enc)
	screen.add_child(view)
	if back:
		Fights.upgrade(b)
	arena.add_fox("claude", Vector3.ZERO)
	arena.switch_off("claude", false)
	arena.light_eye("claude", back)
	show_fight(true)
	var won: bool = await view.run()
	if won:
		if Fights.LIST[enc].get("outage", false) and not back:      # beaten before he was back: he comes back to that
			await _fable()
		Fights.rest(st, b)
	return won

## Before every turn: whoever is still to be introduced, then the outage's two scenes, told in the room.
func _between(enc: String) -> void:
	while not to_meet.is_empty():
		await meet(to_meet.pop_front())
	match Fights.outage_step(enc, view.core, left_on):
		"go":
			left_on = view.core.round_no
			show_fight(false)
			await ep.outage()
			show_fight(true)
			view.core.leave(Fights.claude_in(view.core))
		"back":
			await _fable()

func _fable() -> void:
	back = true
	show_fight(false)
	await ep.fable_returns()
	arena.light_eye("claude", true)
	show_fight(true)
	Fights.upgrade(view.core)

func _coach(enc: String) -> String:
	var t := Fights.say(enc, view.core, told)
	return "" if t.is_empty() else t[1]

# ---------------------------------------------------------------- the menu

## The room's own menu, from the player's turn in a fight: the settings, starting the incident over, the title. The fight
## stands still under it and nothing is written: leaving goes back to the wave's start, as closing the game does.
## It waits for the menu's X and never looks each frame: on the way out this node is out of the tree for a moment before
## it's gone, and a loop that asks a tree it hasn't got for the next frame never ends in a release build (Vig, Dec 30).
func open_menu() -> void:
	if ep.hud.phone:
		return
	sfx("tap")
	layer.visible = false
	_shape()
	ep.hud.visible = true
	ep.hud.open_phone()
	await ep.hud.phone_closed
	ep.hud.visible = false
	layer.visible = true
	_shape()
	await get_tree().process_frame
	arena.reshoot()
	shape_changed.emit()

# ---------------------------------------------------------------- introductions

## A fox, his face and who he is, in the campaign's own words for him (data.gd), until it's tapped away.
func meet(id: String) -> void:
	card = id
	arena.select("", false)
	_shot(id, 0.5)
	arena.pose(id, {"torque": "scan", "claude": "hold_out", "blitzo": "arms_up", "vig": "hero", "draper": "present"}[id], "happy" if id != "vig" else "smug")
	view.hide()
	_draw_meet(id, true)
	sfx("up")
	await met
	card = ""
	arena.pose(id, "")
	arena.stand_ready(id, id != "draper")
	arena.hem_in()
	for c in screen.get_children():
		if c != view:
			c.queue_free()
	view.show()

## The camera on him, with him where the words aren't: the left of a wide screen, the top of a tall one. Draper isn't in the
## room: he has his portrait, and the camera has the window he's at.
func _shot(id: String, time: float) -> void:
	if id == "draper":
		arena.frame(Vector3(-0.2, 2.3, -1.6), Vector3(0.6, 3.0, -6.5), time, 50)
		return
	var a: Dictionary = arena.actors[id]
	arena.face(id, a.home + Vector3(0.0, 0.0, 4.0), 0.2)
	var s := screen.size
	var wide := s.x > s.y * 1.15
	var from := 2.5 if wide else 2.9
	var fov := 50.0
	var at: Vector3 = a.home + Vector3(0, 1.55, 0)
	var half := tan(deg_to_rad(fov / 2.0)) * from      # across the picture upright, across a 16:9 one sideways
	if wide:
		at += Vector3(half * (s.x / s.y) / Arena.REF_ASPECT * 0.5, -0.12, 0)
	else:
		at += Vector3(0, -half * s.y / s.x * 0.48, 0)
	arena.frame(at + Vector3(0, 0.1, from), at, time, fov)

## Sideways the words take the right half, upright the bottom one: the face has the rest.
func _draw_meet(id: String, animate: bool) -> void:
	for c in screen.get_children():
		if c != view:
			c.queue_free()
	var f: Dictionary = D.FOX[id]
	var role: String = {"torque": "reviewer", "claude": "builder", "blitzo": "playtester", "vig": "orchestrator", "draper": "harness"}[id]
	var s := screen.size
	var wide := s.x > s.y * 1.15
	var w := s.x * 0.5 - 12.0 if wide else s.x - 24.0
	var room := w - 44.0
	var lines := [[f.name.to_upper(), 40, f.color.lightened(0.15), UI.SLANT], [f.title, 22, UI.GOLD, UI.SLANT], [f.blurb, 18, UI.CREAM, UI.BODY],
		["Strong: %s     Weak to: %s" % [D.TYPE_NAMES[f.native], D.TYPE_NAMES[f.weak]], 17, D.TYPE_COLORS[f.native], UI.BODY],
		["%s: %s" % [D.ROLE[role].name, D.ROLE[role].text], 17, UI.CREAM, UI.BODY]]
	var tall := 18.0
	for l in lines:
		l.append(tall)
		tall += l[3].get_multiline_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, room, l[1]).y + 3.0 * roundf(l[3].get_multiline_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, room, l[1]).y / l[3].get_height(l[1])) + 6.0
	tall += 64.0 + 18.0
	var r := Rect2(s.x - w - 12.0, (s.y - tall) / 2.0, w, tall) if wide else Rect2(12.0, s.y - tall - 12.0, w, tall)
	var p := UI.panel(screen, r, Color(0.07, 0.06, 0.09, 0.96), 0.0, f.color)
	p.set_meta("meet", id)
	for l in lines:
		UI.label(p, l[0], Vector2(22, l[4]), l[1], l[2], l[3], room)
	var b := UI.button(p, "GOT IT", Rect2(22, tall - 64.0 - 16.0, room, 64), UI.GOLD, 26)
	b.pressed.connect(func():
		sfx("tap")
		met.emit())
	if id == "draper":
		var side := minf(s.x - w - 60.0, s.y - 60.0) if wide else minf(w * 0.62, r.position.y - 40.0)
		var at := Vector2((s.x - w - 12.0 - side) / 2.0, (s.y - side) / 2.0) if wide else Vector2((s.x - side) / 2.0, (r.position.y - side) / 2.0)
		UI.panel(screen, Rect2(at - Vector2(10, 10), Vector2(side + 20, side + 20)), UI.INK, 0.0, f.color)
		UI.portrait(screen, id, Rect2(at, Vector2(side, side)), "smug")
	if animate:
		UI.pop_in(p, 0.22)
