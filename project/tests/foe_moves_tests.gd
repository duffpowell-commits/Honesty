extends SceneTree
## What the enemies do in a fight (foes/moves.gd), on the real arena (Duff, Dec 30: "Do a combat animation review ... fix
## as needed, add them where needed"):
##   - every enemy has two blows that are two different things, and each touches the fox it hits as it lands;
##   - nothing it does goes through the floor, jumps from one frame to the next, or ends anywhere but standing;
##   - it holds a big one back until it lets go or is knocked out of it; a light, a plain and a heavy blow look different;
##     one it takes no harm from, or likes, shows too; it gets up the way it fell, and is finished where it lies;
##   - the fight's own screen asks for all of it, and none of it changes when a hit lands or what it does.
##   godot --headless --fixed-fps 60 --path . --script res://tests/foe_moves_tests.gd
## Last line: FOE MOVES PASS (<n> checks) or FOE MOVES FAIL.
const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Table = preload("res://foes/table.gd")
const Moves = preload("res://foes/moves.gd")
const Reach = preload("res://tools/foe_reach.gd")
const THROUGH := 0.13          # metres of anybody that may dip under the floor as it lands
const JUMP := 1.6              # radians a frame: more than a whirl
var arena: Arena
var checks := 0
var fails := 0

func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL  ", what)

func _initialize() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for k in n:
		await process_frame

func wait(s: float) -> void:
	await frames(int(ceil(s * 60.0)))

func _run() -> void:
	root.size = Vector2i(844, 390)
	State.save_path = "user://foe_moves_tests.cfg"
	arena = Arena.new()
	root.add_child(arena)
	await process_frame
	for id in Table.FOES:
		_clips(id)
	await _touch()
	for id in Table.FOES:
		await _into(id)
	await _does()
	await _screen()
	print("FOE MOVES PASS (%d checks)" % checks if fails == 0 else "FOE MOVES FAIL (%d of %d)" % [fails, checks])
	quit(0 if fails == 0 else 1)

## How a rig stands: every bone.
func stands(rig: Node3D) -> Array:
	var s: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	return range(s.get_bone_count()).map(func(b): return s.get_bone_pose(b))

func apart(a: Array, b: Array) -> float:
	var most := 0.0
	for k in a.size():
		most = maxf(most, a[k].basis.get_rotation_quaternion().angle_to(b[k].basis.get_rotation_quaternion()))
	return most

func _clips(id: String) -> void:
	var foe := Arena.Foe.new()
	root.add_child(foe)
	foe.setup(id)
	for c in Moves.ADDED:
		ok(foe.player.has_animation(foe.called(c)), "%s has no %s" % [id, c])
	foe.hold("idle", 0.0)
	var one := {}
	for clip in ["attack", "heavy", "hit", "stagger", "cast", "big"]:
		foe.hold(foe.called(clip), Moves.LANDS if clip in ["attack", "heavy"] else 0.38 if clip in ["cast", "big"] else 0.1)
		one[clip] = stands(foe)
	ok(apart(one.attack, one.heavy) > 0.5, "%s's two blows are the same (%.2f)" % [id, apart(one.attack, one.heavy)])
	# Frame by frame: nothing leaps, nothing sinks, and it comes back to itself.
	var s: Skeleton3D = foe.find_children("*", "Skeleton3D", true, false)[0]
	var rest: Array = range(s.get_bone_count()).map(func(b): return s.get_bone_rest(b))
	for clip in Moves.ADDED:
		var a: Animation = foe.player.get_animation(foe.called(clip))
		var was := []
		var worst := 0.0
		for k in int(a.length * 60.0) + 1:
			foe.hold(foe.called(clip), k / 60.0)
			var now := stands(foe)
			if not was.is_empty():
				worst = maxf(worst, apart(was, now))
			was = now
		var own := JUMP                         # its own flinch may flick something round faster than that
		if clip == "stagger":
			var before := []
			for k in 40:
				foe.hold("hit", k / 60.0)
				var now := stands(foe)
				own = maxf(own, 0.0 if before.is_empty() else apart(before, now) * 1.6)
				before = now
		ok(worst < own, "%s: %s jumps %.2f radians in a frame" % [id, clip, worst])
		if clip in ["heavy", "big", "stagger", "shrug", "soak", "brace", "rise"]:
			foe.hold(foe.called(clip), a.length)
			var end := stands(foe)
			var due := rest
			if clip in ["stagger", "shrug"]:          # as its own flinch leaves it
				foe.hold("hit", foe.player.get_animation("hit").length)
				due = stands(foe)
			ok(apart(due, end) < 0.1, "%s: %s ends %.2f away from standing" % [id, clip, apart(due, end)])
	for clip in ["heavy", "big", "stagger", "brace"]:
		var low := 0.0
		for at in [0.12, 0.2, 0.28, 0.34, 0.4, 0.55]:
			foe.hold(foe.called(clip), at)
			low = minf(low, lowest(foe))
		foe.hold("attack", 0.34)
		ok(low > minf(-THROUGH, lowest(foe) - 0.05), "%s: %s goes %.2f m through the floor" % [id, clip, -low])
	# It gets up from exactly where it lay, and is finished off there.
	foe.hold("down", foe.player.get_animation("down").length)
	var lying := stands(foe)
	for clip in ["rise", "fold"]:
		foe.hold(foe.called(clip), 0.0)
		ok(apart(lying, stands(foe)) < 0.08, "%s: %s doesn't start where it lay (%.2f)" % [id, clip, apart(lying, stands(foe))])
	foe.free()

