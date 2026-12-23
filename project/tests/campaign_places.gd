extends SceneTree
## Where things happen (Duff, Dec 21: "In battle I want the view of the office to be seen, not the visual
## backgrounds"): every fight is in the studio, story scenes and the field map are in the arc's own place,
## and the studio's props leave the fight room to move and be seen.
##   godot --headless --path project --script res://tests/campaign_places.gd
## Last line: CAMPAIGN PLACES PASS (<n> checks) or CAMPAIGN PLACES FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Arena = preload("res://campaign/arena.gd")
const Campaign = preload("res://campaign/campaign.gd")
const Place = preload("res://sets/place.gd")
## The floor the fight uses: the ring, room to close in on it from outside, the bench, and head room.
const CLEAR := AABB(Vector3(-4.6, 0.12, -3.7), Vector3(9.2, 3.1, 9.3))
const MAX_TRIS := {"office": 60000, "prologue": 30000}
const MAX_TRIS_ARC := 40000
var checks := 0
var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		fails += 1
		print("FAIL  ", what)

func _run() -> void:
	var sets := ["office", "prologue"]
	for a in D.ARCS:
		sets.append(a.set)
	for id in sets:
		var p := Place.new()
		root.add_child(p)
		p.build(id)
		var tris := 0
		for n in p.parts:
			var m: MeshInstance3D = p.parts[n]
			for s in m.mesh.get_surface_count():
				tris += m.mesh.surface_get_array_index_len(s) / 3
			ok(m.material_override.albedo_texture != null, "%s/%s has its picture" % [id, n])
		var most: int = MAX_TRIS.get(id, MAX_TRIS_ARC)
		ok(tris > 1000 and tris <= most, "%s is %d triangles, budget %d" % [id, tris, most])
		ok(p.parts.size() <= 10, "%s is %d meshes, 10 at most" % [id, p.parts.size()])
		if id == "office":
			_fight_room(p)
		p.queue_free()
	await _studio()
	await _campaign()
	print("CAMPAIGN PLACES PASS (%d checks)" % checks if fails == 0 else "CAMPAIGN PLACES FAIL (%d of %d)" % [fails, checks])
	quit(0 if fails == 0 else 1)

## No prop stands where the crew and the enemies stand, run or fall.
func _fight_room(p: Node3D) -> void:
	for n in p.parts:
		var m: MeshInstance3D = p.parts[n]
		var inside := 0
		var at := Vector3.ZERO
		for v in m.mesh.get_faces():
			if CLEAR.has_point(m.transform * v):
				inside += 1
				at = m.transform * v
		ok(inside == 0, "office/%s has %d corners in the fight, one at %s" % [n, inside, at])

func _studio() -> void:
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	arena.go_studio(2, D.ARCS[1].accent)
	var parts: Dictionary = arena.places.office.parts
	arena.shot_party(0.0)
	await process_frame
	await process_frame
	ok(parts.s.visible, "the south wall shows behind the crew's victory shot")
	ok(parts.trophy1.visible and parts.trophy2.visible and not parts.trophy3.visible, "two arcs won, two trophies on the shelf")
	ok(arena.glow.visible, "an arc's fight has that arc's colour in the window")
	for sh in ["shot_settle", "shot_wide"]:
		arena.call(sh, 0.0)
		await process_frame
		await process_frame
		ok(not parts.s.visible, "the south wall is out of the way of " + sh)
	arena.go_studio(2)
	ok(not arena.glow.visible, "no arc colour when the crew is just at the studio")
	arena.queue_free()
	await process_frame

## Plays the first field on the real screens and watches where each fight happens.
func _campaign() -> void:
	State.save_path = "user://campaign_places.cfg"
	Campaign.autoplay = true
	Campaign.auto_speed = 10.0
	Campaign.auto_lead = "vig"
	Campaign.start_at = "field"
	change_scene_to_file("res://campaign/campaign.tscn")
	var game: Node = null
	var fights := 0
	var in_fight := false
	var away := 0
	var back := false
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 45000 and fights < 5:
		await process_frame
		game = current_scene
		if game == null or game.arena == null or game.state == null:
			continue
		var view: Node = null
		for c in game.screen.get_children():
			if c.has_method("run") and "core" in c:
				view = c
		if view != null and not view.is_queued_for_deletion():
			if not in_fight:
				fights += 1
			in_fight = true
			if game.arena.place_now != "studio" or not game.arena.places.office.visible:
				away += 1
		else:
			in_fight = false
			if fights > 0 and game.arena.place_now == D.ARCS[0].id and game.arena.places[D.ARCS[0].set].visible:
				back = true
	ok(fights >= 3, "saw %d fights in the field" % fights)
	ok(away == 0, "%d frames of a fight were not in the studio" % away)
	ok(back, "after a fight the crew is back in the arc's own place")
	Engine.time_scale = 1.0
