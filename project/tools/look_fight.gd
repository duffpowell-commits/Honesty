extends SceneTree
## Films a fight as the player sees it, HUD and cameras and all: every fox's attack, a small and a big skill, an
## all-enemies skill, a healing one, guarding, getting hit, going down and up, being knocked out, coming back, and the win.
##   xvfb-run -a -s "-screen 0 1700x1700x24" godot --path project --rendering-driver opengl3 --resolution 844x390 --fixed-fps 30 \
##     --script res://tools/look_fight.gd -- <folder> [fox,fox or all] [attack,small,big,all,help,guard,hit,down,ko,win or all]
## The hits are made up, so nothing here depends on the dice; what shows them is the game's own battle screen.
const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Campaign = preload("res://campaign/campaign.gd")
const PARTS := ["attack", "small", "big", "all", "help", "guard", "hit", "down", "ko", "win"]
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

func skill_of(id: String, big: bool, target: String, kinds: Array) -> String:
	var out := ""
	for l in D.FOX[id].learn:
		var s: Dictionary = D.SKILL[l[1]]
		if s.kind in kinds and (target == "" or s.target == target) and (out == "" or big):
			out = l[1]
	return out

func act(who: int, skill: String, kind := "") -> Dictionary:
	var s: Dictionary = D.SKILL[skill] if skill != "" else {"name": "Attack", "kind": "attack", "type": "none"}
	return {"t": "act", "who": who, "name": s.name, "kind": kind if kind != "" else s.kind, "type": s.get("type", ""), "skill": skill}

func hit(src: int, dst: int, dmg: int, more := {}) -> Dictionary:
	var h := {"t": "hit", "src": src, "dst": dst, "dmg": dmg, "aff": "", "crit": false, "down": false, "ko": false, "type": "none", "stagger": false}
	h.merge(more, true)
	return h

func show(ev: Array) -> void:
	await view._present(ev)

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	folder = a[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var who: Array = Array(a[1].split(",")) if a.size() > 1 and a[1] != "all" else D.FOXES
	var parts: Array = Array(a[2].split(",")) if a.size() > 2 and a[2] != "all" else PARTS
	root.content_scale_size = Campaign.WIDE_BASE if root.size.x > root.size.y * 1.15 else Campaign.TALL_BASE
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	for id in who:
		var st := State.new(State.fresh("vig", "normal"))
		if st.role_of(id) == "harness":
			st.assign("harness", "blitzo" if id != "blitzo" else "claude")
		for f in D.FOXES:
			st.data.foxes[f].lv = 31
		st.start_arc(0)
		arena.go_studio(0, D.ARCS[0].accent)
		var layer := CanvasLayer.new()
		root.add_child(layer)
		view = BattleView.new()
		view.core = st.new_battle([["tick", 1], ["flaky", 1]], 5, false)
		view.arena = arena
		layer.add_child(view)
		view.stand()
		var core = view.core
		core.phase = "input"
		var me: int = core.front.filter(func(i): return core.units[i].id == id)[0]
		var foe: Array = core.alive(1)
		core.cur = me
		view._draw_top()
		view._draw_cards()
		arena.shot_settle(0.0)
		for k in 20: await process_frame
		going = true
		for p in parts:
			marks.append([n, id, p])
			core.phase = "input"
			core.cur = me
			arena.select(id, true, D.FOX[id].color)
			arena.shot_turn(id)
			await create_timer(0.7).timeout
			core.phase = "show"
			match p:
				"attack": await show([act(me, "poke"), hit(me, foe[0], 24)])
				"small": await show([act(me, skill_of(id, false, "one", ["attack"])), hit(me, foe[1], 61, {"aff": "weak"})])
				"big": await show([act(me, skill_of(id, true, "one", ["attack"])), hit(me, foe[0], 142, {"crit": true})])
				"all": await show([act(me, skill_of(id, true, "all", ["attack"])), hit(me, foe[0], 48), hit(me, foe[1], 52)])
				"help": await show([act(me, skill_of(id, false, "", ["heal", "buff"]) if skill_of(id, false, "", ["heal", "buff"]) != "" else "patch"), {"t": "heal", "dst": me, "n": 40}])
				"guard":
					await show([act(me, "", "guard")])
					await show([{"t": "turn", "who": foe[0]}, act(foe[0], "slop"), hit(foe[0], me, 7)])
				"hit": await show([{"t": "turn", "who": foe[1]}, act(foe[1], "slop"), hit(foe[1], me, 22)])
				"down":
					await show([{"t": "turn", "who": foe[0]}, act(foe[0], "e_break"), hit(foe[0], me, 41, {"aff": "weak", "down": true})])
					await create_timer(0.7).timeout
					await show([{"t": "stand", "who": me}])
				"ko":
					await show([{"t": "turn", "who": foe[0]}, act(foe[0], "e_break"), hit(foe[0], me, 99, {"ko": true})])
					await create_timer(0.7).timeout
					await show([{"t": "revive", "dst": me}])
				"win": await show([{"t": "win"}])
			await create_timer(0.3).timeout
		going = false
		layer.queue_free()
		await process_frame
	var f := FileAccess.open(folder + "/marks.txt", FileAccess.WRITE)
	for m in marks: f.store_line("%d %s %s" % m)
	f.close()
	done = true
