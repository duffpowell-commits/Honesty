extends SceneTree
## How the crew moves, on the real arena: every fox's tail keeps the crew's pace (Blitzo's used to beat five
## times faster than anyone's), mouths move with the words and shut after them, and each fox's own fight
## moves use his legs, land, never slide or sink a paw, hold him down while he is down and give him back standing.
##   godot --headless --path project --fixed-fps 60 --script res://tests/crew_motion_tests.gd
const Arena = preload("res://campaign/arena.gd")
const D = preload("res://campaign/data.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const State = preload("res://campaign/state.gd")
const Book = preload("res://campaign/fight_book.gd")
const MOVES := ["attack", "skill", "smash", "all", "help", "guard", "block", "hit", "stagger", "down", "rise", "ko", "revive", "win", "call", "pour", "pass", "take", "fidget"]
const CREW := ["vig", "blitzo", "torque", "claude", "draper"]
const FASTEST := 110.0         # degrees a second a standing fox's tail may turn at
var arena: Node3D
var fails := 0
var checks := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what)

func _initialize() -> void:
	arena = Arena.new()
	root.add_child(arena)
	_run.call_deferred()

func wait(seconds: float) -> void:
	for k in int(seconds * 60.0):
		await process_frame

func _run() -> void:
	await process_frame
	for k in 5:
		arena.add_fox(CREW[k], Vector3((k - 2) * 1.2, 0, 2.5), PI)
	arena.add_enemy("foe", "tick", Vector3.ZERO)
	await wait(0.5)
	await _tails()
	if arena.has_method("_beat"):
		await _faces()
		await _moves()
		for shape in [Vector2i(844, 390), Vector2i(390, 844)]:
			for still in [false, true]:
				await _shown(shape, still)
	else:
		check(false, "the foxes have no moves of their own")
	print("CREW MOTION %s (%d checks, %d failed)" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(0 if fails == 0 else 1)

func tail(id: String) -> Quaternion:
	var s: Skeleton3D = arena.actors[id].mover.skel
	return s.get_bone_global_pose(s.find_bone("tail_01")).basis.get_rotation_quaternion()

func _tails() -> void:
	var was := {}
	var top := {}
	for k in 480:
		await process_frame
		for id in CREW:
			var now := tail(id)
			if was.has(id):
				top[id] = maxf(top.get(id, 0.0), rad_to_deg(now.angle_to(was[id])) * 60.0)
			was[id] = now
	var order: Array = top.values()
	order.sort()
	for id in CREW:
		check(top[id] < FASTEST, "%s's tail turns at %.0f degrees a second standing still" % [id, top[id]])
	check(order[4] < order[3] * 2.0, "the liveliest tail is %.1f times the next one" % (order[4] / order[3]))
	check(top.blitzo == order[4], "Blitzo still has the liveliest tail")

func jaw(id: String) -> float:
	var f = arena.actors[id].act.hand_face
	return f.mesh.get_blend_shape_value(f.slots.jaw_open)

func _faces() -> void:
	for id in CREW:
		check(jaw(id) == 0.0, "%s stands with his mouth shut" % id)
		arena.talk(id, 1.5, "Nobody checked the light, so I did.")
	var wide := {}
	for k in 90:
		await process_frame
		for id in CREW:
			wide[id] = maxf(wide.get(id, 0.0), jaw(id))
	await wait(0.3)
	for id in CREW:
		check(wide[id] > 0.15 and wide[id] < 0.7, "%s's mouth opens %.2f on a line" % [id, wide[id]])
		check(jaw(id) == 0.0, "%s's mouth is shut after it" % id)

func bone(id: String, name: String) -> Vector3:
	var s: Skeleton3D = arena.actors[id].mover.skel
	return s.global_transform * s.get_bone_global_pose(s.find_bone(name)).origin

## Plays one of his blows and watches his paws: they never go through the floor, a paw that is down stays where it
## is, the legs and hips work, the striking paw gets there, and he comes home.
func _blow(id: String, move: String) -> void:
	var a: Dictionary = arena.actors[id]
	var home: Vector3 = a.home
	var f: Dictionary = a.beats.facts(move)
	var knee := [INF, -INF]
	var hips := [INF, -INF]
	var low := INF
	var slid := 0.0
	var was := {}
	var reach := INF
	var when := ""
	var striker: String = f.trail[-1][0]
	arena.lunge(id, "foe", "melee", move)
	check(absf(arena.hits_at(id, move) - f.hit) < 0.001 and f.hit > f.go[1] - 0.05, "%s: %s lands after he does" % [id, move])
	for k in int((f.len + 0.15) * 60.0):
		await process_frame
		var skel: Skeleton3D = a.mover.skel
		for side in ["_l", "_r"]:
			var paw := bone(id, "foot" + side)
			low = minf(low, paw.y)
			# Planted: it was on the floor a frame ago and still is.
			if was.has(side) and paw.y < stand_at[id] + 0.012 and was[side].y < stand_at[id] + 0.012:
				var pace := Vector2(paw.x - was[side].x, paw.z - was[side].z).length() * 60.0
				if pace > slid:
					slid = pace
					when = "%.2f%s" % [a.beats.at, side]
			was[side] = paw
			var bend := rad_to_deg(skel.get_bone_pose_rotation(skel.find_bone("calf" + side)).get_angle())
			knee = [minf(knee[0], bend), maxf(knee[1], bend)]
		var hip := bone(id, "pelvis").y
		hips = [minf(hips[0], hip), maxf(hips[1], hip)]
		if absf(a.beats.at - f.hit) < 0.05:
			reach = minf(reach, Vector2(bone(id, striker).x, bone(id, striker).z).distance_to(Vector2.ZERO) - arena.actors.foe.girth)
	check(low > stand_at[id] - 0.06, "%s: %s puts a paw %.2f m through the floor" % [id, move, stand_at[id] - low])
	check(slid < 2.2, "%s: %s slides a planted paw at %.1f m/s (%s)" % [id, move, slid, when])
	check(knee[1] - knee[0] > 25.0, "%s: %s bends his knees by %.0f degrees" % [id, move, knee[1] - knee[0]])
	check(hips[1] - hips[0] > 0.12, "%s: %s moves his hips %.2f m" % [id, move, hips[1] - hips[0]])
	if move != "all":
		check(reach < 0.55, "%s: %s stops %.2f m short" % [id, move, reach])
	await wait(0.2)
	check(a.root.position.distance_to(home) < 0.02 and a.beats.clip == "" and a.beats.pivot.transform.is_equal_approx(Transform3D()), "%s is home and upright after %s" % [id, move])

var stand_at := {}

func ok_start(id: String, move: String) -> void:
	arena.gesture(id, move, "point")
	check(arena.actors[id].beats.clip == move, "%s does his %s" % [id, move])

func _moves() -> void:
	# Nobody shares a move: the same instant of the same kind of move is a different shape on each fox.
	# And the fight asks for them: a plain hit, a skill, a heavy one, one for everybody and a kind one are five moves.
	for skill in D.SKILL:
		if skill.begins_with("e_") or skill.begins_with("big_"):
			continue
		var k: Dictionary = D.SKILL[skill]
		var move: String = BattleView.move_of({"kind": k.kind, "skill": skill})
		var due: String = "attack" if skill in ["poke", "spam", "slop"] else "all" if k.kind in ["attack", "debuff"] and k.target == "all" \
			else ("smash" if k.get("pow", 0) > 90 else "skill") if k.kind in ["attack", "debuff"] else "call" if k.kind == "mark" else "help"
		if k.kind in ["attack", "heal", "buff", "debuff", "mark"] and skill not in ["spam", "slop", "close_loop"]:
			check(move == due, "%s is shown with his %s, not his %s" % [k.name, move, due])
	for id in CREW:
		stand_at[id] = minf(bone(id, "foot_l").y, bone(id, "foot_r").y)
		for move in MOVES:
			check(Book.MOVES[id].has(move), "%s has no %s of his own" % [id, move])
			for other in CREW:
				if other > id and move not in ["rise"]:
					check(Book.MOVES[id][move].keys != Book.MOVES[other][move].keys, "%s and %s share a %s" % [id, other, move])
		check(Book.STANCE[id].al != null, "%s stands ready his own way" % id)
	for id in CREW:
		var a: Dictionary = arena.actors[id]
		var smile: int = a.act.hand_face.slots.smile
		var glare: int = a.act.hand_face.slots.brow_down
		var face: MeshInstance3D = a.act.hand_face.mesh
		var before := bone(id, "pelvis").y
		arena.stand_ready(id)
		arena.face(id, Vector3.ZERO, 0.1, true)
		await wait(0.8)
		check(bone(id, "pelvis").y < before - 0.03, "%s stands ready on bent knees" % id)
		arena.set_reduced(true)
		await wait(0.3)
		check(bone(id, "pelvis").y > before - 0.02, "reduced motion stands %s up straight" % id)
		arena.set_reduced(false)
		await wait(0.8)
		check(bone(id, "pelvis").y < before - 0.03, "%s is ready again when motion comes back in the same fight" % id)
		for move in ["attack", "skill", "smash", "all"]:
			await _blow(id, move)
		# Scan, an item, the baton and waiting: his paws stay out of the floor, nothing whips, and he ends as he stood.
		for move in ["call", "pour", "pass", "take", "fidget"]:
			var low := INF
			var fast := 0.0
			var paw := {}
			ok_start(id, move)
			for k in int((a.beats.facts(move).len + 0.3) * 60.0):
				await process_frame
				for b in ["foot_l", "foot_r", "hand_l", "hand_r"]:
					var at := bone(id, b)
					if b.begins_with("foot"):
						low = minf(low, at.y)
					elif paw.has(b):
						fast = maxf(fast, at.distance_to(paw[b]) * 60.0)
					paw[b] = at
			check(low > stand_at[id] - 0.06, "%s: %s puts a paw %.2f m through the floor" % [id, move, stand_at[id] - low])
			check(fast < 26.0, "%s: %s throws a paw at %.0f m/s" % [id, move, fast])
			check(a.beats.clip == "" and a.beats.pivot.transform.is_equal_approx(Transform3D()), "%s is standing again after %s" % [id, move])
		# Nearly out: he stands lower for it, and up again when he's better.
		var tall := bone(id, "Head").y
		arena.spent(id, true)
		await wait(2.0)
		check(bone(id, "Head").y < tall - 0.05, "%s looks well and is nearly out (%.2f, then %.2f)" % [id, tall, bone(id, "Head").y])
		arena.spent(id, false)
		await wait(1.5)
		check(bone(id, "Head").y > tall - 0.05, "%s stands up again" % id)
		arena.lunge(id, "foe")
		await wait(a.beats.facts("attack").hit)
		check(face.get_blend_shape_value(glare) > 0.2, "%s means it" % id)
		await wait(1.6)
		check(face.get_blend_shape_value(glare) < 0.05, "%s's face rests after a strike" % id)
		arena.cast(id, Color.WHITE)
		check(a.beats.clip == "help", "%s has a way of helping of his own" % id)
		await wait(1.6)
		arena.guard(id)
		await wait(1.5)
		check(arena.guarding(id), "%s keeps his guard up" % id)
		arena.flinch(id, Color.WHITE, false, "foe")
		check(a.beats.clip == "block", "%s takes it on his guard" % id)
		await wait(0.8)
		check(arena.guarding(id), "%s's guard is still up after a blow" % id)
		arena.open_up(id)
		await wait(0.4)
		check(not arena.guarding(id) and a.beats.clip == "", "%s opens up on his turn" % id)
		# A blow he only shrugs off (resist, null) is not a guard: the next one lands as it should.
		for heavy in [false, true]:
			arena.flinch(id, Color.WHITE, false, "foe", true)
			check(a.beats.clip == "block" and not arena.guarding(id), "%s shrugs one off without guarding" % id)
			if heavy:
				await wait(1.0)
				check(a.beats.clip == "", "%s's paws come down again after it" % id)
			arena.flinch(id, Color.WHITE, heavy, "foe")
			check(a.beats.clip == ("stagger" if heavy else "hit"), "the next %s one on %s lands (%s)" % ["heavy" if heavy else "plain", id, a.beats.clip])
			await wait(1.2)
		arena.flinch(id, Color.WHITE, false, "foe")
		check(a.beats.clip == "hit", "%s takes a hit his own way" % id)
		await wait(0.3)
		arena.flinch(id, Color.WHITE, true, "foe")
		check(a.beats.clip == "stagger", "%s reels from a heavy one" % id)
		arena.knock_down(id)
		check(a.beats.clip == "down", "%s going down replaces the flinch" % id)
		await wait(1.5)
		check(a.beats.clip == "down" and bone(id, "pelvis").y < before - 0.4, "%s stays down on the floor" % id)
		arena.flinch(id, Color.WHITE, false, "foe")
		await wait(0.8)
		check(a.beats.clip == "down", "a hit on %s while he is down leaves him down" % id)
		arena.stand_up(id)
		await wait(1.2)
		check(a.beats.clip == "" and bone(id, "pelvis").y > before - 0.25, "%s gets up" % id)
		arena.knock_out(id)
		await wait(1.3)
		check(a.beats.clip == "ko" and bone(id, "Head").y < 0.6, "%s lies where he fell (head at %.2f m)" % [id, bone(id, "Head").y])
		arena.set_reduced(true)
		await wait(0.1)
		check(a.act.pose_name == "slump" and a.root.rotation.x < -0.4, "reduced motion keeps %s lying as he was" % id)
		check(arena.actors[id].beats.clip == "", "reduced motion plays none of %s's moves" % id)
		arena.set_reduced(false)
		arena.revive(id)
		check(a.beats.clip == "revive", "%s comes back his own way" % id)
		await wait(0.3)
		check(face.get_blend_shape_value(smile) > 0.1, "%s is glad to be back" % id)
		await wait(1.4)
		arena.place(id, a.home, PI)
		await wait(0.4)
	# Reduced motion: he guards by crossing his arms, and they stay crossed through every blow till his next turn.
	arena.set_reduced(true)
	for id in CREW:
		var a: Dictionary = arena.actors[id]
		arena.guard(id)
		for blow in [[false, false], [true, false], [false, true]]:
			arena.flinch(id, Color.WHITE, blow[0], "foe", blow[1])
			await wait(0.6)
			check(arena.guarding(id) and a.act.pose_name == "cross", "reduced motion: %s's guard is up and his arms are %s after a%s blow" % [id, "'" + a.act.pose_name + "'", " heavy" if blow[0] else " soft" if blow[1] else ""])
		arena.open_up(id)
		await wait(0.2)
		check(a.act.pose_name == "", "reduced motion: %s uncrosses his arms on his turn" % id)
		arena.flinch(id, Color.WHITE, false, "foe", true)
		await wait(0.6)
		check(a.act.pose_name == "", "reduced motion: a blow %s only shrugs off leaves his arms down" % id)
	# Turned on while he guards, and off again.
	for id in CREW:
		arena.set_reduced(false)
		arena.guard(id)
		await wait(0.5)
		arena.set_reduced(true)
		await wait(0.1)
		check(arena.actors[id].act.pose_name == "cross", "reduced motion turned on keeps %s's guard to be seen" % id)
		arena.open_up(id)
	arena.set_reduced(false)
	# Beats and then something else at once: nobody's arms may jump.
	var worst := 0.0
	for id in CREW:
		var s: Skeleton3D = arena.actors[id].mover.skel
		var paw := s.find_bone("hand_l")
		arena.cast(id, Color.WHITE)
		await wait(0.3)
		var was := s.get_bone_global_pose(paw).origin
		arena.pose(id, "hero", "happy")
		for k in 30:
			await process_frame
			var now := s.get_bone_global_pose(paw).origin
			worst = maxf(worst, now.distance_to(was) * 60.0)
			was = now
	check(worst < 8.0, "called off mid-cast, a paw moves at %.1f m/s" % worst)

## Every move in the game, shown by the fight's own screen: a fox plays his own move for it and ends at home.
func _shown(shape: Vector2i, still: bool) -> void:
	root.size = shape
	arena.set_reduced(still)
	var how := " (%dx%d%s)" % [shape.x, shape.y, ", reduced motion" if still else ""]
	for id in CREW:
		arena.remove(id)
	arena.remove("foe")
	await process_frame
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var view := BattleView.new()
	view.core = st.new_battle([["tick", 1], ["flaky", 1]], 5, false)
	view.arena = arena
	layer.add_child(view)
	view.stand()
	check(arena.wide() == (shape.x > shape.y), "the screen is turned" + how)
	view.core.phase = "show"
	await wait(0.5)
	var crew: Array = view.core.front
	var foes: Array = view.core.alive(1)
	var turn := 0
	for skill in D.SKILL:
		var k: Dictionary = D.SKILL[skill]
		if k.kind not in ["attack", "heal", "buff", "debuff", "mark", "drain", "revive"]:
			continue
		var theirs: bool = skill.begins_with("e_") or skill.begins_with("big_") or skill in ["spam", "slop", "close_loop"]
		var who: int = foes[turn % 2] if theirs else crew[turn % 4]
		var other: int = crew[turn % 4] if theirs else foes[turn % 2]
		var ev := [{"t": "act", "who": who, "name": k.name, "kind": k.kind, "type": k.get("type", ""), "skill": skill}]
		if k.kind in ["attack", "drain"]:
			for d in (([crew[0], crew[1]] if theirs else foes) if k.target == "all" else [other]):
				ev.append({"t": "hit", "src": who, "dst": d, "dmg": 9, "aff": ["", "weak", "resist", "null"][turn % 4], "crit": false, "down": false, "ko": false, "type": "none"})
		elif k.kind == "mark":
			ev.append({"t": "mark", "dst": other})
		elif k.kind == "heal":
			ev.append({"t": "heal", "dst": who, "n": 5})
		else:
			ev.append({"t": "buff", "dst": other if k.kind == "debuff" else who, "stat": "def", "dir": -1 if k.kind == "debuff" else 1})
		var over := [false]
		var play := func(): await view._present(ev); over[0] = true
		play.call()
		var seen := ""
		var frames := 0
		var out := ""
		while not over[0] and frames < 600:
			await process_frame
			frames += 1
			if not theirs and arena.actors[view.keys[who]].beats.clip != "":
				var fox: Dictionary = arena.actors[view.keys[who]]
				seen = fox.beats.clip
				var f: Dictionary = fox.beats.facts(seen)
				# From the leap to the blow he is in the picture, and when it lands so is whoever gets it.
				if f.has("go") and fox.beats.at > f.go[0] + 0.05 and fox.beats.at < f.hit + 0.1:
					if not Rect2(0, 0, 1, 1).has_point(arena.on_screen(bone(view.keys[who], "spine_03"))):
						out += " %s@%.2f" % [view.keys[who], fox.beats.at]
					if absf(fox.beats.at - f.hit) < 0.02 and k.target == "one" and not Rect2(0, 0, 1, 1).has_point(arena.on_screen(arena.chest(view.keys[other]))):
						out += " " + view.keys[other]
		check(over[0], "%s is over in ten seconds" % k.name + how)
		check(out == "", "%s: out of the picture%s%s" % [k.name, out, how])
		if not theirs and not still:
			check(seen == BattleView.move_of(ev[0]), "%s plays %s, not %s" % [k.name, seen, BattleView.move_of(ev[0])] + how)
		await wait(0.7)
		for i in crew:
			var a: Dictionary = arena.actors[view.keys[i]]
			check(a.root.position.distance_to(a.home) < 0.03, "%s is in his place after %s" % [view.keys[i], k.name] + how)
		turn += 1
	# What is no blow at all is his own too: a Scan, an item, a Baton Pass, a dual tech.
	for part in [[{"t": "scan", "who": crew[2], "dst": foes[0]}, {crew[2]: "call"}], [{"t": "act", "who": crew[1], "name": "Coffee", "kind": "item", "type": ""}, {crew[1]: "pour"}],
			[{"t": "baton", "from": crew[0], "to": crew[3], "swap": false}, {crew[0]: "pass", crew[3]: "take"}]]:
		var did := {}
		var through := [false]
		var go := func(): await view._present([part[0]]); through[0] = true
		go.call()
		while not through[0]:
			await process_frame
			for i in part[1]:
				var c: String = arena.actors[view.keys[i]].beats.clip
				if c != "":
					did[i] = c
		check(did == ({} if still else part[1]), "%s is shown with %s, not %s" % [part[0].t, did, part[1]] + how)
		await wait(1.3)
	# Nobody asks anything of them for a while: one does something about it, and it isn't the one who's up.
	arena.select(view.keys[crew[0]], true)
	var idle := {}
	for k in 660:
		await process_frame
		for i in crew:
			if arena.actors[view.keys[i]].beats.clip != "":
				idle[view.keys[i]] = arena.actors[view.keys[i]].beats.clip
	check(idle.is_empty() if still else (idle.size() >= 1 and idle.values().all(func(c): return c == "fidget") and not idle.has(view.keys[crew[0]])), "left alone for eleven seconds: %s" % idle + how)
	arena.select("", false)
	# SHIP IT on two who are down, and one of them lives through it: he gets up, as the rules have him.
	for i in foes:
		arena.knock_down(view.keys[i])
	view.core.units[foes[1]].ko = true
	await view._present([{"t": "all_out", "who": crew[0], "crew": crew.duplicate()}, {"t": "hit", "src": crew[0], "dst": foes[0], "dmg": 9, "aff": "", "crit": false, "down": false, "ko": false, "type": "none"},
		{"t": "hit", "src": crew[0], "dst": foes[1], "dmg": 9, "aff": "", "crit": false, "down": false, "ko": true, "type": "none"}])
	check(not arena.actors[view.keys[foes[0]]].down, "an enemy who lives through SHIP IT gets up again" + how)
	check(arena.actors[view.keys[foes[1]]].ko, "and one who doesn't stays down" + how)
	layer.queue_free()
	for id in arena.actors.keys():
		arena.remove(id)
	await process_frame
