extends RefCounted
const NAMES := ["Vig","Blitzo","Torque","Claude","Draper"]
const ROLES := ["Planning","Bug review","Inspection","Engineering","Editorial"]
const FACES := [preload("res://fonts/DejaVuSerif-Bold.ttf"),preload("res://fonts/FreeSansBoldOblique.ttf"),preload("res://fonts/DejaVuSansMono-Bold.ttf"),preload("res://fonts/Lato-Bold.ttf"),preload("res://fonts/FreeSerifBold.ttf")]
static var neutral := false
static var large := false

static func speaker(words: String) -> int:
	for i in NAMES.size():
		if words.begins_with(NAMES[i]+":") or words.begins_with(NAMES[i]+" "): return i
	return -1

static func style(body: Label, who: int, words: String) -> void:
	var size_px := 35 if large else 28
	var face := FontVariation.new()
	face.base_font = ThemeDB.fallback_font if neutral else FACES[who]
	face.spacing_glyph = 1
	body.add_theme_font_override("font",face)
	body.add_theme_font_size_override("font_size",size_px)
	body.add_theme_constant_override("line_spacing",maxi(0,ceili(1.45*size_px-face.get_height(size_px))))
	body.text = words.trim_prefix(NAMES[who]+": ")

static func identity(who: int) -> String:
	return NAMES[who]+"  /  "+ROLES[who]
