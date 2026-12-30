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
## SHA-256 of each resting picture. Took one again (tools/fox_portraits.gd)? Look at it in the game, then put its new number here (`sha256sum portraits/*.png`).
const FACES := {
	"vig": "a4b69d10f3302a8e9647712bcefe0c1df7766e78084fcb34cd0c564c52f2b3c5",
	"blitzo": "d6e86a282a5d7072bac79f76d57b12e3673966556cf9a8f8f173b92d1c01af0d",
	"torque": "3cb3c948f6ed0557d6a386466a96700383c23adab36a7e9a3a575376970fc15f",
	"claude": "6e7e6298b8b6f44cf85c74de29c6a4b70d1b272d46973ed7f00d23081225bc1d",
	"draper": "0925270e797d82f9a4780f58d293edbc6364aac5da4e9183d18e4f070e93fc8e",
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
