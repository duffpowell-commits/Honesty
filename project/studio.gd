extends Control

const Voice = preload("res://voice.gd")
const CREAM := Color("#fff1d4")
const CASES := {
	"Review": [
		["Blitzo: “The printer ate the colour. Lovely. Which mark can I trace off the cooked one?”", ["One curved glint", "Three diagonal bars", "One straight stripe"], 1, "Blitzo: “Three bars. I could fax this burger.”", "Compare the marks inside each patty."],
		["Torque: “I can see both patties. Which crop lets me read both names?”", ["Upper crop", "Neither crop", "Lower crop"], 2, "Torque: “RAW. COOKED. Both in frame.” He initials the margin.", "PROOF OK is a status. Look for RAW and COOKED."]
	],
	"Build": [
		["Claude: “Both crates survived reload. Which receipt matches the opening build on my order?”", ["Receipt B", "Receipt A", "Both receipts"], 0, "Claude folds the receipt over the crate seam. “There. Tamper evidence for free.”", "Check the build ID as well as the reload result."],
		["Vig: “I’ve got room for one claim on the slip. What did we actually run?”", ["Physical phone play", "Scripted touch resume", "New save only"], 1, "Vig stamps the slip once. “Leave the rest blank.”", "Read the input method and the checkpoint after reload."]
	]
}
var desk
var office := VBoxContainer.new()
var content := VBoxContainer.new()
var stage := {"Review":0,"Build":0}
var note := ""
var station := ""
var reduced_motion := false
var hero := TextureRect.new()
var light_tween: Tween
var scroll := ScrollContainer.new()

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#191923")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var margin := MarginContainer.new()
	scroll.add_child(margin)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,16)
	margin.add_child(office)
	text_line(office,"THE SLOP WARS",44)
	text_line(office,"Studio floor   /   First shift",20)
	hero.texture = preload("res://oak-office.webp")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.custom_minimum_size.y = 275
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	office.add_child(hero)
	office.add_child(content)
	var motion := CheckButton.new()
	motion.text = "Reduce motion"
	motion.custom_minimum_size.y = 70
	var preferences := ConfigFile.new()
	preferences.load("user://office_preferences.cfg")
	reduced_motion = preferences.get_value("accessibility","reduce_motion",false)
	var local = storage()
	if local and local.getItem("slop-office.reduce-motion") is String:
		reduced_motion = local.getItem("slop-office.reduce-motion") == "true"
	elif OS.has_feature("web") and JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches"):
		reduced_motion = true
	motion.button_pressed = reduced_motion
	motion.toggled.connect(func(enabled: bool):
		reduced_motion = enabled
		desk.reduced_motion = enabled
		preferences.set_value("accessibility","reduce_motion",enabled)
		preferences.save("user://office_preferences.cfg")
		if local: local.setItem("slop-office.reduce-motion",str(enabled))
		play_light_cue()
	)
	office.add_child(motion)
	for pref in ["neutral","large"]:
		var toggle := CheckButton.new()
		toggle.text = "Neutral dialogue font" if pref == "neutral" else "Dialogue size 125%"
		toggle.custom_minimum_size.y = 70
		var enabled: bool = preferences.get_value("dialogue",pref,false)
		if local and local.getItem("slop-dialogue."+pref) is String:
			enabled = local.getItem("slop-dialogue."+pref) == "true"
		if pref == "neutral": Voice.neutral = enabled
		else: Voice.large = enabled
		toggle.button_pressed = enabled
		toggle.toggled.connect(func(on: bool):
			if pref == "neutral": Voice.neutral = on
			else: Voice.large = on
			preferences.set_value("dialogue",pref,on)
			preferences.save("user://office_preferences.cfg")
			if local: local.setItem("slop-dialogue."+pref,str(on))
			if hero.visible: show_office()
			else: show_case()
		)
		office.add_child(toggle)
	desk=preload("res://desk.tscn").instantiate()
	desk.reduced_motion = reduced_motion
	add_child(desk)
	desk.back_to_studio.connect(show_office)
	var cfg:=ConfigFile.new()
	var data=storage()
	if data and data.getItem("slop-office.tickets") is String:
		cfg.parse(data.getItem("slop-office.tickets"))
	else:
		cfg.load("user://office_tickets.cfg")
	for key in stage: stage[key]=clampi(cfg.get_value("tickets",key,0),0,2)
	show_office()

