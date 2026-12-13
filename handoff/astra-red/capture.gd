extends SceneTree
const TOP := 0.80                       # desk top height
const STAMP_AT := Vector3(-0.24, TOP + 0.02, 0.47)   # stamp resting on the ink pad
const PAPER_AT := Vector3(-0.04, TOP + 0.002, 0.48)  # where the face lands on the paper
const GRIP_UP := 0.225                   # grip point on the handle above the stamp's base
const N := 176
var camera := Camera3D.new()
var actor: Node3D
var world := Node3D.new()
var out := ""
var mode := ""
func _initialize() -> void:
 var a := OS.get_cmdline_user_args()
 out = a[0]
 mode = a[1]
 DirAccess.make_dir_recursive_absolute(out)
 run.call_deferred()

func mat(c: String) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_color = Color(c)
 m.roughness = 0.8
 return m

func part(parent: Node3D, geo: Mesh, pos: Vector3, c: String, nm := "") -> MeshInstance3D:
 var o := MeshInstance3D.new()
 o.mesh = geo
 o.position = pos
 o.material_override = mat(c)
 if nm != "": o.name = nm
 parent.add_child(o)
 return o

func boxm(sz: Vector3) -> BoxMesh:
 var b := BoxMesh.new()
 b.size = sz
 return b

func disc(r: float, h: float, n: int) -> CylinderMesh:
 var g := CylinderMesh.new()
 g.top_radius = r
 g.bottom_radius = r
 g.height = h
 g.radial_segments = n
 g.rings = 1
 return g

func setup() -> void:
 root.mesh_lod_threshold = 0.0
 root.add_child(world)
 var env := Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("#17151d")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("#e7d8d2")
 env.ambient_light_energy = 0.9
 var we := WorldEnvironment.new()
 we.environment = env
 root.add_child(we)
 for p in [[Vector3(-42, -32, 0), "#ffe0b5", 1.55], [Vector3(-24, 150, 0), "#9fcfef", 1.1]]:
  var s := DirectionalLight3D.new()
  s.rotation_degrees = p[0]
  s.light_color = Color(p[1])
  s.light_energy = p[2]
  root.add_child(s)
 # Blitzo's QA desk dressing, sizes and colors from 7a6aa21 stage.gd 179-183, plus the paper.
 part(world, boxm(Vector3(1.3, 0.05, 0.62)), Vector3(-0.05, TOP - 0.025, 0.66), "#b68255")
 part(world, boxm(Vector3(0.24, 0.02, 0.17)), Vector3(STAMP_AT.x, TOP + 0.01, STAMP_AT.z), "#7a1f2b")
 var paper := part(world, boxm(Vector3(0.21, 0.003, 0.297)), PAPER_AT + Vector3(0.0, -0.0005, 0.02), "#f3ecdc")
 paper.rotation.y = 0.12
 root.add_child(camera)
 camera.current = true
func view(v: String) -> void:
 if v == "game":
  # The game's close_up(i) set-up around the fox's mark, with the portrait widening from stage.gd _aim().
  camera.projection = Camera3D.PROJECTION_PERSPECTIVE
  var fov := rad_to_deg(2.0 * atan(tan(deg_to_rad(33.0) / 2.0) * 1.7 / (720.0 / 1280.0)))
  camera.fov = fov
  camera.look_at_from_position(Vector3(-0.7, 1.25, 2.7), Vector3(0.1, 1.38, 0))
 elif v == "desk":
  # Framing reference: the close_up(i) lens direction, pulled in on the desk and paw (not a game camera change).
  camera.projection = Camera3D.PROJECTION_PERSPECTIVE
  camera.fov = 34.0
  var look := Vector3(-0.1, 1.25, 0.35)
  var dir := (Vector3(-0.7, 1.25, 2.7) - Vector3(0.1, 1.38, 0)).normalized()
  camera.look_at_from_position(look + dir * 2.3 + Vector3(0, 0.35, 0), look)
 elif v == "side":
  camera.projection = Camera3D.PROJECTION_ORTHOGONAL
  camera.size = 0.95
  camera.look_at_from_position(Vector3(-2.0, 1.08, 0.29), Vector3(-0.2, 1.08, 0.29))
  camera.size = 1.16
 elif v == "top":
  camera.projection = Camera3D.PROJECTION_ORTHOGONAL
  camera.size = 0.95
  camera.look_at_from_position(Vector3(-0.15, 3.0, 0.42), Vector3(-0.15, 0.9, 0.42), Vector3(0, 0, -1))
 camera.far = 20.0

func run():
 setup()
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var err=doc.append_from_file("res://Blitzo.glb",state)
 if err!=OK:quit(1)

 actor=doc.generate_scene(state)
 root.add_child(actor)
 var ap=actor.find_children("*","AnimationPlayer",true,false)[0]
 print(ap.get_animation_list())
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ap.play(ap.get_animation_list()[0])
 ap.advance(0)
 if mode=="check":ap.pause()
 var prop=actor.find_child("StampProp",true,false)
 for n in range(N):
  if mode=="check" and not n in [0,35,46,54,70,90,110,132,175]:continue
  if mode=="check":ap.seek(n/30.0,true)
  elif n>0:ap.advance(1.0/30.0)
  for v in (["desk","side","top"] if mode=="check" else [mode]):
   view(v)
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("%s/%s%03d.png"%[out,v,n])
  if n in [0,54,70,90,132,175]:print(n," ",prop.global_position," ",ap.current_animation_position)
 quit()
