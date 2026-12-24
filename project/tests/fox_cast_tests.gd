extends SceneTree
## Every fox wears his own body and his own face, looked at where the player sees them: the actor the arena really
## puts on the floor, the dialogue box, the ROLES screen and the "who takes it" list.
##
## Who is who is written down here on purpose, not read from the game's own tables, so a fox pointed at the wrong
## model or painting fails, and so does the right file name with another fox inside it.
##   godot --headless --path project --script res://tests/fox_cast_tests.gd
## Last line: FOX CAST PASS or FOX CAST FAIL.

const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
const SKINS := {"vig": "fox_vig", "blitzo": "fox_blitzo", "torque": "fox_torque", "claude": "fox_claude", "draper": "fox_draper"}
const NAMES := {"vig": "Vig", "blitzo": "Blitzo", "torque": "Torque", "claude": "Claude", "draper": "Draper"}
## SHA-256 of each painting. Repainted one? Look at it in the game, then put its new number here (`sha256sum portraits/*.png`).
const FACES := {
	"vig": "029e08d8cbdb93adcb73c73139404d35b32ae529d7bcef0b46a071d20e1b1be5",
	"blitzo": "c5b99da0e734aeda718db275ceb4103c39c061b98eec1d05fc8635667c0aed93",
	"torque": "78fc2c63b37e975bdbb502c8fe0b6b7c1079de6b734f2d593afe7b9f932f2da7",
	"claude": "435a4fd8790299814fbc1729a27e7c47b2031b6b755612f79c01e29f19d70c1b",
	"draper": "4233a7a2a0d28b42da5acf98d007a9fcd5c3a9bbdda193075bb43388f4e2c359",
}
var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

## The painting shown under `node`, by its contents: "" if there is none (the lettered card).
func _face(node: Node) -> String:
	for t in node.find_children("*", "TextureRect", true, false):
		if t.texture != null and not t.is_queued_for_deletion():
			return FileAccess.get_sha256(t.texture.resource_path)
	return ""

func _live(c: Node, type: String) -> Array:
	return c.screen.find_children("*", type, true, false).filter(func(n): return not n.is_queued_for_deletion())

func _run() -> void:
	State.save_path = "user://fox_cast_tests.cfg"
	Campaign.autoplay = false
	var c := Campaign.new()
	root.add_child(c)
	for k in 4:
		await process_frame
	c.state = State.new(State.fresh("vig"))
	c.arena.hide_foxes()
	for id in SKINS:
		if c.arena.actors.has(id):
			c.arena.actors[id].root.free()
			c.arena.actors.erase(id)
		var a: Dictionary = c.arena.add_fox(id, Vector3.ZERO)
		var skins := []
		for m in a.root.find_children("*", "MeshInstance3D", true, false):
			if m.skin != null:
				skins.append(m.get_active_material(0).resource_name)
		check(not skins.is_empty() and skins.all(func(s): return s == SKINS[id]), "%s on the floor has his own body (%s)" % [NAMES[id], ", ".join(skins)])
		c._draw_say(id, "A line.", false)
		var said := _live(c, "Label").any(func(l): return l.text == NAMES[id])
		check(said and _face(c.screen) == FACES[id], "%s speaks with his own name and face" % NAMES[id])
		c.UI.clear(c.screen)
		await process_frame
	for screen in ["ROLES", "the list of who takes a role"]:
		if screen == "ROLES":
			c._draw_roles("")
		else:
			c._draw_pick("Who?", SKINS.keys(), false)
		var seen := []
		for b in _live(c, "Button"):
			for id in NAMES:
				if b.find_children("*", "Label", true, false).any(func(l): return NAMES[id] + " " in l.text and "Lv" in l.text):
					seen.append(id)
					check(_face(b) == FACES[id], "%s: %s's row has %s's face" % [screen, NAMES[id], NAMES[id]])
		seen.sort()
		check(seen == ["blitzo", "claude", "draper", "torque", "vig"], "%s has all five, once each" % screen)
		c.UI.clear(c.screen)
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(State.save_path))
	print("FOX CAST PASS" if failed == 0 else "FOX CAST FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