func lowest(foe: Node3D) -> float:
	var out := 0.0
	for part: MeshInstance3D in foe.find_children("*", "MeshInstance3D", true, false):
		var bones: Skeleton3D = part.get_node(part.skeleton)
		var to: Array = []
		for b in part.skin.get_bind_count():
			to.append(bones.get_bone_global_pose(bones.find_bone(part.skin.get_bind_name(b))) * part.skin.get_bind_pose(b))
		var data := part.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var per: int = data[Mesh.ARRAY_BONES].size() / verts.size()
		for v in range(0, verts.size(), 11):
			out = minf(out, (to[data[Mesh.ARRAY_BONES][v * per]] * verts[v]).y * foe.k)
	return out

## In every line-up of the campaign, whoever an enemy hits is touched by what it hits with, as it lands.
func _touch() -> void:
	var done := {}
	for arc in D.ARCS.size():
		for foes in D.ARCS[arc].pool + [D.ARCS[arc].mid, D.ARCS[arc].pair] + ([["shadow_fable"]] if arc == 4 else []):
			var st := State.new(State.fresh("vig", "normal"))
			st.start_arc(arc)
			var layer := CanvasLayer.new()
			root.add_child(layer)
			var view := BattleView.new()
			view.core = st.new_battle(foes.map(func(id): return [id, 1]), 5, false)
			view.arena = arena
			layer.add_child(view)
			view.stand()
			await frames(2)
			for n in foes.size():
				if done.has(foes[n]):
					continue
				done[foes[n]] = true
				var it: String = view.keys[view.core.alive(1)[n]]
				for f in view.core.front.slice(0, 2):
					for move in ["attack", "heavy"]:
						var whom: String = view.keys[f]
						var a: Dictionary = arena.actors[it]
						arena.face(it, arena.actors[whom].home, 0.0)
						await wait(0.2)
						var lands: float = arena.lunge(it, whom, "melee", move)
						ok(is_equal_approx(lands, Moves.LANDS), "%s: its %s lands at %.2f s" % [foes[n], move, lands])
						await wait(lands)
						var to: Vector3 = (arena.actors[whom].home - a.root.position) * Vector3(1, 0, 1)
						var short: float = to.length() - Arena.FUR - Reach.foremost(a.rig)
						ok(short < 0.22, "%s: its %s stops %.2f m short of %s" % [foes[n], move, short, whom])
						ok(short > -0.6 and to.length() > 0.35, "%s: its %s goes %.2f m into %s" % [foes[n], move, -short, whom])
						await wait(1.0)
						ok(a.root.position.distance_to(a.home) < 0.03 and a.rig.player.current_animation == "idle", "%s is home after its %s (%s)" % [foes[n], move, a.rig.player.current_animation])
			layer.queue_free()
			arena.clear_enemies()
			await frames(2)

## Mid-idle, and then a blow, a flinch, a fall: it goes into each from where it is. (Claude's animation census, Dec 30: 13 of
## them were in the first frame of their attack in one frame.)
func _into(id: String) -> void:
	arena.add_enemy("e", id, Vector3(0, 0, -0.4))
	var rig: Node3D = arena.actors.e.rig
	for clip in ["attack", "heavy", "cast", "hit", "stagger"]:
		await wait(0.9 + 0.13 * clip.length())
		var was := stands(rig)
		rig.act(clip)
		await process_frame
		var now := stands(rig)
		ok(apart(was, now) < 0.8, "%s snaps into its %s: %.0f degrees in a frame" % [id, clip, rad_to_deg(apart(was, now))])
		await wait(1.6)
	# The same blow twice running starts over.
	rig.act("attack")
	await wait(0.4)
	rig.act("attack")
	await process_frame
	ok(rig.player.current_animation_position < 0.1, "%s: the second of two starts over (%.2f)" % [id, rig.player.current_animation_position])
	arena.remove("e")

