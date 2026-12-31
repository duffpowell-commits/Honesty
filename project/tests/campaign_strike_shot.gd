extends SceneTree
## A blow is worth nothing if nobody sees it (Duff, Dec 30: "the foxes look great but they need combat animations";
## then a back kick was thrown behind another fox). On every line-up in the game, upright and sideways, for every fox on
## every enemy and every enemy on every fox: from where the camera stands for it, neither the one who throws the blow
## nor the one who gets it is mostly behind somebody else, and both are in the picture.
##   godot --headless --path . --script res://tests/campaign_strike_shot.gd
## Last line: CAMPAIGN STRIKE SHOT PASS (<n> blows) or CAMPAIGN STRIKE SHOT FAIL.
const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Campaign = preload("res://campaign/campaign.gd")
const HIDDEN := 0.5           # of his body, at the most, behind somebody nearer the camera
var arena: Arena
var blows := 0
var fails := 0
var worst := 0.0
var at := {}                  # where the two of them are as it lands

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	State.save_path = "user://campaign_strike_shot.cfg"
	await process_frame
	for size: Vector2i in [Vector2i(844, 390), Vector2i(390, 844)]:
		root.size = size
		root.content_scale_size = Campaign.WIDE_BASE if size.x > size.y else Campaign.TALL_BASE
		await process_frame
		arena = Arena.new()
		root.add_child(arena)
		await process_frame
		var done := []
		for arc in D.ARCS.size():
			for foes in D.ARCS[arc].pool + [D.ARCS[arc].mid, D.ARCS[arc].pair] + ([["shadow_fable"]] if arc == 4 else []):
				if not foes in done:
					done.append(foes)
					await _line_up(size, arc, foes)
		arena.queue_free()
		await process_frame
	print("the most anybody is hidden: %d%%" % roundi(worst * 100))
	print("CAMPAIGN STRIKE SHOT PASS (%d blows)" % blows if fails == 0 else "CAMPAIGN STRIKE SHOT FAIL (%d of %d)" % [fails, blows])
	quit(0 if fails == 0 else 1)

func _line_up(size: Vector2i, arc: int, foes: Array) -> void:
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(arc)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var view := BattleView.new()
	view.core = st.new_battle(foes.map(func(id): return [id, 1]), 5, false)
	view.arena = arena
	layer.add_child(view)
	arena.set_reduced(true)
	view.stand()
	var crew: Array = view.core.front.map(func(i): return view.keys[i])
	var them: Array = view.core.alive(1).map(func(i): return view.keys[i])
	for f in crew:
		for e in them:
			for pair in [[f, e], [e, f]]:
				var a: Dictionary = arena.actors[pair[0]]
				var b: Dictionary = arena.actors[pair[1]]
				var gap: Vector3 = (b.home - a.home) * Vector3(1, 0, 1)
				at = {pair[1]: b.home, pair[0]: a.home + gap.normalized() * maxf(gap.length() * 0.3, gap.length() - a.girth - 0.25 - b.girth)}
				arena.shot_wide(0.0)
				if a.kind != "enemy":
					arena.hem_in(a.home)
				else:
					arena.hem_in(null, pair[0])
				arena.shot_strike(pair[0], pair[1], 0.0)
				blows += 1
				for who in pair:
					var much := hidden(who, pair)
					worst = maxf(worst, much)
					var seen := Rect2(0, 0, 1, 1).has_point(arena.on_screen(at[who] + Vector3(0, arena.actors[who].height * 0.6, 0)))
					if much > HIDDEN or not seen:
						fails += 1
						print("FAIL  %dx%d %s: %s on %s, %s is %s" % [size.x, size.y, "+".join(foes), pair[0], pair[1], who, "%d%% hidden" % roundi(much * 100) if seen else "out of the picture"])
	layer.queue_free()
	arena.clear_enemies()
	await process_frame

## How much of him is behind the others, by lines from the camera to points on his body.
func hidden(who: String, pair: Array) -> float:
	var a: Dictionary = arena.actors[who]
	var eye := arena.cam_pos
	var across := Vector3(eye.x - at[who].x, 0, eye.z - at[who].z).normalized().cross(Vector3.UP)
	var n := 0
	var lost := 0
	for up in 6:
		for side in [-0.6, 0.0, 0.6]:
			var p: Vector3 = at[who] + Vector3(0, a.height * (0.2 + 0.14 * up), 0) + across * side * minf(a.girth, 0.6)
			n += 1
			for k in arena.actors:
				if k in pair or not arena.actors[k].root.visible:
					continue
				var o: Dictionary = arena.actors[k]
				var r: float = 0.3 if o.kind != "enemy" else o.girth * 0.85
				var near := Geometry2D.get_closest_point_to_segment(Vector2(o.home.x, o.home.z), Vector2(eye.x, eye.z), Vector2(p.x, p.z))
				if near.distance_to(Vector2(o.home.x, o.home.z)) > r:
					continue
				var t := Vector2(eye.x, eye.z).distance_to(near) / maxf(0.01, Vector2(eye.x, eye.z).distance_to(Vector2(p.x, p.z)))
				if t < 0.99 and lerpf(eye.y, p.y, t) < o.height:
					lost += 1
					break
	return float(lost) / n