func play_light_cue() -> void:
	if light_tween: light_tween.kill()
	hero.modulate = Color.WHITE
	if reduced_motion: return
	hero.modulate = Color("#817694")
	light_tween = create_tween()
	light_tween.tween_property(hero,"modulate",Color.WHITE,0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func storage():
	return JavaScriptBridge.get_interface("localStorage") if OS.has_feature("web") else null

func save_tickets() -> void:
	var cfg:=ConfigFile.new()
	for key in stage: cfg.set_value("tickets",key,stage[key])
	cfg.save("user://office_tickets.cfg")
	var data=storage()
	if data: data.setItem("slop-office.tickets",cfg.encode_to_text())

func text_line(parent: Control, words: String, size_px: int) -> Label:
	var label:=Label.new()
	parent.add_child(label)
	label.text=words
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",size_px)
	label.add_theme_color_override("font_color",CREAM)
	return label

func action(words: String, fn: Callable, locked:=false) -> void:
	var b:=Button.new()
	content.add_child(b)
	b.text=words
	b.disabled=locked
	b.custom_minimum_size.y=70
	b.add_theme_font_size_override("font_size",22)
	b.add_theme_color_override("font_color",Color("#fff4df"))
	b.add_theme_color_override("font_disabled_color",Color("#c1c5ce"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#493342")
	style.border_color = Color("#d59657")
	style.border_width_left = 4
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	b.add_theme_stylebox_override("normal",style)
	var inactive := StyleBoxFlat.new()
	inactive.bg_color = Color("#292b34")
	b.add_theme_stylebox_override("disabled",inactive)
	b.pressed.connect(fn)

func clear_panel() -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()

func show_office() -> void:
	hero.show()
	scroll.set_deferred("scroll_vertical",0)
	play_light_cue()
	desk.hide()
	scroll.show()
	clear_panel()
	if desk.quality()!=2 and not desk.finale and (stage.Review>0 or stage.Build>0):
		stage={"Review":0,"Build":0}
		save_tickets()
	var proof: bool=desk.quality()==2 or desk.finale
	var cleared: bool=stage.Review==2 and stage.Build==2
	if not proof:
		speech("Vig: “One raw, one cooked. Can you tell them apart at phone size?”")
		action("Inspect the two patties" if desk.turns == 0 else "Resume patty inspection",open_desk)
		text_line(content,preload("res://game_credits.gd").TEXT,21)
		return
	text_line(content,"File the patty proof, clear both stations, then take the printer’s final ticket.",19)
	action("Brief desk   /   "+("Proof filed" if proof else "Gray patty incident"),open_desk,proof)
	for key in ["Review","Build"]:
		action(key+" station   /   "+("Filed" if stage[key]==2 else "%d of 2 checks" % stage[key]),open_case.bind(key),not proof or stage[key]==2)
	action("Scope Creep   /   "+("Open release desk" if cleared or desk.finale else "Needs both sign-offs"),open_finale,not cleared and not desk.finale)

func open_desk() -> void:
	desk.refresh()
	scroll.hide()
	desk.show()

func open_finale() -> void:
	if not desk.finale: desk.start_finale()
	open_desk()

func open_case(key: String) -> void:
	station=key
	note=""
	show_case()

func show_crop(tex: Texture2D) -> void:
	var image := TextureRect.new()
	image.texture = tex
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size.y = 104
	content.add_child(image)

func receipt(words: String) -> void:
	var panel := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#f4ead5")
	for edge in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: paper.set_content_margin(edge,9)
	panel.add_theme_stylebox_override("panel",paper)
	content.add_child(panel)
	var label := text_line(panel,words,23)
	label.add_theme_color_override("font_color",Color("#262832"))

func show_evidence() -> void:
	if station == "Review":
		if stage[station] == 0:
			show_crop(preload("res://crop_gray.png"))
		else:
			show_crop(preload("res://crop_trim.png"))
			show_crop(preload("res://crop_full.png"))
	elif stage[station] == 0:
		receipt("ORDER   Opening build 51520406")
		receipt("A   4f38815e   •   Audited build\nReload: Build check 1 of 2")
		receipt("B   51520406   •   Opening build\nReload: Build check 1 of 2")
	else:
		receipt("RUN   51520406   /   Chromium\n390 px   •   scripted touch\nBefore reload: 1 of 2 filed\nAfter reload: 1 of 2 filed")

func speech(words: String) -> void:
	var who := Voice.speaker(words)
	if who < 0:
		text_line(content,words,20)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	content.add_child(row)
	var portrait := preload("res://fox.gd").new()
	portrait.role = who
	portrait.custom_minimum_size = Vector2(65,65)
	row.add_child(portrait)
	text_line(row,Voice.identity(who),23).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Voice.style(text_line(content,"",28),who,words)

func show_case() -> void:
	clear_panel()
	hero.hide()
	text_line(content,station+" station",25)
	text_line(content,"%d of 2 filed   •   0 Focus   /   0 turns" % stage[station],21)
	if note!="": speech(note)
	if stage[station]<2:
		show_evidence()
		var card=CASES[station][stage[station]]
		speech(card[0])
		for i in card[1].size(): action(card[1][i],choose.bind(i))
	action("Studio map",show_office)
	scroll.set_deferred("scroll_vertical",0)

func choose(i: int) -> void:
	var card=CASES[station][stage[station]]
	if i==card[2]:
		note=card[3]
		stage[station]+=1
		save_tickets()
	else: note="Still open. "+card[4]
	show_case()
