extends SceneTree
## Picking a target with a finger (Duff, Dec 21: "Fix the buttons"; Codex review of PR 23): a tap in the
## middle of each enemy's button picks that enemy, no button hides another, each one is on its enemy and
## on the screen, and its whole name fits. Real taps through the window's input, at the real screen size,
## on every line-up in the game: mobs, mid-bosses and pairs, one to three at a time.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 390x844 \
##       --script res://tests/campaign_target_taps.gd -- [folder for pictures]
## Last line: CAMPAIGN TARGET TAPS PASS (<size>, <n> taps) or CAMPAIGN TARGET TAPS FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const BattleView = preload("res://campaign/battle_view.gd")
const Campaign = preload("res://campaign/campaign.gd")
const MIN_PX := 44.0           # the upright floor the layout test uses
var shots := ""
var fails := 0
var taps := 0
var got := {}

func _initialize() -> void:
	_run.call_deferred()

func fail(why: String) -> void:
	fails += 1
	print("FAIL  ", why)

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		shots = a[0]
		DirAccess.make_dir_recursive_absolute(shots)
	State.save_path = "user://campaign_target_taps.cfg"
	var s := root.size
	root.content_scale_size = Campaign.WIDE_BASE if s.x > s.y * 1.15 else Campaign.TALL_BASE
	Engine.time_scale = 3.0
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	for arc in D.ARCS.size():
		for foes in D.ARCS[arc].pool + [D.ARCS[arc].mid, D.ARCS[arc].pair]:
			await _line_up(arena, arc, foes)
	Engine.time_scale = 1.0
	print("CAMPAIGN TARGET TAPS PASS (%dx%d, %d taps)" % [s.x, s.y, taps] if fails == 0 and taps > 0 else "CAMPAIGN TARGET TAPS FAIL (%dx%d, %d problems, %d taps)" % [s.x, s.y, fails, taps])
	quit(0 if fails == 0 and taps > 0 else 1)

func _line_up(arena: Arena, arc: int, foes: Array) -> void:
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(arc)
	arena.go_studio(arc, D.ARCS[arc].accent)
	var team := []
	for id in foes:
		team.append([id, 1])
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var view := BattleView.new()
	view.core = st.new_battle(team, 5, false)
	for u in view.core.units:
		u.hp = 9999
		u.mhp = 9999
	view.arena = arena
	view.lead = "vig"
	for id in foes:      # as in the middle of a fight: the button says WEAK! over the name
		view.core.known[id] = D.TYPES.duplicate()
	layer.add_child(view)
	view.stand()
	var name := "%s_%s" % [D.ARCS[arc].id, "_".join(foes)]
	for k in foes.size():
		# From the menu, as in play, a different fox's turn each time; the last one with motion reduced,
		# where the camera cuts instead of moving.
		arena.set_reduced(k == foes.size() - 1)
		view.core.phase = "input"
		view.core.cur = view.core.front[(k + 1) % 4]
		view._show_menu("main")
		await create_timer(0.6).timeout
		view._pick_target({"kind": "skill", "skill": "deploy"} if k % 2 else {"kind": "attack"}, "one")
		# Until they are all there and full size. A fixed wait measured them while they were still popping in
		# when the machine was slow: 43 px of 72.
		var pads := []
		for w in 600:
			await process_frame
			pads = view.over.get_children().filter(func(b): return b is Button and b.text != "BACK")
			if pads.size() == foes.size() and pads.all(func(b): return b.scale.is_equal_approx(Vector2.ONE)):
				break
		if not pads.all(func(b): return b.scale.is_equal_approx(Vector2.ONE)):
			fail("%s: the target buttons never finished growing in" % name)
			break
		if pads.size() != foes.size():
			fail("%s: %d target buttons, not %d" % [name, pads.size(), foes.size()])
			break
		_check(name, pads)
		for i in pads.size():      # and it is on its own enemy, not where the enemy was while the camera moved
			var on: Vector2 = arena.cam.unproject_position(arena.chest(view.keys[view.core.alive(1)[i]]))
			var off: float = on.distance_to(pads[i].get_global_rect().get_center()) * root.get_final_transform().get_scale().x
			if off > 12.0:
				fail("%s: target %d is %d px away from its enemy%s" % [name, i + 1, off, ", motion reduced" if arena.reduced else ""])
		if k == 0 and shots != "":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%dx%d.png" % [shots, name, root.size.x, root.size.y])
		got = {}
		var want: int = view.core.alive(1)[k]
		view.chosen.connect(func(act): got = act, CONNECT_ONE_SHOT)
		_tap(pads[k].get_global_rect().get_center())
		for w in 5:
			await process_frame
		taps += 1
		if got.get("target", -1) != want:
			fail("%s: a tap on enemy %d (%s) picked %s" % [name, k + 1, view.core.units[want].name, "nothing" if got.is_empty() else "enemy %d" % (view.core.alive(1).find(got.target) + 1)])
			if got.is_empty():
				view.chosen.emit({})
	view.queue_free()
	layer.queue_free()
	arena.clear_enemies()
	await process_frame

func _check(name: String, pads: Array) -> void:
	var k: float = root.get_final_transform().get_scale().x
	for i in pads.size():
		var b: Button = pads[i]
		var box := b.get_theme_stylebox("normal")
		var wide: float = b.get_theme_font("font").get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		if wide > b.size.x - box.content_margin_left - box.content_margin_right + 1.0:
			fail("%s: '%s' is cut off, %d wide in %d" % [name, b.text.replace("\n", " "), wide, b.size.x])
		if b.get_theme_font_size("font_size") * k < 10.0:
			fail("%s: '%s' is only %.0f px tall" % [name, b.text, b.get_theme_font_size("font_size") * k])
		var r: Rect2 = pads[i].get_global_rect()
		if r.size.x * k < MIN_PX or r.size.y * k < MIN_PX:
			fail("%s: target %d is %dx%d px" % [name, i + 1, r.size.x * k, r.size.y * k])
		if not root.get_visible_rect().grow(1).encloses(r):
			fail("%s: target %d runs off the screen" % [name, i + 1])
		for j in range(i + 1, pads.size()):
			var o := r.intersection(pads[j].get_global_rect())
			if o.size.x > 2 and o.size.y > 2:
				fail("%s: targets %d and %d overlap by %dx%d px" % [name, i + 1, j + 1, o.size.x * k, o.size.y * k])

func _tap(at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
