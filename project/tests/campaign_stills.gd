extends SceneTree
## Fixed stills of the fights and the places, for before/after pictures. The same foes, seeds and moments
## every run. Not a test: it prints where the pictures went.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 390x844 \
##       --script res://tests/campaign_stills.gd -- <out dir> [fights|places] [first] [last]

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Campaign = preload("res://campaign/campaign.gd")
const FIGHTS := [["mobs", 0, ["tick", "tick", "lint"]], ["false_green", 0, ["false_green"]], ["approvers", 0, ["greenlight", "rubberstamp"]],
	["hydra", 1, ["hydra"]], ["narrators", 1, ["confidence", "citation_needed"]], ["busy", 2, ["vanity", "flaky", "lint"]], ["creep", 2, ["creep"]],
	["wyrm", 3, ["wyrm"]], ["conflicts", 3, ["conflict", "orphan"]], ["foundry3", 4, ["halluc", "loopling", "vanity"]], ["fable", 4, ["shadow_fable"]], ["closers", 4, ["autopilot", "loop"]]]
var out := "/tmp/stills"
var arena: Arena

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	State.save_path = "user://campaign_stills.cfg"
	var s := root.size
	root.content_scale_size = Campaign.WIDE_BASE if s.x > s.y * 1.15 else Campaign.TALL_BASE
	arena = Arena.new()
	root.add_child(arena)
	await process_frame
	if a.size() > 1 and a[1] == "places":
		await _places()
	else:
		for k in range(int(a[2]) if a.size() > 2 else 0, int(a[3]) if a.size() > 3 else FIGHTS.size()):
			await _fight(FIGHTS[k])
	print("STILLS in ", out)
	quit(0)

func _hold(seconds: float) -> void:
	await create_timer(seconds).timeout

func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])

func _studio(arc: int, won: int, fight: bool) -> void:
	if arena.has_method("go_studio"):
		arena.call("go_studio", won, D.ARCS[arc].accent if fight else Color(0, 0, 0, 0))
	elif fight:
		arena.call("dress", D.ARCS[arc].tint, D.ARCS[arc].accent, "field")
	else:
		arena.call("dress", Color("#1b1626"), Color("#f2bf73"), "studio")

func _fight(f: Array) -> void:
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(f[1])
	var lv: int = D.ARCS[f[1]].mid_lv
	for id in D.FOXES:
		st.data.foxes[id].lv = lv
	var foes := []
	for id in f[2]:
		foes.append([id, lv])
	_studio(f[1], f[1], true)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var view := BattleView.new()
	view.core = st.new_battle(foes, 5, false)
	view.arena = arena
	view.lead = "vig"
	layer.add_child(view)
	view.run()
	await _hold(0.12)
	await _snap(f[0] + "_1_entrance")
	for w in 200:
		await _hold(0.05)
		if view.core.phase == "input" and view.menu.get_child_count() > 0:
			break
	await _hold(1.3)
	await _snap(f[0] + "_2_turn")
	for m in ["info", "skill", "item"]:      # info: from Dec 22
		if m == "info" and not view.has_method("_info"):
			continue
		view._show_menu(m)
		await _hold(0.8)
		await _snap(f[0] + "_2_" + m)
	view._pick_target({"kind": "item", "item": view.core.items.keys()[0]}, "ally")
	await _hold(0.6)
	await _snap(f[0] + "_3_ally")
	view._show_menu("main")
	await _hold(0.8)
	view._pick_target({"kind": "attack"}, "one")
	await _hold(0.9)
	await _snap(f[0] + "_3_target")
	view.chosen.emit({"kind": "attack", "target": view.core.alive(1)[0]})
	await _hold(0.62)
	await _snap(f[0] + "_4_hit")
	view.menu.hide()
	for w in 4:
		arena.call("shot_foe" if arena.has_method("shot_foe") else "shot_enemy", view.keys[view.core.alive(1)[-1]], 0.0)
		await _hold(0.05)
	await _snap(f[0] + "_5_enemy")
	for k in arena.actors:
		if arena.actors[k].kind == "enemy":
			arena.actors[k].root.visible = false
	if arena.has_method("line_up"):
		arena.call("line_up", view.core.front.map(func(i): return view.keys[i]))
	for w in 6:
		arena.shot_party(0.0)
		await _hold(0.04)
	await _snap(f[0] + "_6_party")
	view.queue_free()
	layer.queue_free()
	arena.clear_enemies()
	await process_frame

