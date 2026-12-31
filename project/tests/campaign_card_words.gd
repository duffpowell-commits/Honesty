extends SceneTree
## Every answer on every campaign card can be read whole, held both ways: no button cuts its words off, every button is
## inside its card, clear of the others and of the card's own words, and big enough for a thumb. The answers come from
## campaign.gd itself and from the events, so a new card is checked without being added here.
##
## And no words a player can read still call the two moves by their old names (Duff, Dec 30: Baton Pass is PUSH COMMIT,
## One More is RERUN; the code keeps the old ones).
##
##   godot --headless --path project --script res://tests/campaign_card_words.gd      # CAMPAIGN CARD WORDS PASS

const Campaign = preload("res://campaign/campaign.gd")
const Story = preload("res://campaign/story.gd")
const Archive = preload("res://campaign/archive_events.gd")
const Dashboard = preload("res://tests/dashboard_baton_tests.gd")
# A phone held sideways, a 4:3 tablet and a phone held upright, in the campaign's own units.
const SHAPES := {"844x390": Vector2(1082, 500), "1024x768": Vector2(667, 500), "390x844": Vector2(540, 1169)}
const THUMB := 60.0      # units: 47 px on the sideways phone

var problems := 0
var cards := 0

func _initialize() -> void:
	run.call_deferred()

func bad(what: String) -> void:
	problems += 1
	print("FAIL  " + what)

## [title, body, [answers], text size or none] of every card this checks.
func every_card() -> Array:
	var out := []
	for e in Story.PIPELINE_EVENTS:
		out.append([e.title, e.body, [e.options[0][0], e.options[1][0]]])
	for id in Archive.EVENTS:
		var e: Dictionary = Archive.EVENTS[id]
		for px in [0, 26, 30]:      # the plain card, and the measured one at both text sizes
			out.append([e.title, "", [e.options.first.label, e.options.second.label], px])
	var source := FileAccess.get_file_as_string("res://campaign/campaign.gd")
	var answer := RegEx.create_from_string("\\[\"[a-z_]+\", \"((?:[^\"\\\\]|\\\\.)+)\"")
	var found := {}
	for m in answer.search_all(source):
		found[m.get_string(1).replace("%s", "Blitzo").c_unescape()] = true
	if found.size() < 25 or not found.has("Change the lineup, then retry"):
		bad("only %d answers found in campaign.gd: this check no longer reads it right" % found.size())
	for words in found:
		out.append(["ANY CARD", "Everything is as it was before the fight.", [words, "Back"]])
	out.append(["THE CREW IS DOWN", "One line.\n\nEverything is as it was before the fight.",
		["Retry the fight", "Change the lineup, then retry", "Switch to Safe Mode and retry", "Save and quit to title"]])
	return out

## The old names in what a player can read, in every folder of the game: a script's texts, whichever quotes they are in,
## comments left out; and scenes, data and pages whole. Not looked at: tests/ and tools/, which never ship; READMEs and
## other .md files, which are ours; and .godot/, which is made from the rest. Ordinary "one more" stays: "One more floor",
## "One more thing", the card ONE MORE LOOK, and the action id "one_more".
const NOT_READ := ["res://tests", "res://tools", "res://.godot"]
const READ := ["gd", "tscn", "tres", "json", "cfg", "csv", "txt", "html", "godot"]
var texts := 0
var files := 0
var in_script := RegEx.create_from_string("#[^\\n]*|\"\"\"[\\s\\S]*?\"\"\"|'''[\\s\\S]*?'''|\"(?:[^\"\\\\\\n]|\\\\[\\s\\S])*\"|'(?:[^'\\\\\\n]|\\\\[\\s\\S])*'")
var old := RegEx.create_from_string("(?i:baton[ -]?pass|pass(es|ed)? (the )?baton)|\\bBATON\\b|\\bBaton\\b|ONE MORE(?! LOOK)|One More")

## The texts in this script that still use an old name.
func old_in(source: String) -> Array:
	var out := []
	for m in in_script.search_all(source):
		if m.get_string().begins_with("#"):
			continue
		texts += 1
		if old.search(m.get_string()) != null:
			out.append(m.get_string())
	return out

## [file, text] for every old name under this folder.
func old_under(folder: String) -> Array:
	var out := []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() not in READ:
			continue
		files += 1
		var path := folder.path_join(file)
		var source := FileAccess.get_file_as_string(path)
		if file.get_extension() == "gd":
			out.append_array(old_in(source).map(func(t): return [path, t]))
		else:
			out.append_array(Array(source.split("\n")).filter(func(l): return old.search(l) != null).map(func(l): return [path, l.left(120)]))
	for sub in DirAccess.get_directories_at(folder):
		if folder.path_join(sub) not in NOT_READ:
			out.append_array(old_under(folder.path_join(sub)))
	return out

