extends SceneTree
## Films one fox's moves from the side, on their own, to check the poses: no HUD and no battle camera.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 480x400 --fixed-fps 30 \
##     --script res://tools/look_moves.gd -- <folder> <fox> [move,move or all] [side|front|three]
const Arena = preload("res://campaign/arena.gd")
const Book = preload("res://campaign/fight_book.gd")
const ORDER := ["stance", "attack", "skill", "smash", "all", "help", "guard", "block", "hit", "stagger", "down", "rise", "ko", "revive", "win"]
var arena: Node3D
var folder := ""
var n := 0
var going := false
var done := false

func _initialize() -> void:
	arena = Arena.new()
	root.add_child(arena)
	_run.call_deferred()

func _process(_delta: float) -> bool:
	if going:
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [folder, n], 0.92)
		n += 1
	return done

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	folder = a[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_size = root.size
	await process_frame
	var id: String = a[1]
	var moves: Array = ORDER if a.size() < 3 or a[2] == "all" else Array(a[2].split(","))
	var from: Vector3 = {"side": Vector3(0.7, 0.55, 4.6), "front": Vector3(-4.2, 0.6, 1.6), "three": Vector3(-2.4, 0.9, 3.8)}[a[3] if a.size() > 3 else "side"]
	arena.add_enemy("e", "tick", Vector3(-1.1, 0, 0.6), PI * 0.5, Vector2(0.92, 3.0))
	arena.add_fox(id, Vector3(1.0, 0, 0.6), -PI * 0.5)
	arena.stand_ready(id)
	arena.frame(Vector3(0.1, 0.95, 0.6) + from, Vector3(0.1, 0.95, 0.6), 0.0, 52)
	var f: Dictionary = arena.actors[id]
	for k in 40: await process_frame
	going = true
	var marks := FileAccess.open(folder + "/marks.txt", FileAccess.WRITE)
	for m in moves:
		marks.store_line("%d %s" % [n, m])
		var wait: float = 1.6 if m == "stance" else Book.MOVES[id][m].len + 0.3
		match m:
			"stance": pass
			"attack", "skill", "smash", "all":
				var hit: float = arena.lunge(id, "e", "melee", m)
				await create_timer(hit).timeout
				wait -= hit
				arena.flinch("e", Color("#ffc542"), m == "smash", id)
				arena.hit_stop(0.05)
			"help": arena.cast(id, Color("#4fd18a"))
			"guard": arena.guard(id)
			"block", "hit", "stagger": arena.flinch(id, Color("#ff5a4a"), m == "stagger", "e")
			"down": arena.knock_down(id)
			"rise": arena.stand_up(id)
			"ko": arena.knock_out(id)
			"revive": arena.revive(id)
			"win": arena._beat(id, "win", "happy")
		await create_timer(wait).timeout
		if m == "block": arena.open_up(id)
	marks.store_line("%d end" % n)
	marks.close()
	done = true
