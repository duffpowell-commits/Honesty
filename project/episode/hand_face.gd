extends RefCounted
## One per visible hand rig. VigMover alone owns third_blink.
const KEYS := ["jaw_open","bare","smile","frown","snarl","brow_up","brow_down","brow_sad","blink"]
const MOODS := {
	"happy": {"smile":0.80,"brow_up":0.60},
	"angry": {"bare":0.35,"snarl":0.45,"brow_down":0.95},
	"worried": {"frown":0.65,"brow_sad":1.0,"brow_up":0.25},
	"smug": {"smile":0.60,"brow_down":0.25,"blink":0.0},
}
var mesh: MeshInstance3D
var slots := {}
var target := {}
var span := 0.0
var elapsed := 0.0
var phrase := ""
var offset := 0.0

func _init(fox: Node3D, who: int) -> void:
	offset = who * 0.81
	for part: MeshInstance3D in fox.find_children("*","MeshInstance3D",true,false):
		if part.find_blend_shape_by_name("jaw_open") < 0:
			continue
		for key in KEYS:
			var index := part.find_blend_shape_by_name(key)
			if index < 0:
				slots.clear()
				return
			slots[key] = index
		mesh = part
		return

func mood(label: String) -> void:
	target = MOODS.get(label, {})

func speak(seconds: float, words := "") -> void:
	span = seconds if is_finite(seconds) and seconds > 0.0 else 0.0
	elapsed = 0.0
	phrase = words.strip_edges().to_lower()
	if is_instance_valid(mesh):
		mesh.set_blend_shape_value(slots.jaw_open, 0.0)

func reset() -> void:
	target = {}
	span = 0.0
	elapsed = 0.0
	phrase = ""
	if is_instance_valid(mesh):
		for index in slots.values():
			mesh.set_blend_shape_value(index, 0.0)

func _jaw() -> float:
	if elapsed >= span:
		return 0.0
	var p := elapsed / span
	var syllables := maxf(1.0, roundf(span * 4.3))
	# Unequal attack and release on shared bilateral keys.
	var beat := fposmod(p * syllables, 1.0)
	var pulse := smoothstep(0.0, 0.32, beat) * (1.0 - smoothstep(0.32, 1.0, beat))
	var gain := 0.8 + 0.15 * sin(elapsed * 11.0 + offset)
	if not phrase.is_empty():
		var c := phrase[mini(int(p * phrase.length()), phrase.length()-1)]
		if c in "bmp .,?!;:":
			gain *= 0.15
		elif c in "aeiou":
			gain += 0.1
	return (0.08 + 0.50 * pulse) * gain * smoothstep(0.0,0.06,elapsed) * smoothstep(0.0,0.09,span-elapsed)

func sample(delta: float, clock: float, still: bool) -> void:
	if not is_instance_valid(mesh):
		return
	if still or not is_finite(delta) or not is_finite(clock) or delta < 0.0:
		reset()
		return
	elapsed = minf(span, elapsed + delta)
	var lid := fposmod(clock + offset, 5.7)
	for key in KEYS:
		var slot: int = slots[key]
		var value: float = target.get(key, 0.0)
		var rate := 10.0
		if key == "jaw_open":
			value = _jaw()
			rate = 36.0
		if key == "blink":
			value = smoothstep(4.3,4.38,lid) * (1.0 - smoothstep(4.38,4.51,lid))
		elif key != "jaw_open" or elapsed < span:
			value = lerpf(mesh.get_blend_shape_value(slot),value,1.0-exp(-rate*delta))
		mesh.set_blend_shape_value(slot, 0.0 if value < 0.0001 else minf(value,1.0))
