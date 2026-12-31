extends SceneTree
## Films what a fox does between the blows, through the game's own battle screen: waiting (and what he does when nobody
## asks anything of him), waiting nearly out of health, Scan, an item, a Baton Pass, a dual tech.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --fixed-fps 30 \
##     --script res://tools/look_between.gd -- <folder> <fox,fox or all> [part,part or all]
const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Campaign = preload("res://campaign/campaign.gd")
const PARTS := ["fidget", "tired", "scan", "item", "baton", "take", "dual"]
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
		var me: int = core.front.filter(func(i): return core.units[i].id == id)[0]
		var mate: int = core.front.filter(func(i): return i != me)[0]
		core.phase = "show"
		core.cur = me
		view._draw_top()
		view._draw_cards()
		arena.shot_fox(id, 0.0)
		for k in 20: await process_frame
		going = true
		for p in parts:
			marks.append([n, id, p])
			match p:
				"fidget":
					arena.shot_fox(id, 0.0)
					await create_timer(1.0).timeout
					arena.actors[id].beats.start("fidget")
					await create_timer(2.6).timeout
				"tired":
					core.units[me].hp = 5
					view._draw_cards()
					await create_timer(2.8).timeout
					core.units[me].hp = core.units[me].mhp
					view._draw_cards()
					await create_timer(0.6).timeout
				"scan":
					arena.shot_turn(id, 0.0)
					await view._present([{"t": "scan", "who": me, "dst": core.alive(1)[0]}])
					await create_timer(0.8).timeout
				"item": await view._present([{"t": "act", "who": me, "name": "Coffee", "kind": "item", "type": ""}, {"t": "heal", "dst": mate, "n": 40}])
				"baton": await view._present([{"t": "baton", "from": me, "to": mate, "swap": false}])
				"take": await view._present([{"t": "baton", "from": mate, "to": me, "swap": false}])
				"dual":
					await view._dual_cutin({"who": me, "partner": mate, "name": "Dual", "line": ""})
			await create_timer(0.5).timeout
		going = false
		layer.queue_free()
		arena.clear_enemies()
		await process_frame
	var f := FileAccess.open(folder + "/marks.txt", FileAccess.WRITE)
	for m in marks: f.store_line("%d %s %s" % m)
	f.close()
	done = true
