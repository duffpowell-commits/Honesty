extends SceneTree
## Taps every labeled desk button where it was drawn when the screen opened, the way a thumb does,
## and checks the button that fired is the one whose label was under the finger. Also checks the
## buttons never move while you play (each action, the sync turn, SHIPPED) and that every one,
## Studio map included, is fully on screen. Run at all four sizes (needs a real window):
##   xvfb-run -a -s "-screen 0 2400x2400x24" godot --path . --rendering-driver opengl3 \
##     --resolution 390x844 --script res://tests/label_taps.gd
## (and 844x390, 1080x2340, 2340x1080). Prints "LABEL TAPS PASS" or "LABEL TAPS FAIL".

var st: Control
var desk: Control
var failed := 0
var tag := ""
var fired: Array = []
var deck: Array = []          # [button, label] in deck order
var drawn: Dictionary = {}    # label -> on-screen rect when the screen opened

func _initialize() -> void:
	for f in DirAccess.get_files_at("user://"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	st = load("res://studio.tscn").instantiate()
	root.add_child(st)
	_run()

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + tag + ": " + what)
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

func screen_rect(c: Control) -> Rect2:
	return root.get_final_transform() * c.get_global_rect()

func touch(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = at
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)
	await frames(4)

## Studio screens (not under test here): tap a button by its current place.
func press(txt: String) -> bool:
	var b := find_button(root, txt)
	if b == null:
		return false
	var sc := b.get_parent()
	while sc and not sc is ScrollContainer:
		sc = sc.get_parent()
	if sc:
		sc.ensure_control_visible(b)
		await frames(3)
	await touch(screen_rect(b).get_center())
	await frames(10)
	return true

## Remember where each desk button is drawn the moment the screen opens.
func record(when: String) -> void:
	await frames(20)
	drawn.clear()
	var screen := Rect2(Vector2.ZERO, Vector2(DisplayServer.window_get_size()))
	for pair in deck:
		var r := screen_rect(pair[0])
		drawn[pair[1]] = r
		check(pair[0].is_visible_in_tree() and screen.encloses(r),
			"%s: %s fully on screen (%s)" % [when, pair[1], r])

func stays_put(when: String) -> void:
	var moved := []
	for pair in deck:
		var r := screen_rect(pair[0])
		if not pair[0].is_visible_in_tree() or r.position.distance_to(drawn[pair[1]].position) > 0.5 \
				or r.size.distance_to(drawn[pair[1]].size) > 0.5:
			moved.append("%s %s->%s" % [pair[1], drawn[pair[1]].position, r.position])
	check(moved.is_empty(), "%s: no button moved %s" % [when, moved])

## Tap where `label` was drawn; the button that fires must be that label (or none if `live` is false).
func tap_label(label: String, live := true) -> void:
	var before := fired.size()
	await touch(drawn[label].get_center())
	await frames(12)
	var got: Array = fired.slice(before)
	if live:
		check(got == [label], "tap on drawn %s fires %s" % [label, got])
	else:
		check(got.is_empty(), "tap on done %s fires nothing %s" % [label, got])

func _run() -> void:
	await frames(10)
	var size := DisplayServer.window_get_size()
	tag = "%dx%d" % [size.x, size.y]
	desk = st.desk
	var labels := ["Vig", "Blitzo", "Torque", "Claude", "Coffee", "Studio phone", "Studio map"]
	var all: Array = desk.buttons + [desk.rest] + desk.nav
	for k in all.size():
		deck.append([all[k], labels[k]])
		all[k].pressed.connect(func(): fired.append(labels[k]))
	await frames(10)
	var start := find_button(root, "Start chapter")
	var start_at := screen_rect(start) if start else Rect2()
	await frames(10)
	check(start != null and screen_rect(start) == start_at, "Start chapter holds still")
	if start:
		await touch(start_at.get_center())
		await frames(10)
	check(find_button(root, "Start chapter") == null, "Start chapter by position opens the chapter")
	for t in ["Scan the patty", "Inspect the two"]:
		await press(t)
	check(desk.visible, "the desk opens")
	await record("incident")
	for i in 4:
		check(deck[i][0].text.begins_with(labels[i]), "button %d reads %s" % [i, labels[i]])
	for step in [["Vig", "after Vig's brief (sync next)"], ["Vig", ""], ["Blitzo", "after Blitzo"],
			["Claude", "after Claude"], ["Coffee", "after coffee"], ["Torque", "after Torque verifies"]]:
		await tap_label(step[0], step[1] != "")
		stays_put(step[1] if step[1] != "" else "after a tap on done Vig")
	check(desk.quality() == 2, "incident solved by position, Quality %d/2" % desk.quality())
	for k in 30 * 30:
		if not desk.fox_floor.crew.busy(): break
		await process_frame
	stays_put("after the foxes settle")
	await tap_label("Coffee")   # now "File proof • return to studio"
	check(not desk.visible, "File proof returns to the studio")
	for t in ["Review station", "Three diagonal bars", "Lower crop", "Studio map", "Build station", "Receipt B",
			"Scripted touch resume", "Studio map", "Scope Creep"]:
		await press(t)
	check(desk.visible and desk.finale, "the release desk opens")
	await record("release desk")
	for i in 4:
		check(deck[i][0].text.begins_with(labels[i]), "release button %d reads %s" % [i, labels[i]])
	for step in [["Claude", "after Claude restores"], ["Blitzo", "after Blitzo clears"], ["Torque", "after Torque ships"]]:
		await tap_label(step[0])
		stays_put(step[1])
	check(desk.delivered, "SHIPPED by position")
	await frames(30 * 3)
	stays_put("after the SHIPPED report fills in")
	await tap_label("Studio phone")
	check(st.phone_page == "Messages", "Studio phone opens the phone")
	await press("Close phone")
	check(desk.visible, "closing the phone returns to the desk")
	await frames(10)
	stays_put("back from the phone")
	await tap_label("Studio map")
	check(not desk.visible and st.scroll.visible, "Studio map goes back to the studio")
	print("LABEL TAPS PASS" if failed == 0 else "LABEL TAPS FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