func old_names() -> void:
	# The check itself first: what it has to find, and what it has to leave alone (Codex, Dec 30: it missed both of the
	# first two, one for its quotes and one for its folder).
	for t in ["var a = 'ONE MORE'", "var a = \"BATON PASS\"", "var a := \"\"\"First line.\nTap BATON PASS.\"\"\"", "f(\"a # b\", \"passes the baton\")",
			"var a = \"it's\" + 'a \"Baton Pass\"'", "x = [\"SECOND BATON PASS\", 1]      # words", "var a = \"she said \\\"One More\\\"\""]:
		if old_in(t).size() != 1:
			bad("the check for old names misses %s" % t)
	for t in ["# BATON PASS, as it was", "x = 1      # \"ONE MORE\"", "## it's 'Baton Pass' in the code", "var a = \"One more floor.\"", "a = \"ONE MORE LOOK\"", "a = {\"t\": \"one_more\"}", "a = \"baton\""]:
		if not old_in(t).is_empty():
			bad("the check for old names stops at %s" % t)
	var deep := "user://old_names/a/b"
	DirAccess.make_dir_recursive_absolute(deep)
	for f in [["one.gd", "var caption = 'ONE MORE'"], ["two.json", "{\"say\": \"BATON PASS\"}"], ["three.md", "BATON PASS"]]:
		var file := FileAccess.open(deep.path_join(f[0]), FileAccess.WRITE)
		file.store_string(f[1])
		file.close()
	var hit: Array = old_under("user://old_names").map(func(h): return h[0].get_file())
	hit.sort()
	if hit != ["one.gd", "two.json"]:
		bad("two folders down, the check for old names finds %s" % [hit])
	for f in ["one.gd", "two.json", "three.md"]:
		DirAccess.remove_absolute(deep.path_join(f))
	for d in [deep, "user://old_names/a", "user://old_names"]:
		DirAccess.remove_absolute(d)

	texts = 0
	files = 0
	for h in old_under("res://"):
		bad("%s still says %s" % h)
	print("old names: %d files, %d texts read" % [files, texts])
	if not FileAccess.file_exists("res://fox_walk/vig_mover.gd") or files < 80 or texts < 10000:
		bad("only %d files and %d texts read: this check no longer reads them all" % [files, texts])

func run() -> void:
	old_names()
	for shape in SHAPES:
		var game: Campaign = Dashboard.ClearProbe.new()
		root.add_child(game)
		game.set_process(false)
		game.screen.size = SHAPES[shape]
		for c in every_card():
			var buttons := []
			for k in c[2].size():
				buttons.append(["a%d" % k, c[2][k]])
			game._draw_card(c[0], c[1], buttons, Color.WHITE, false, c[3] if c.size() > 3 else 0)
			await process_frame
			look(game, "%s, %s" % [shape, c[0]], c[2])
			cards += 1
		game.free()
	print("CAMPAIGN CARD WORDS %s (%d cards)" % ["PASS" if problems == 0 else "FAIL", cards])
	quit(int(problems > 0))

func look(game: Campaign, where: String, answers: Array) -> void:
	var screen := Rect2(Vector2.ZERO, game.screen.size)
	var card := Rect2()
	for p in game.screen.find_children("*", "Panel", true, false):
		if not p.is_queued_for_deletion():
			card = p.get_global_rect()
	var taken := []
	for l in game.screen.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion() and l.text != "":
			taken.append(l.get_global_rect())
	if not screen.encloses(card):
		bad("%s: the card is off the screen (%s)" % [where, card])
	var seen := []
	for b in game.screen.find_children("*", "Button", true, false):
		if b.is_queued_for_deletion():
			continue
		seen.append(b.text)
		var box: Rect2 = b.get_global_rect()
		var room: Vector2 = box.size - b.get_theme_stylebox("normal").get_minimum_size()
		var font: Font = b.get_theme_font("font")
		var px: int = b.get_theme_font_size("font_size")
		var folds: bool = b.autowrap_mode != TextServer.AUTOWRAP_OFF
		var need: Vector2 = font.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_CENTER, room.x if folds else -1.0, px)
		if need.x > room.x + 0.5 or need.y > room.y + 0.5:
			bad("%s: \"%s\" is cut off (needs %.0f x %.0f, has %.0f x %.0f)" % [where, b.text.replace("\n", " / "), need.x, need.y, room.x, room.y])
		if box.size.y < THUMB:
			bad("%s: \"%s\" is only %.0f tall" % [where, b.text, box.size.y])
		if not card.encloses(box):
			bad("%s: \"%s\" is off its card" % [where, b.text])
		for other in taken:
			if box.intersects(other):
				bad("%s: \"%s\" covers other words" % [where, b.text])
		taken.append(box)
	if seen != answers:
		bad("%s: shows %s, not %s" % [where, seen, answers])
