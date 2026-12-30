extends SceneTree
## Films what every enemy does in a fight, through the game's own battle screen and cameras: waiting, each of its moves,
## winding up and letting go of a big one, being hit, resisting, soaking it up, going down and getting up, beating the
## crew, and going out.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --fixed-fps 30 \
##     --script res://tools/look_foe_fight.gd -- <folder> <enemy,enemy or all> [part,part or all]
## One picture a frame, and marks.txt says which part starts where. The hits are made up; nothing depends on the dice.
const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Campaign = preload("res://campaign/campaign.gd")
const PARTS := ["idle", "moves", "big", "hit", "weak", "resist", "absorb", "down", "cheer", "ko"]
var folder := ""
var n := 0
var going := false
var done := false
var view: Control
var marks := []

func _initialize() -> void:
	_run.call_deferred()

func _process(_delta: float) -> bool:
	if going:
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [folder, n], 0.9)
		n += 1
	return done

func hit(src: int, dst: int, dmg: int, more := {}) -> Dictionary:
	var h := {"t": "hit", "src": src, "dst": dst, "dmg": dmg, "aff": "", "crit": false, "down": false, "ko": false, "type": "none", "stagger": false}
	h.merge(more, true)
	return h

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	folder = a[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var who: Array = Array(a[1].split(",")) if a.size() > 1 and a[1] != "all" else D.ENEMY.keys()
	var parts: Array = Array(a[2].split(",")) if a.size() > 2 and a[2] != "all" else PARTS
	root.content_scale_size = Campaign.WIDE_BASE if root.size.x > root.size.y * 1.15 else Campaign.TALL_BASE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	for id in who:
		var st := State.new(State.fresh("vig", "normal"))
		st.start_arc(0)
		arena.go_studio(0, D.ARCS[0].accent)
		var layer := CanvasLayer.new()
		root.add_child(layer)
		view = BattleView.new()
		view.core = st.new_battle([[id, 5], ["tick", 1]], 5, false)
		view.arena = arena
		layer.add_child(view)
		view.stand()
		var core = view.core
		var it: int = core.alive(1)[0]
		var crew: Array = core.front
		core.phase = "show"
		view._draw_top()
		view._draw_cards()
		arena.shot_settle(0.0)
		for k in 20: await process_frame
		going = true
		var turn := 0
		var use := func(skill: String):
			var s: Dictionary = D.SKILL[skill]
			var to: int = crew[turn % 4]
			turn += 1
			var ev := [{"t": "turn", "who": it}, {"t": "act", "who": it, "name": s.name, "kind": s.kind, "type": s.get("type", ""), "skill": skill}]
			if s.kind in ["attack", "drain"]:
				for d in (crew if s.target == "all" else [to]):
					ev.append(hit(it, d, 22, {"type": s.get("type", "none")}))
			else:
				ev.append({"t": "buff", "dst": it, "stat": s.get("stat", "def"), "dir": 1})
			await view._present(ev)
		for p in parts:
			var big: String = D.ENEMY[id].get("big", "")
			if p == "big" and big == "":
				continue
			marks.append([n, id, p])
			match p:
				"idle":
					arena.shot_foe(view.keys[it], 0.3)
					await create_timer(1.8).timeout
				"moves":
					for m in D.ENEMY[id].moves:
						if m[0] in D.SKILL and D.SKILL[m[0]].kind in ["attack", "drain", "buff"]:
							marks.append([n, id, m[0]])
							await use.call(m[0])
					for m in D.ENEMY[id].moves:      # and its other blow, where one move takes turns with two
						if D.ENEMY[id].moves.filter(func(x): return x[0] in D.SKILL and D.SKILL[x[0]].kind == "attack" and D.SKILL[x[0]].target == "one").size() == 1 and m[0] in D.SKILL and D.SKILL[m[0]].kind == "attack" and D.SKILL[m[0]].target == "one":
							marks.append([n, id, m[0]])
							await use.call(m[0])
				"big":
					await view._present([{"t": "turn", "who": it}, {"t": "charge", "who": it, "move": big, "name": D.SKILL[big].name}])
					await create_timer(1.0).timeout
					marks.append([n, id, big])
					await use.call(big)
				"hit": await view._present([{"t": "act", "who": crew[0], "name": "Attack", "kind": "attack", "type": "none", "skill": "poke"}, hit(crew[0], it, 24)])
				"weak": await view._present([{"t": "act", "who": crew[2], "name": "Assert", "kind": "attack", "type": "test", "skill": "assert"}, hit(crew[2], it, 61, {"aff": "weak", "stagger": true})])
				"resist": await view._present([{"t": "act", "who": crew[1], "name": "Attack", "kind": "attack", "type": "none", "skill": "poke"}, hit(crew[1], it, 9, {"aff": "resist"})])
				"absorb": await view._present([{"t": "act", "who": crew[1], "name": "Attack", "kind": "attack", "type": "none", "skill": "poke"}, {"t": "absorb", "dst": it, "n": 20}])
				"down":
					await view._present([{"t": "act", "who": crew[3], "name": "Smash Stamp", "kind": "attack", "type": "break", "skill": "smash_stamp"}, hit(crew[3], it, 61, {"aff": "weak", "down": true})])
					arena.shot_foe(view.keys[it], 0.3)
					await create_timer(0.8).timeout
					await view._present([{"t": "stand", "who": it}])
					await create_timer(0.6).timeout
				"cheer":
					for c in crew:
						arena.knock_out(view.keys[c])
					arena.shot_foe(view.keys[it], 0.3)
					await view._present([{"t": "lose"}])
					for c in crew:
						arena.revive(view.keys[c])
					await create_timer(1.4).timeout
				"ko":
					await view._present([{"t": "act", "who": crew[0], "name": "Deploy", "kind": "attack", "type": "ship", "skill": "deploy"}, hit(crew[0], it, 99, {"aff": "weak", "ko": true})])
					await create_timer(0.6).timeout
			await create_timer(0.2).timeout
		going = false
		layer.queue_free()
		arena.clear_enemies()
		await process_frame
	var f := FileAccess.open(folder + "/marks.txt", FileAccess.WRITE)
	for m in marks: f.store_line("%d %s %s" % m)
	f.close()
	done = true
