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

## Every piece of text in the game's own scripts, comments left out.
func old_names() -> void:
	var literal := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"")
	var old := RegEx.create_from_string("(?i:baton[ -]?pass|pass(es|ed)? (the )?baton)|\\bBATON\\b|\\bBaton\\b|ONE MORE(?! LOOK)|One More")
	var texts := 0
	var folders := ["res://campaign", "res://episode", "res://"]
	for folder in folders:
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			for line in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				var at := 0
				for m in literal.search_all(line):
					if "#" in line.substr(at, m.get_start() - at):      # the rest of the line is a comment
						break
					at = m.get_end()
					texts += 1
					if old.search(m.get_string()) != null:
						bad("%s still says %s" % [file, m.get_string()])
	if texts < 3000:
		bad("only %d texts read: this check no longer reads them right" % texts)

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
