extends SceneTree
## Turning the phone while picking a target, on the real campaign screens (Codex review of PR 24): open the
## picker, turn the phone, tap one enemy, and that enemy is the one picked. Four ways: turned while the
## camera is still moving and after it has stopped, from upright and from sideways, on every enemy up.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 390x844 \
##       --script res://tests/campaign_turn_pick.gd
## Last line: CAMPAIGN TURN PICK PASS (<n> taps) or CAMPAIGN TURN PICK FAIL.

const State = preload("res://campaign/state.gd")
const Campaign = preload("res://campaign/campaign.gd")
const LIMIT := 80.0
var game: Node
var fails := 0
var taps := 0
var kinds := {}
var got := {}
var started := Time.get_ticks_msec()

func _initialize() -> void:
	_run.call_deferred()

func fail(why: String) -> void:
	fails += 1
	print("FAIL  ", why)

func stuck() -> bool:
	return (Time.get_ticks_msec() - started) / 1000.0 > LIMIT

func view() -> Node:
	for c in game.screen.get_children():
		if "core" in c and not c.is_queued_for_deletion():
			return c
	return null

func press(words: String) -> void:
	while not stuck():
		for b in game.screen.find_children("*", "Button", true, false):
			if b.text == words and b.is_visible_in_tree() and not b.is_queued_for_deletion():
				b.pressed.emit()
				await process_frame
				return
		await process_frame
	fail("never saw '%s'" % words)

func tap(at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)

func turn() -> bool:
	var was := root.size
	root.size = Vector2i(was.y, was.x)
	for k in 6:
		await process_frame
	return root.size == Vector2i(was.y, was.x)

func pads(v: Node) -> Array:
	return v.over.get_children().filter(func(b): return b is Button and b.text != "BACK" and not b.is_queued_for_deletion())

func _run() -> void:
	State.save_path = "user://campaign_turn_pick.cfg"
	Campaign.autoplay = false
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	st.data.step = "field"
	for n in st.data.field.map.nodes:
		if n.kind == "battle":
			while st.node_foes(n).size() < 3:      # a fight with three enemies
				n.seed += 1
			st.data.field.at = n.id
			break
	st.save()
	change_scene_to_file("res://campaign/campaign.tscn")
	while current_scene == null or current_scene.get("arena") == null:
		await process_frame
	game = current_scene
	game.prefs.sound = false
	await press("CONTINUE")
	while view() == null and not stuck():
		await process_frame
	var v := view()
	for u in v.core.units:
		u.hp = 99999
		u.mhp = 99999
	for k in 8:
		while not (v.core.phase == "input" and v.menu.get_child_count() > 0) and not stuck():
			await process_frame
		if stuck():
			fail("stuck before pick %d" % k)
			break
		var from := "upright" if root.size.y > root.size.x else "sideways"
		var moving := k % 4 < 2
		await press("ATTACK")
		if not moving:
			await create_timer(0.8).timeout
		if not await turn():
			fail("the window did not turn")
			break
		var foes: Array = v.core.alive(1)
		var t := Time.get_ticks_msec()
		while pads(v).size() != foes.size() and Time.get_ticks_msec() - t < 4000:
			await process_frame
		await create_timer(0.3).timeout
		var p := pads(v)
		var what := "pick %d, turned from %s %s" % [k + 1, from, "while the camera moved" if moving else "once it had stopped"]
		if p.size() != foes.size():
			fail("%s: %d buttons for %d enemies" % [what, p.size(), foes.size()])
			break
		for i in p.size():
			var on: Vector2 = game.arena.cam.unproject_position(game.arena.chest(v.keys[foes[i]]))
			var off: float = on.distance_to(p[i].get_global_rect().get_center()) * root.get_final_transform().get_scale().x
			if off > 12.0:
				fail("%s: button %d is %d px off its enemy" % [what, i + 1, off])
		var i := k % foes.size()
		got = {}
		v.chosen.connect(func(act): got = act, CONNECT_ONE_SHOT)
		tap(p[i].get_global_rect().get_center())
		for w in 5:
			await process_frame
		taps += 1
		kinds["%s %s" % [from, moving]] = true
		if got.get("target", -1) != foes[i]:
			fail("%s: a tap on enemy %d picked %s" % [what, i + 1, got])
			break
	if kinds.size() < 4:
		fail("only %d of the 4 ways were tried" % kinds.size())
	State.erase()
	print("CAMPAIGN TURN PICK PASS (%d taps)" % taps if fails == 0 else "CAMPAIGN TURN PICK FAIL (%d problems, %d taps)" % [fails, taps])
	quit(0 if fails == 0 else 1)
