extends RefCounted
## Each fox's own way of doing six things in a fight: attack, cast, take a hit, go down, go out and come back.
## One instance per battle fox (GPT's Fox Beats packet, Dec 25). It only stages upper-body inputs for
## Acting.apply, on the arena's own timing: an attack lands at 0.34 s and a cast at 0.38 s.
##   start(act, id, event, reduced) -> false means "use the plain pose"; step() runs before Acting.apply.
const Acting = preload("res://episode/acting.gd")
const IDS := ["vig","blitzo","torque","claude","draper"]
const TIMES := {
	"attack":[0.12,0.34,0.42,0.56,0.88],
	"cast":[0.18,0.38,0.46,0.63],
	"hit":[0.08,0.17,0.43],
	"down":[0.08,0.25], "ko":[0.08,0.4], "revive":[0.13,0.29,0.4]
}
## R and L solved pose donors, chest pitch/yaw/roll and head pitch/roll (degrees).
## A dot selects STAND, retaining Draper's scarf paw and Blitzo's hip.
## attack = draw, strike, follow. cast = gather, release. Others = accent, settle.
const TRACKS := {
"vig":{ # measured seal and open-handed verdict
	"attack":[["stamp_up",".",-5,9,0,-5,0],["reach","hold_out",12,-14,0,4,0],["stamp_down",".",10,-6,0,9,0]],
	"cast":[["steeple","steeple",3,0,0,6,0],["point_up",".",-5,-6,0,-9,0]],
	"hit":[["stop",".",-11,5,0,-6,0],["hold_out",".",-4,2,0,3,0]],
	"down":[["stop",".",-8,4,0,-4,0],["steeple","steeple",10,0,0,15,0]],
	"ko":[["hold_out","hold_out",-9,0,0,-7,0],["slump","slump",18,0,0,22,2]],
	"revive":[["steeple","steeple",7,0,0,5,0],["present",".",-6,0,0,-6,0]]
},
"blitzo":{ # off-beat backswing, high split finish
	"attack":[["hero","stumble",-3,14,-7,0,6],["reach","hero",13,-16,5,1,-6],["present","stumble",6,-12,7,-3,-8]],
	"cast":[["hero","hero",8,8,-6,5,6],["arms_up","stumble",-7,-10,7,-11,-7]],
	"hit":[["stumble","recoil",-14,9,7,-8,-9],["shrug","stumble",4,-6,-4,3,6]],
	"down":[["stumble","stumble",-10,8,8,-9,5],[".","slump",14,-6,7,15,-10]],
	"ko":[["recoil","stumble",-12,5,-7,-6,9],["slump","slump",17,6,-7,21,12]],
	"revive":[["shrug","shrug",5,7,-6,6,8],["hero","arms_up",-7,-7,6,-8,-6]]
},
"torque":{ # square two-paw drive and compact brace
	"attack":[["steeple","steeple",4,0,0,6,0],["press","press",21,-7,0,1,0],["hold_out","hold_out",9,0,0,4,0]],
	"cast":[["check_hands","check_hands",5,0,0,12,0],["stop","stop",-3,0,0,-4,0]],
	"hit":[["recoil","recoil",-9,0,0,-4,0],["hero","hero",3,0,0,4,0]],
	"down":[["hero","hero",-6,0,0,-3,0],["hold_out","hold_out",12,0,0,12,0]],
	"ko":[["stop","stop",-8,0,0,-4,0],["slump","slump",20,0,0,15,0]],
	"revive":[["hold_out","hold_out",7,0,0,6,0],["hero","hero",-8,0,0,-5,0]]
},
"claude":{ # check the page, left strike, catch the wrist
	"attack":[["sign","sign",4,-7,0,10,-4],["write","jab",14,14,-3,4,4],["check_hands","stamp_down",8,5,0,8,3]],
	"cast":[["write","write",6,0,0,12,3],["scan","write",2,-8,0,-3,-7]],
	"hit":[["recoil","write",-10,-8,-4,-5,5],["check_hands","write",5,0,0,10,-5]],
	"down":[["recoil","write",-7,-7,-3,-3,6],["check_hands","slump",13,-4,-3,16,7]],
	"ko":[["shrug","write",-9,-6,-3,-6,4],["slump","slump",16,-7,5,23,-8]],
	"revive":[["check_hands","check_hands",6,0,0,11,2],["point","write",-3,-7,0,-4,-5]]
},
"draper":{ # one-handed flourish, other paw stays at scarf
	"attack":[["present",".",-4,12,3,-2,-5],["reach",".",12,-14,-2,2,6],["stop",".",1,-10,0,-4,5]],
	"cast":[["hold_out",".",1,8,0,6,-4],["present",".",-6,-11,0,-5,7]],
	"hit":[["shrug",".",-9,-10,3,-4,7],["present",".",-3,-5,0,2,4]],
	"down":[["present",".",-7,-8,2,-3,6],["slump",".",11,7,3,14,-6]],
	"ko":[["shrug",".",-7,-8,0,-6,4],["slump",".",18,8,3,19,-11]],
	"revive":[["hold_out",".",4,5,0,4,-4],["salute",".",-5,-5,0,-3,5]]
}}
const HELD := ["down","ko"]
var clip := ""
var elapsed := 0.0
var keys := []
var actor

