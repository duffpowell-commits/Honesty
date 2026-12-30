extends SceneTree
## Every enemy (Duff, Dec 21: "the enemies all look very out of context"): each one in the data has its own model
## built for the studio, moves the way the arena expects, and stays inside the phone's budgets.
##   godot --headless --path project --script res://tests/campaign_foes.gd
## Last line: CAMPAIGN FOES PASS (<n> checks) or CAMPAIGN FOES FAIL.

const D = preload("res://campaign/data.gd")
const UI = preload("res://campaign/ui.gd")
const Arena = preload("res://campaign/arena.gd")
const Foe = preload("res://campaign/foe.gd")
const Table = preload("res://foes/table.gd")
const TRIS_SMALL := 13000
const TRIS_BOSS := 25000
var checks := 0
var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL  ", what)

func _run() -> void:
	for id in D.ENEMY:
		ok(Foe.has(id), "%s has a model" % id)
		ok(D.FOE_COLOR.has(id), "%s has a colour" % id)
		if Foe.has(id):
			_model(id)
	for id in Table.FOES:
		ok(D.ENEMY.has(id), "the model %s is an enemy in the data" % id)
	for a in D.ARCS:
		for id in a.pair:
			ok(UI.portrait_texture(id) != null, "%s talks, so has a portrait" % id)
	await _moves()
	print("CAMPAIGN FOES PASS (%d checks)" % checks if fails == 0 else "CAMPAIGN FOES FAIL (%d of %d)" % [fails, checks])
	quit(0 if fails == 0 else 1)

func _model(id: String) -> void:
	var foe := Foe.new()
	root.add_child(foe)
	foe.setup(id)
	for c in Foe.CLIPS:
		ok(foe.player.has_animation(c), "%s can %s" % [id, c])
	if foe.player.has_animation("attack"):
		var l: float = foe.player.get_animation("attack").length
		ok(l > 0.5 and l < 1.5, "%s's attack lasts %.2f s" % [id, l])
	var tris := 0
	var box := AABB()
	for m in foe.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			tris += m.mesh.surface_get_array_index_len(s) / 3
		ok(m.material_override.get_shader_parameter("paint") != null, "%s/%s has its picture" % [id, m.name])
		box = m.get_aabb() if box.size == Vector3.ZERO else box.merge(m.get_aabb())
	var most := TRIS_BOSS if D.ENEMY[id].get("boss", false) else TRIS_SMALL
	ok(tris > 1500 and tris <= most, "%s is %d triangles, budget %d" % [id, tris, most])
	ok(box.position.y > -0.06 and box.position.y < 0.3, "%s stands on the floor: lowest point %.2f" % [id, box.position.y])
	ok(absf(box.end.y * foe.k - foe.height) < 0.35 * foe.height, "%s is %.2f tall and says %.2f" % [id, box.end.y * foe.k, foe.height])
	if D.ENEMY[id].get("boss", false):
		ok(foe.height <= 2.6, "%s is %.2f tall: past 2.6 its head is behind the name plates on a phone held sideways" % [id, foe.height])
	else:
		ok(foe.height >= 1.2, "%s is %.2f tall: under 1.2 nobody can tell what it is on a phone held upright" % [id, foe.height])
	foe.free()

## The arena's calls, in the order a fight makes them.
func _moves() -> void:
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	arena.add_fox("vig", Arena.PARTY_SPOTS[0], PI)
	var a: Dictionary = arena.add_enemy("e", "lint", Arena.FOE_SPOTS[0][0])
	var p: AnimationPlayer = a.rig.player
	ok(p.current_animation == "idle", "an enemy arrives moving")
	ok(is_equal_approx(arena.lunge("e", "vig"), 0.34) and p.current_animation == "attack", "a lunge plays its attack")
	await create_timer(1.3).timeout
	ok(p.current_animation == "idle", "and it settles again after (%s)" % p.current_animation)
	arena.cast("e", Color.WHITE)
	ok(p.current_animation == "cast", "a cast plays its cast")
	arena.flinch("e", Color.WHITE)
	ok(p.current_animation == "hit", "a hit cuts in on a cast")
	arena.knock_down("e")
	ok(p.current_animation == "down", "a knock-down plays its fall")
	await create_timer(0.9).timeout
	arena.flinch("e", Color.WHITE)
	await create_timer(0.2).timeout
	ok(a.rig.down and p.current_animation in ["", "down"], "a hit doesn't stand a downed enemy up (%s)" % p.current_animation)
	arena.stand_up("e")
	await create_timer(0.2).timeout
	ok(p.current_animation == "more/rise" and not a.rig.down, "it gets up when the rules say so")
	await create_timer(1.0).timeout
	ok(p.current_animation == "idle", "and is itself again after it")
	arena.set_reduced(true)
	await create_timer(0.7).timeout
	var at := p.current_animation_position
	await create_timer(0.3).timeout
	ok(is_equal_approx(at, p.current_animation_position), "reduced motion holds the idle still")
	arena.lunge("e", "vig")
	await create_timer(0.1).timeout
	ok(p.current_animation == "attack" and p.speed_scale == 1.0, "but its moves still play")
	arena.set_reduced(false)
	arena.knock_out("e")
	ok(p.current_animation == "ko", "knocked out, it goes down")
	await create_timer(1.6).timeout
	ok(not a.root.visible, "and is gone")
	arena.queue_free()
	await process_frame
