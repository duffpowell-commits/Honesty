extends SceneTree
## A fight from start to finish at a steady pace, to record or to look at. Not a test.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 390x844 --fixed-fps 30 \
##       --script res://tests/campaign_fight_clip.gd -- [arc 0-4] [foes, comma separated] [level] [foes' level] [folder]
## With a folder it saves every frame there (30 a second). Godot's own --write-movie cuts an upright picture short.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const Auto = preload("res://campaign/autoplayer.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Campaign = preload("res://campaign/campaign.gd")
const LIMIT := 75.0
var folder := ""
var shot := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 4:
		folder = a[4]
		DirAccess.make_dir_recursive_absolute(folder)
		RenderingServer.frame_post_draw.connect(_save)
	var arc := int(a[0]) if a.size() > 0 else 0
	var foes: PackedStringArray = a[1].split(",") if a.size() > 1 else PackedStringArray(["stamp", "tick", "flaky"])
	State.save_path = "user://campaign_fight_clip.cfg"
	var s := root.size
	root.content_scale_size = Campaign.WIDE_BASE if s.x > s.y * 1.15 else Campaign.TALL_BASE
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(arc)
	for id in D.FOXES:
		st.data.foxes[id].lv = int(a[2]) if a.size() > 2 else 6
	var team := []
	for id in foes:
		team.append([id, int(a[3]) if a.size() > 3 else 6])
	arena.go_studio(arc, D.ARCS[arc].accent)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var view := BattleView.new()
	view.core = st.new_battle(team, 5, false)
	view.arena = arena
	view.lead = "vig"
	layer.add_child(view)
	var over := {"won": false}
	var play := func():
		over["won"] = await view.run()
		over["done"] = true
	play.call()
	var t := 0.0
	var seen := 0
	while not over.has("done") and t < LIMIT:
		await create_timer(0.1).timeout
		t += 0.1
		while seen < view.core.events.size():
			var e: Dictionary = view.core.events[seen]
			if e.t in ["act", "dual", "baton", "all_out", "one_more", "win", "lose"]:
				print("CLIP %5.1f %s %s" % [t, e.t, view.core.units[e.who].name + " " + str(e.get("name", "")) if e.has("who") else ""])
			seen += 1
		if view.core.phase == "input" and view.menu.get_child_count() > 0 and view.menu_mode == "main":
			await create_timer(0.75).timeout
			t += 0.75
			var act := Auto.choose(view.core)
			if act.kind == "attack" or (act.kind == "skill" and D.SKILL[act.skill].target == "one"):
				view._pick_target(act, "one")
				await create_timer(0.8).timeout
				t += 0.8
			view.chosen.emit(act)
			await create_timer(0.2).timeout
			t += 0.2
	await create_timer(0.5).timeout
	print("CLIP done, %.0f seconds, won: %s" % [t, over.won])
	quit(0)

func _save() -> void:
	root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [folder, shot], 0.92)
	shot += 1
