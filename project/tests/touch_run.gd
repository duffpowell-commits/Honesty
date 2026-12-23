extends SceneTree
## Plays the whole chapter with screen touches, the way a phone does: Start chapter, scan, the
## patty incident to Quality 2/2 (taps land while the foxes are still walking), both stations, the
## release desk to SHIPPED, then Studio phone and Studio map. Needs a real window:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 390x844 --script res://tests/touch_run.gd
## (and again at 844x390). Prints "TOUCH RUN PASS" or "TOUCH RUN FAIL". Clears user:// first.

var st: Control
var desk: Control
var failed := 0

func _initialize() -> void:
	for f in DirAccess.get_files_at("user://"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	st = load("res://studio.tscn").instantiate()
	root.add_child(st)
	_run()

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func frames(n: int) -> void:
	for k in n:
		await process_frame

func find_button(n: Node, txt: String) -> Button:
	if n is Button and txt in n.text and n.is_visible_in_tree():
		return n
	for c in n.get_children():
		var b := find_button(c, txt)
		if b:
			return b
	return null

## Scrolls the button into view, then a finger down and up on its centre.
func tap(b: Button) -> bool:
	if b == null:
		return false
	var sc := b.get_parent()
	while sc and not sc is ScrollContainer:
		sc = sc.get_parent()
	if sc:
		sc.ensure_control_visible(b)
		await frames(3)
	var at: Vector2 = root.get_final_transform() * b.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = at
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)
	await frames(4)
	return true

func press(txt: String) -> bool:
	var ok := await tap(find_button(root, txt))
	await frames(10)
	return ok

func _run() -> void:
	await frames(10)
	desk = st.desk
	var size := DisplayServer.window_get_size()
	var tag := "%dx%d" % [size.x, size.y]
	var ok := true
	for t in ["Start chapter", "Scan the patty", "Inspect the two"]:
		ok = await press(t) and ok
	check(ok and desk.visible, tag + ": Start chapter, scan and inspect open the desk")
	await frames(30)
	for i in [0, 1, 3, 4, 2]:
		await tap(desk.buttons[i] if i < 4 else desk.rest)
		await frames(15)   # the next tap lands mid-walk
	check(desk.quality() == 2 and desk.turns == 5, tag + ": the incident by touch, brief to verify, Quality %d/2" % desk.quality())
	var busy_frames := 0
	while desk.fox_floor.crew.busy() and busy_frames < 30 * 40:
		await process_frame
		busy_frames += 1
	check(not desk.fox_floor.crew.busy(), tag + ": the foxes settle after the last job (%.1f s)" % (busy_frames / 30.0))
	ok = await press("File proof")
	for t in ["Review station", "Three diagonal bars", "Lower crop", "Studio map", "Build station", "Receipt B",
			"Scripted touch resume", "Studio map", "Scope Creep"]:
		ok = await press(t) and ok
	for i in [3, 1, 2]:
		await tap(desk.buttons[i])
		await frames(15)
	check(ok and desk.delivered, tag + ": both stations and the release desk by touch, SHIPPED")
	ok = await press("Studio phone")
	check(ok and st.phone_page == "Messages", tag + ": Studio phone opens the phone")
	ok = await press("Close phone")
	ok = await press("Studio map") and ok
	check(ok and not desk.visible and st.scroll.visible, tag + ": Studio map goes back to the studio")
	print("TOUCH RUN PASS" if failed == 0 else "TOUCH RUN FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
