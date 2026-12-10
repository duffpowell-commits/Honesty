extends SceneTree
## Bakes the cast foxes' walk / run / turn clips into res://cast/gait/<fox>.res, one library per
## fox (track paths start at each GLB's own node name). Run headless from project/:
##   godot --headless --path . --script res://tools/bake_fox_gait.gd
const FoxGait = preload("res://fox_walk/fox_gait.gd")
const NAMES := ["vig", "blitzo", "torque", "claude"]

static func library_for(fox: Node3D) -> AnimationLibrary:
	var sk: Skeleton3D = fox.find_children("*", "Skeleton3D", true, false)[0]
	var gait := FoxGait.new(sk)
	var lib := AnimationLibrary.new()
	for name in FoxGait.GAITS:
		lib.add_animation(name, gait.build(name, String(fox.get_path_to(sk))))
	return lib

func _initialize() -> void:
	for n in NAMES:
		var fox: Node3D = load("res://cast/%s.glb" % n).instantiate()
		var lib := library_for(fox)
		var path := "res://cast/gait/%s.res" % n
		var err := ResourceSaver.save(lib, path, ResourceSaver.FLAG_COMPRESS)
		print("baked ", path, " ", error_string(err))
		fox.free()
	quit()