func _places() -> void:
	_studio(0, 4, false)
	var spots := [Vector3(-2.4, 0, 0.6), Vector3(-1.2, 0, 1.1), Vector3(0, 0, 1.3), Vector3(1.2, 0, 1.1), Vector3(2.4, 0, 0.6)]
	for k in 5:
		arena.add_fox(D.FOXES[k], spots[k], 0.0)
	arena.frame(Vector3(0, 1.6, 6.5), Vector3(0, 1.2, 0), 0.0, 48)
	await _hold(0.5)
	await _snap("studio_1_title")
	arena.hide_foxes()
	for sh in [["2_blitzo", Vector3(-3.6, 1.8, -2.2), Vector3(-6.0, 1.7, -6.4)], ["3_vig", Vector3(-2.6, 1.7, -2.4), Vector3(-3.4, 1.5, -6.4)],
			["4_draper", Vector3(0, 1.8, -2.2), Vector3(0.1, 1.6, -6.4)], ["5_torque", Vector3(2.7, 1.7, -2.4), Vector3(3.3, 1.5, -6.4)],
			["6_claude", Vector3(4.4, 1.8, -2.6), Vector3(5.8, 1.5, -6.4)], ["7_south", Vector3(0, 1.9, 0.6), Vector3(0, 1.9, 8.0)], ["0_empty", Vector3(0, 4.2, 9.2), Vector3(0, 0.9, -0.6)]]:
		arena.frame(sh[1], sh[2], 0.0, 62)
		await _hold(0.35)
		await _snap("studio_" + sh[0])
	for k in 5:
		arena.add_fox(D.FOXES[k], Vector3(-2.4 + k * 1.2, 0, -2.6 + absf(k - 2) * 0.3), 0.0)
	arena.frame(Vector3(0, 2.0, 3.6), Vector3(0, 1.0, -2.6), 0.0, 55)
	await _hold(0.35)
	await _snap("studio_8_days")
	for i in 5:
		var arc: Dictionary = D.ARCS[i]
		if arena.has_method("go_arc"):
			arena.call("go_arc", arc)
		else:
			arena.call("dress", arc.tint, arc.accent, "field")
		arena.hide_foxes()
		var cast := ["vig", "blitzo", "torque", "claude"]
		for k in 4:
			arena.add_fox(cast[k], Vector3(-2.6 + k * 0.95, 0, 0.9 + absf(k - 2) * -0.25), 0.75)
		for k in 2:
			arena.add_enemy("s%d" % k, arc.pair[k], Vector3(2.2 + k * 1.4, 0, -0.4 - k * 0.6), -1.0)
		arena.frame(Vector3(0.3, 2.4, 7.0), Vector3(0.3, 1.2, 0), 0.0, 48)
		await _hold(0.4)
		await _snap("arc%d_1_story" % (i + 1))
		arena.shot_face("torque", 0.0)
		await _hold(0.3)
		await _snap("arc%d_2_face" % (i + 1))
		arena.shot_enemy("s0", 0.0)
		await _hold(0.3)
		await _snap("arc%d_3_villain" % (i + 1))
		arena.hide_foxes()
		arena.clear_enemies()
		arena.frame(Vector3(0.0, 2.2, 5.4), Vector3(0, 1.6, -4.0), 0.0, 62)
		await _hold(0.3)
		await _snap("arc%d_0_empty" % (i + 1))