# At full extension the stock reach falls short of arena's 0.60 m gap.
const EXTEND := {"press":[80,-4,20,19,-10,56,10,0,0],"jab":[69,8,35,27,-14,56,16,0,0]}

func _key(row: Array) -> Dictionary:
	var d := {"body":{"chest":Vector3(row[2],row[3],row[4]), "head":Vector3(row[5],0,row[6])}}
	for i in 2:
		var side: String = ["R","L"][i]
		var donor: String = row[i]
		var v: Array = Acting.STAND[actor.who][side]
		if EXTEND.has(donor):
			v = EXTEND[donor]
		elif donor != ".":
			var pair: Dictionary = Acting.ARMS[actor.who][donor]
			v = pair.get(side,pair.values()[0])
		d[side] = Acting._arm(v)
	return d

func start(a, id: String, event: String, reduced: bool) -> bool:
	if not TRACKS.has(id) or not TRACKS[id].has(event) or a == null or a.who != IDS.find(id) or a.arms.size() != 2 or a.mirror:
		return false
	if reduced:
		reset()
		return false
	actor = a
	clip = event
	elapsed = 0.0
	keys = [{"body":a.now.duplicate(),"R":a.arm_is.R.duplicate(),"L":a.arm_is.L.duplicate()}]
	for row in TRACKS[id][event]:
		keys.append(_key(row))
	if event in ["attack","cast"]:
		keys.insert(3,keys[2])
	if event not in HELD:
		keys.append(_key([".",".",0,0,0,0,0]))
	a.gesture("")
	a.hold = 0.0
	return true

## Something else is asked of him: let go where he is, and the next pose blends from there.
func release() -> void:
	actor = null
	clip = ""
	keys.clear()
	elapsed = 0.0

## Over, or called off: he is standing.
func reset() -> void:
	if actor != null:
		actor.gesture("")
		actor.hold = 0.0
		actor.from = {}
		actor.now = {}
		actor.t = 1.0
		for s in ["R","L"]:
			actor.arm_is[s] = actor.arm_goal[s].duplicate()
			actor.arm_rate[s].fill(0.0)
	release()

func step(delta: float, reduced: bool) -> void:
	if actor == null:
		return
	if reduced or not is_finite(delta) or delta < 0.0:
		reset()
		return
	var marks: Array = TIMES[clip]
	elapsed = minf(elapsed + delta, marks.back())
	if elapsed >= marks.back() and clip not in HELD:
		reset()
		return
	var i := 0
	while elapsed > marks[i]:
		i += 1
	var w := smoothstep(0.0 if i == 0 else marks[i-1], marks[i], elapsed)
	var x: Dictionary = keys[i]
	var y: Dictionary = keys[i+1]
	actor.from = {}
	actor.to = actor._mix(x.body,y.body,w)
	actor.t = 1.0
	for s in ["R","L"]:
		var v: PackedFloat32Array = x[s].duplicate()
		for j in v.size():
			v[j] = lerpf(v[j],y[s][j],w)
		actor.arm_is[s] = v
		actor.arm_goal[s] = v.duplicate()
		actor.arm_rate[s].fill(0.0)
