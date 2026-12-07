extends Control
const Voice = preload("res://voice.gd")
var byline: Label
signal back_to_studio

const SAVE := "user://office_shift_v3.cfg"
const PREVIOUS_SAVE := "user://release_desk_v2.cfg"
const NAMES := ["Vig", "Blitzo", "Torque", "Claude"]
const JOBS := ["Write the brief", "Paint raw sheen", "Verify both proofs", "Add sear marks"]
const FURS := ["#f29c58","#ba8eac","#8bb7c9","#d2a97c"]
const INK := Color("#faf0dc")
const MINT := Color("#abe5cf")
var turns := 0
var focus := 4
var brief := false
var made := [false,false]
var verified := [false,false]
var message := "Printer: “We come in peace. Probably.” Its proof sheet calls both gray patties Tuesday."
var column: VBoxContainer
var report: Label
var meter: Label
var pad: Control
var buttons: Array[Button] = []
var rest: Button
var finale := false
var requests := 2
var restored := false
var delivered := false
var phase_label: Label
var reduced_motion := false
var win_stage: TextureRect
var pass_beat := false
var entrance := preload("res://entrance.gd").new()
var speaker_face := preload("res://speaking.gd").new()
var title_label: Label
var objective: Label
var docket: Label

func _ready() -> void:
	load_shift()
	var bg := ColorRect.new()
	bg.color = Color("#201e29")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	scroll.add_child(center)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	center.add_child(margin)
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,16)
	column = VBoxContainer.new()
	margin.add_child(column)
	column.custom_minimum_size.x = 485
	column.add_theme_constant_override("separation",8)
	label("THE SLOP WARS",27,INK)
	phase_label = label("PROOF KITCHEN   /   SHIFT 01",18,MINT)
	title_label = label("The gray patty incident",34,INK)
	objective = label("Give raw and cooked distinct cues. Torque must verify both before the seven-turn deadline.",20,INK)
	meter = label("",23,MINT)
	pad = preload("res://proof.gd").new()
	column.add_child(pad)
	pad.custom_minimum_size.y = 120
	column.add_child(entrance)
	entrance.custom_minimum_size.y = 145
	entrance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entrance.hide()
	docket = label("",23,Color("#ffe2a3"))
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#393044")
	paper.border_width_left = 6
	paper.border_color = Color("#f7ba67")
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		paper.set_content_margin(side, 12)
	docket.add_theme_stylebox_override("normal", paper)
	var identity := HBoxContainer.new()
	column.add_child(identity)
	identity.add_theme_constant_override("separation",12)
	identity.add_child(speaker_face)
	speaker_face.custom_minimum_size = Vector2(65,65)
	byline = label("",23,INK)
	byline.reparent(identity)
	byline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	report = label("",20,INK)
	for i in 4:
		var b := button(NAMES[i]+"   /   "+JOBS[i],Color("#393547"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation",10)
		var face := preload("res://fox.gd").new()
		face.role=i
		face.size=Vector2(48,48)
		face.position=Vector2(11,7)
		face.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(face)
		for style in ["normal","hover","pressed","disabled"]:
			b.get_theme_stylebox(style).content_margin_left = 62
		b.pressed.connect(act.bind(i))
		buttons.append(b)
	rest = button("Coffee break   /   +2 Focus",Color("#37544e"))
	rest.pressed.connect(act.bind(4))
	button("Studio map",Color("#343642")).pressed.connect(func(): back_to_studio.emit())
	refresh()

func label(t: String, px: int, color: Color) -> Label:
	var l := Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	column.add_child(l)
	return l

func button(t: String, color: Color) -> Button:
	var b := Button.new()
	b.text=t
	b.custom_minimum_size.y=70
	b.add_theme_font_size_override("font_size",22)
	b.add_theme_color_override("font_color",Color("#fff4df"))
	b.add_theme_color_override("font_disabled_color",Color("#c1c5ce"))
	for st in ["normal","hover","pressed","disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color=color.lightened(.12) if st in ["hover","pressed"] else color
		if st == "disabled":
			box.bg_color = Color("#292b34")
		else:
			box.border_width_left = 4
			box.border_color = Color("#f2bf73")
		box.set_corner_radius_all(7)
		b.add_theme_stylebox_override(st,box)
	column.add_child(b)
	return b

func quality() -> int:
	return int(verified[0])+int(verified[1])

func finished() -> bool:
	return quality()==2 or turns>=7

func act(i: int) -> void:
	if finale:
		act_finale(i)
		return
	if quality()==2 and i==4:
		back_to_studio.emit()
		return
	if finished():
		if i==4:
			turns=0; focus=4; brief=false; made=[false,false]; verified=[false,false]
			message="Fresh ticket. Same two deeply suspicious patties."
		else: return
	elif i==4:
		focus=mini(4,focus+2); turns+=1
		message="Coffee acquired. It tastes like a meeting that ended early."
	else:
		if focus<1: return
		if (i==0 and brief) or (i==1 and made[0]) or (i==3 and made[1]): return
		focus-=1; turns+=1
		match i:
			0:
				brief=true
				message="Vig: “One glint for raw. Three bars for cooked. That’s the whole menu.”"
			1:
				made[0]=true
				message="Blitzo: “Found the bug! Lunch and food poisoning had the same thumbnail.” He adds a glint."
			3:
				made[1]=true
				message="Claude: “I drew up a rotating grill.” He inks three bars. “This fits on the patty.”"
			2:
				if brief:
					var previous_quality := quality()
					verified=made.duplicate()
					pass_beat = previous_quality < 2 and quality() == 2
					message="Torque: “Same two samples. Same brief. I can sign for %d of 2 cues.”" % quality()
				else:
					message="Torque: “Verified against what?” Write the brief before the next proof."
	if turns==2:
		focus=maxi(0,focus-1)
		message+="  •  Surprise sync about fewer syncs: −1 Focus."
	save_shift()
	refresh()

func refresh() -> void:
	var celebrating := finale and delivered
	for node in [phase_label,title_label,objective,meter]:
		node.visible = not celebrating
	for b in buttons: b.visible = not celebrating
	if is_instance_valid(win_stage): win_stage.visible = celebrating
	entrance.visible = finale and turns == 0
	pad.visible = not finale
	docket.visible = finale and not celebrating
	if finale:
		refresh_finale()
		return
	phase_label.text = "PROOF KITCHEN   /   SHIFT 01"
	title_label.text = "The gray patty incident"
	objective.text = "Give raw a glint and cooked sear marks. Torque needs Vig’s brief to verify either cue. Work or coffee costs one turn."
	for i in 4:
		buttons[i].text = NAMES[i] + "   /   " + JOBS[i]
	meter.text="Quality %d/2     Focus %d/4     Turns left %d" % [quality(),focus,7-turns]
	pad.sheen=made[0]; pad.bars=made[1]; pad.approved=verified; pad.queue_redraw()
	show_dialogue()
	if finished():
		reset_speaker()
		report.text="PROOF ACCEPTED   /   Both cues read. The printer files a formal apology." if quality()==2 else "DEADLINE   /   The proof sheet went out with %d of 2 cues verified." % quality()
	for i in 4:
		buttons[i].disabled=finished() or focus==0 or (i==0 and brief) or (i==1 and made[0]) or (i==3 and made[1])
		var status := "1 Focus"
		if finished(): status = "Closed"
		elif [brief,made[0],false,made[1]][i]: status = "Done"
		elif focus == 0: status = "No Focus"
		buttons[i].text += "   ·   " + status
	rest.text="Play the shift again" if finished() else "Coffee break   /   Restore up to 2 Focus"
	if quality()==2: rest.text="File proof • return to studio"
	rest.disabled=not finished() and focus>=4

func start_finale() -> void:
	finale = true
	entrance.enter(reduced_motion)
	requests = 2
	restored = false
	delivered = false
	turns = 0
	focus = 4
	message = "Duff pokes his head in. “Who gave the printer a roadmap?”"
	save_shift()
	refresh()

func act_finale(i: int) -> void:
	if delivered or turns >= 5:
		if i != 4: return
		if not delivered:
			start_finale()
			return
		finale = false
		turns = 0
		focus = 4
		brief = false
		made = [false,false]
		verified = [false,false]
		message = "Fresh shift. The printer looks suspiciously well rested."
		save_shift()
		refresh()
		back_to_studio.emit()
		return
	else:
		if i < 4 and buttons[i].disabled: return
		turns += 1
		if i == 4:
			focus = mini(4,focus+2)
			message = "Coffee break. The printer tries to expense the mug."
		else:
			focus -= 2 if i == 1 else 1
			match i:
				0:
					requests -= 1
					message = "Vig: “One extra goes in the drawer. The credits stay on my desk.”"
				1:
					requests = 0
					message = "Blitzo: “Oh, look at the punctures. Same bent prong!” He holds the two requests up to the light."
				2:
					delivered = restored and requests == 0
					pass_beat = delivered
					if delivered:
						message = "Torque checks the credits and signs the release slip."
					elif restored:
						message = "Torque: “Credits check out. Clear the inbox, then bring the slip back.”"
					elif requests == 0:
						message = "Torque: “Inbox is clear. Have Claude restore the credits, then bring the slip back.”"
					else:
						message = "Torque: “Two things before I sign. Restore the credits and clear the inbox.”"
				3:
					restored = true
					message = "Claude: “One missing line.” He puts the name back. “The stapler can apply in writing.”"
	save_shift()
	refresh()

func refresh_finale() -> void:
	phase_label.text = "RELEASE DESK   /   FINAL TICKET"
	title_label.text = "Scope Creep"
	objective.text = "Five turns. Restore the credits and clear the inbox, then have Torque verify and ship."
	meter.text = "Focus %d/4     Turns left %d" % [focus,5-turns]
	var queue := ["Clear","Multiplayer stapler","Multiplayer stapler + stapler matchmaking"]
	docket.text = "INBOX   %s\nCREDITS   %s" % [queue[requests],"Ready for proof" if restored else "Missing"]
	show_dialogue()
	var jobs := ["Park one extra","Bundle extras","Verify & ship","Restore credits"]
	var ended := delivered or turns >= 5
	for i in 4:
		buttons[i].text = NAMES[i] + "   /   " + jobs[i]
		buttons[i].disabled = ended or focus < (2 if i == 1 else 1) or (i < 2 and requests == 0) or (i == 3 and restored)
		var cost := 2 if i == 1 else 1
		var state := "%d Focus" % cost
		if ended: state = "Closed"
		elif (i < 2 and requests == 0) or (i == 3 and restored): state = "Done"
		elif focus < cost: state = "Need %d Focus" % cost
		buttons[i].text += "   ·   "+state
	rest.text = "Coffee break   /   Restore up to 2 Focus"
	rest.disabled = not ended and focus == 4
	if delivered:
		if not is_instance_valid(win_stage):
			win_stage = preload("res://cast_stage.gd").new()
			win_stage.painted_slots.assign([0,1,2,3])
			win_stage.victory = true
			win_stage.reduced = reduced_motion
			column.add_child(win_stage)
			column.move_child(win_stage,docket.get_index())
		reset_speaker()
		report.text = "Credits verified. Please close the door." + "\n\n" + preload("res://game_credits.gd").TEXT
		rest.text = "Play from the first shift"
	elif ended:
		reset_speaker()
		report.text = "DEADLINE   /   The release slip is unsigned. The stapler has booked a retrospective."
		rest.text = "Retry final ticket"

func save_shift() -> void:
	var cfg:=ConfigFile.new()
	cfg.set_value("shift","state",[turns,focus,brief,made,verified,message])
	cfg.set_value("finale","state",[finale,requests,restored,delivered])
	if OS.has_feature("web"):
		var storage = JavaScriptBridge.get_interface("localStorage")
		if storage:
			storage.setItem("slop-wars.shift.v3", cfg.encode_to_text())
	if cfg.save(SAVE)!=OK: push_warning("Shift save unavailable")

func load_shift() -> void:
	var cfg:=ConfigFile.new()
	var loaded := false
	if OS.has_feature("web"):
		var storage = JavaScriptBridge.get_interface("localStorage")
		if storage:
			var saved = storage.getItem("slop-wars.shift.v3")
			if saved == null: saved = storage.getItem("slop-wars.shift.v2")
			if saved is String:
				loaded = cfg.parse(saved)==OK
	if not loaded and cfg.load(SAVE)!=OK and cfg.load(PREVIOUS_SAVE)!=OK: return
	var s=cfg.get_value("shift","state",[])
	if not s is Array or s.size()!=6: return
	turns=s[0]; focus=s[1]; brief=s[2]; made=s[3]; verified=s[4]; message=s[5]

	var end_state = cfg.get_value("finale","state",[false,2,false,false])
	if end_state is Array and end_state.size()==4:
		finale=end_state[0]; requests=clampi(end_state[1],0,2); restored=end_state[2]; delivered=end_state[3]

func reset_speaker() -> void:
	speaker_face.get_parent().hide()
	report.remove_theme_font_override("font")
	report.remove_theme_constant_override("line_spacing")
	report.add_theme_font_size_override("font_size",20)

func show_dialogue() -> void:
	reset_speaker()
	report.text = message
	var who := Voice.speaker(message)
	if who < 0: return
	byline.text = Voice.identity(who)
	speaker_face.get_parent().show()
	speaker_face.speak(who,reduced_motion,pass_beat)
	pass_beat = false
	Voice.style(report,who,message)
