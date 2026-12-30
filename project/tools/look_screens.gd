extends SceneTree
## One picture of every kind of screen the campaign has, as autoplay reaches it: for looking at them side by side.
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 1266x585 \
##       --script res://tools/look_screens.gd -- <folder> <seconds> [title|field|days]
const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")
var folder := ""
var length := 240.0
var seen := {}
var started := 0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	folder = a[0]
	length = float(a[1])
	var start: String = a[2] if a.size() > 2 else "title"
	DirAccess.make_dir_recursive_absolute(folder)
	Campaign.autoplay = true
	Campaign.auto_lead = "vig"
	Campaign.auto_speed = 3.0
	Campaign.demo_menus = true
	Campaign.linger = 0.6
	Campaign.title_first = start == "title"
	Campaign.start_at = start if start in ["field", "days"] else ""
	Campaign.check_screen = _snap
	State.save_path = "user://look_screens_%s.cfg" % start
	started = Time.get_ticks_msec()
	change_scene_to_file("res://campaign/campaign.tscn")

func _process(_delta: float) -> bool:
	if (Time.get_ticks_msec() - started) / 1000.0 > length:
		print("SCREENS ", seen.keys())
		quit()
	return false

func _snap(_game: Node, what: String) -> void:
	var kind := what.get_slice(",", 0).validate_filename().replace(" ", "_").left(48)
	if kind.begins_with("say"):
		kind = kind.get_slice("_", 0) + "_" + kind.get_slice("_", 1)
	if seen.has(kind):
		return
	seen[kind] = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [folder, seen.size(), kind])
