extends SceneTree
## Plays the campaign on autoplay at a watchable speed and saves a screenshot every `every` seconds,
## for looking at the screens at phone size. Not a test: it prints where the pictures went.
##
##   xvfb-run -a godot --path project --rendering-driver opengl3 --resolution 390x844 \
##       --script res://tests/campaign_shots.gd -- <out dir> [seconds] [every] [speed]

const Campaign = preload("res://campaign/campaign.gd")
const State = preload("res://campaign/state.gd")

var out := "/tmp/shots"
var length := 120.0
var every := 1.5
var t := 0.0
var next := 0.5
var n := 0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	if a.size() > 1:
		length = float(a[1])
	if a.size() > 2:
		every = float(a[2])
	Campaign.autoplay = true
	Campaign.auto_speed = float(a[3]) if a.size() > 3 else 1.5
	Campaign.auto_lead = "claude"
	Campaign.demo_menus = true
	Campaign.linger = float(a[4]) if a.size() > 4 else 0.0
	Campaign.start_at = a[5] if a.size() > 5 else ""
	State.save_path = "user://campaign_shots.cfg"
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://campaign/campaign.tscn")

func _process(delta: float) -> bool:
	t += delta / maxf(0.01, Engine.time_scale)
	if t >= next:
		next += every
		var img := root.get_texture().get_image()
		if img != null:
			img.save_png("%s/shot_%03d.png" % [out, n])
			n += 1
	if t > length:
		print("SHOTS %d in %s" % [n, out])
		Engine.time_scale = 1.0
		quit(0)
	return false