## One enemy through everything the arena asks of it.
func _does() -> void:
	arena.add_fox("vig", Vector3(0, 0, 2.4), PI)
	arena.add_enemy("e", "greenlight", Vector3(0, 0, -0.4))
	var a: Dictionary = arena.actors.e
	var p: AnimationPlayer = a.rig.player
	arena.wind_up("e")
	await wait(2.6)
	ok(p.current_animation == "more/charge", "it holds a big one for as long as it takes (%s)" % p.current_animation)
	arena.flinch("e", Color.WHITE, false, "vig")
	ok(p.current_animation == "hit", "a blow still shows on it")
	await wait(1.2)
	ok(p.current_animation == "more/charge", "and it goes on winding up (%s)" % p.current_animation)
	arena.cast("e", Color.WHITE, "big")
	ok(p.current_animation == "more/big", "it lets go of it")
	await wait(1.8)
	ok(p.current_animation == "idle", "and that's that (%s)" % p.current_animation)
	for blow in [[false, false, "hit"], [true, false, "more/stagger"], [false, true, "more/shrug"]]:
		arena.flinch("e", Color.WHITE, blow[0], "vig", blow[1])
		ok(p.current_animation == blow[2], "a %s blow shows as %s (%s)" % ["heavy" if blow[0] else "light" if blow[1] else "plain", blow[2], p.current_animation])
		await wait(1.4)
	arena.wind_up("e")
	await wait(0.4)
	arena.knock_down("e")
	await wait(1.0)
	arena.flinch("e", Color.WHITE, true, "vig")
	arena.wind_up("e")
	arena.gloat()
	await wait(0.4)
	ok(a.rig.down and p.current_animation in ["", "down"], "nothing gets it off the floor but getting up (%s)" % p.current_animation)
	arena.stand_up("e")
	ok(p.current_animation == "more/rise", "it gets up")
	await wait(1.3)
	ok(p.current_animation == "idle", "knocked out of its big one, it doesn't go back to it (%s)" % p.current_animation)
	arena.knock_down("e")
	await wait(0.8)
	arena.knock_out("e")
	ok(p.current_animation == "more/fold", "it is finished where it lies (%s)" % p.current_animation)
	await wait(1.2)
	ok(not a.root.visible, "and gone")
	# Reduced motion: it holds a pose for the wait, and still says what it is up to.
	arena.set_reduced(true)
	arena.add_enemy("e", "metric", Vector3(0, 0, -0.4))
	a = arena.actors.e
	arena.wind_up("e")
	await wait(1.2)
	var at: Array = stands(a.rig)
	await wait(0.3)
	ok(a.rig.player.current_animation == "more/charge" and apart(at, stands(a.rig)) < 0.001, "reduced motion: wound up, and still")
	arena.set_reduced(false)
	arena.remove("e")
	arena.remove("vig")

## The fight's own screen: which of them it asks for.
func _screen() -> void:
	var seen := {}
	for id in D.ENEMY:
		for m in D.ENEMY[id].moves:
			if m[0] in D.SKILL and D.SKILL[m[0]].kind == "attack" and D.SKILL[m[0]].target == "one":
				for turn in 2:
					seen[[id, Moves.blow(D.ENEMY[id].moves, m[0], turn)]] = true
		ok(seen.has([id, "attack"]) or D.ENEMY[id].moves.any(func(m): return m[0] == "e_drain"), "%s never uses its first blow" % id)
		ok(seen.has([id, "heavy"]), "%s never uses its second blow" % id)
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var view := BattleView.new()
	view.core = st.new_battle([["greenlight", 1], ["stamp", 1]], 5, false)
	view.arena = arena
	layer.add_child(view)
	view.stand()
	view.core.phase = "show"
	var it: int = view.core.alive(1)[0]
	var other: int = view.core.alive(1)[1]
	var fox: int = view.core.front[0]
	var p: AnimationPlayer = arena.actors[view.keys[it]].rig.player
	var q: AnimationPlayer = arena.actors[view.keys[other]].rig.player
	var hit := {"t": "hit", "src": fox, "dst": it, "dmg": 9, "aff": "", "crit": false, "down": false, "ko": false, "type": "none"}
	for part in [
			[{"t": "charge", "who": it, "move": "big_ship", "name": "Ship Without Review"}, p, "more/charge"],
			[{"t": "act", "who": it, "name": "Ship Without Review", "kind": "attack", "type": "ship", "skill": "big_ship"}, p, "more/big"],
			[{"t": "act", "who": other, "name": "Lock the Branch", "kind": "buff", "type": "", "skill": "e_guard"}, q, "more/brace"],
			[hit.merged({"aff": "weak"}, true), p, "more/stagger"], [hit.merged({"aff": "resist"}, true), p, "more/shrug"], [hit.merged({"aff": "null", "dmg": 0}, true), p, "more/shrug"],
			[{"t": "absorb", "dst": it, "n": 5}, p, "more/soak"], [{"t": "enrage", "who": it}, p, "more/big"], [{"t": "lose"}, p, "more/cheer"]]:
		var went := {}
		var over := [false]
		var play := func(): await view._present([part[0]]) ; over[0] = true
		if part[0].t in ["hit", "absorb"]:
			play = func(): view._result(part[0], view.keys[fox]); over[0] = true
		play.call()
		var n := 0
		while n < 240 and (n < 12 or not over[0]):
			went[part[1].current_animation] = true
			await process_frame
			n += 1
		ok(went.has(part[2]), "%s shows as %s, not %s" % [part[0].get("skill", part[0].t), went.keys(), part[2]])
		await wait(1.3)
	layer.queue_free()
	await process_frame
