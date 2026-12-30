extends SceneTree
## Every line the campaign can say fits its dialogue box at phone sizes: the wrapped words end above
## SKIP, and SKIP sits inside the box. Lays out a real Label for each line (Codex review of PR #22:
## SKIP covered the third wrapped line). Last line CAMPAIGN DIALOGUE FIT PASS/FAIL.

const UI = preload("res://campaign/ui.gd")
const Story = preload("res://campaign/story.gd")
const Archive = preload("res://campaign/archive_events.gd")

var fails := 0

func _collect(v, out: Array) -> void:
	if v is String:
		out.append(v)
	elif v is Array:
		for x in v:
			_collect(x, out)
	elif v is Dictionary:
		for x in v.values():
			_collect(x, out)

func _words(line: String) -> String:
	var c := line.find(": ")
	var w := line.substr(c + 2) if c >= 0 and c <= 28 else line
	return w.replace("{lead}", "Draper")

func _initialize() -> void:
	var lines := []
	var consts: Dictionary = Story.new().get_script().get_script_constant_map()
	for k in consts:
		_collect(consts[k], lines)
	for event in Archive.EVENTS.values():
		lines.append_array(event.intro)
		for branch in event.options.values():
			lines.append_array(branch.reply)
	var holder := Control.new()
	root.add_child(holder)
	var worst := 0.0
	var checked := 0
	# Upright canvases (540 wide), and the sideways ones (Duff, Dec 19: wide everywhere): 844x390 is
	# 1082x500 on the campaign's wide canvas, 1920x1080 is 900x506, the narrowest wide shape (1.15:1)
	# is 900x782, and 900x500 is smaller than any real one.
	for size in [Vector2(540, 960), Vector2(540, 1170), Vector2(900, 500), Vector2(900, 506), Vector2(1082, 500), Vector2(900, 782)]:
		var wide: bool = size.x > size.y * 1.15
		for line in lines:
			var words := _words(line)
			if words.strip_edges() == "":
				continue
			var lay: Dictionary = UI.say_layout(words, size.x, size.y, wide)
			var l: Label = UI.label(holder, words, lay.text.position, UI.SAY_SIZE, UI.CREAM, UI.BODY, lay.text.size.x)
			await process_frame
			var real := Rect2(l.position, Vector2(l.size.x, l.get_combined_minimum_size().y))
			var box: Rect2 = lay.box
			var skip: Rect2 = lay.skip
			var ok: bool = real.end.y <= skip.position.y and real.end.x <= box.end.x and box.encloses(skip) and box.position.y > size.y * 0.3
			if wide:
				# Sideways SKIP sits beside the words: the words stay in the box and clear of SKIP, and the
				# speaker's portrait (64 above the box) stays on screen.
				ok = box.encloses(real) and not real.intersects(skip) and box.encloses(skip) and box.position.y - 64 >= 0 and box.position.y > size.y * 0.3
			if not ok:
				fails += 1
				print("FAIL  %dx%d  text ends y=%d, SKIP at y=%d, box top %d: %s" % [size.x, size.y, real.end.y, skip.position.y, box.position.y, words.left(60)])
			worst = maxf(worst, box.size.y)
			checked += 1
			l.queue_free()
	print("checked %d lines, tallest box %d px" % [checked, worst])
	print("CAMPAIGN DIALOGUE FIT PASS" if fails == 0 and checked > 100 else "CAMPAIGN DIALOGUE FIT FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
