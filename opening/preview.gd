extends Control
## Standalone host. Never mount these preview buttons over the episode HUD.
@onready var beat = $Stage/View/QuietMorning
@onready var stage = $Stage
const CREAM = Color("fff2d7")
const GOLD = Color("ffc16b")
const MINT = Color("8be1ce")
const MUTED = Color("b9c8d4")
var tap := Button.new()
var skip := Button.new()
var replay := Button.new()
var heading := Label.new()
var who := Label.new()
var caption := Label.new()
var prompt := Label.new()
var rule := ColorRect.new()
var exits := 0

func label(node: Label, color: Color):
	node.add_theme_color_override("font_color",color)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	add_child(node)

func action(node: Button, text: String):
	node.text=text
	node.focus_mode=Control.FOCUS_NONE
	node.add_theme_font_size_override("font_size",17)
	for state in ["normal","hover","pressed"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("284255") if state!="pressed" else Color("326764")
		style.set_corner_radius_all(10)
		node.add_theme_stylebox_override(state,style)
	add_child(node)

func _ready():
	label(heading,GOLD)
	heading.text="SLOP WARS   /   OPENING"
	label(who,MINT)
	label(caption,CREAM)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label(prompt,MUTED)
	rule.color=Color("34495a")
	add_child(rule)
	tap.flat=true
	tap.focus_mode=Control.FOCUS_NONE
	tap.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	add_child(tap)
	action(skip,"Skip »")
	action(replay,"Replay")
	tap.pressed.connect(beat.advance)
	skip.pressed.connect(beat.skip)
	replay.pressed.connect(func():
		replay.disabled=true
		get_tree().reload_current_scene.call_deferred())
	beat.changed.connect(refresh)
	beat.finished.connect(handoff)
	resized.connect(layout)
	layout()
	layout.call_deferred()
	refresh()

func refresh():
	tap.visible=beat.words()!=""
	rule.visible=tap.visible
	caption.text=beat.words()
	who.text="VIG" if tap.visible else ""
	prompt.text="Tap to continue   ›" if tap.visible else ""
	skip.visible=beat.phase!=beat.Phase.DONE
	replay.visible=!skip.visible
	layout()
	print("OPENING phase=",beat.phase," sample=",beat.last_sample," words=",beat.words())

func handoff(skipped: bool):
	exits+=1
	assert(exits==1)
	who.text="END OF PREVIEW"
	caption.text=""
	prompt.text=""
	print("HANDOFF skipped=",skipped," planted=",beat.cup.transform.origin.is_equal_approx(Vector3(.104,.116,.465))," closed=",beat.s.get_bone_pose_rotation(beat.jaw).is_equal_approx(beat.jaw_rest)," exits=",exits)

func place(node: Control, x: float,y: float,w: float,h: float):
	node.position=Vector2(roundf(x),roundf(y))
	node.size=Vector2(roundf(w),roundf(h))

func layout():
	var tall:=size.y>=size.x
	var w:=size.x
	var h:=size.y
	var sw:=minf(w,(h-214.)*8./9.) if tall else minf(w*.54,h*8./9.)
	sw=maxf(96.,sw)
	var sh:=sw*9./8.
	var sy:=maxf(66.,(h-sh-130.)*.5) if tall else (h-sh)/2.
	var sx:=(w-sw)/2. if tall else 0.
	var left:=20. if tall else sw+20.
	var span:=w-left-20.
	var y:=sy+sh+15. if tall else maxf(78.,(h-120.)/2.)
	var compact:=span<315.
	heading.add_theme_font_size_override("font_size",12 if compact else 14)
	who.add_theme_font_size_override("font_size",15)
	caption.add_theme_font_size_override("font_size",22 if compact else 25)
	prompt.add_theme_font_size_override("font_size",16)
	place(stage,sx,sy,sw,sh)
	place(heading,left,10,span-95.,46)
	place(skip,w-108.,9,92,48)
	place(who,left,y,span,23)
	place(caption,left,y+24.,span,65.)
	place(rule,left,y+93.,span,1)
	place(prompt,left,y+99.,span,32.)
	place(replay,left,y+34.,128.,48.)
	place(tap,0.,60.,w,h-60.)
