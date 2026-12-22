extends Control
## A fight on screen: the arena does the moving, this draws the commands, the bars, the weakness
## chips and the cut-ins (ONE MORE, BATON PASS, SHIP IT, dual techs), and turns taps into actions
## for battle_core. `run()` plays the fight to the end and returns true if the crew won.
## With `auto` on, the autoplayer picks every action (the end-to-end check, and a demo mode).

signal chosen(action: Dictionary)

const D = preload("res://campaign/data.gd")
const UI = preload("res://campaign/ui.gd")
const Core = preload("res://campaign/battle_core.gd")
const Auto = preload("res://campaign/autoplayer.gd")
const Arena = preload("res://campaign/arena.gd")
const Filigree = preload("res://campaign/filigree.gd")

var core: Core
var arena: Arena
var game: Node                 # campaign.gd, for sound
var auto := false
var keys := {}                 # unit index -> arena key
var trim := Filigree.new()     # gold scrollwork in the corners
var top := Control.new()       # enemy chips
var cards := Control.new()     # party cards
var menu := Control.new()      # commands
var over := Control.new()      # target buttons, cut-ins, banners
var intel: Label
var hook_row: Label
var menu_mode := "main"
var pending := {}              # the action being built (skill picked, waiting for a target)
var lead := ""                 # who leads the run (the cards show the job alone: "ORCH LEAD" ran into the next one)
var legend := false            # says what the marks on the weakness chart mean (the first arc)
var show_menus := false        # autoplay still draws the command menu for a moment (screenshots)
var pick_no := 0               # which _pick_target call is the latest
var picking := []              # [action, kind] while waiting for a target, so a turned phone redraws it

## Sideways the crew cards stand in a column down the left, the enemies across the top of the rest,
## and the commands on the right, so the middle of the screen is the fight.
const COL_W := 236.0
const COL_TOP := 104.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer in [trim, top, cards, menu, over]:
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	if game != null and game.has_signal("shape_changed"):
		game.shape_changed.connect(_on_shape)

func W() -> float:
	return size.x

func H() -> float:
	return size.y

func wide() -> bool:
	return W() > H() * 1.15

## Where crew card `k` sits: a row along the bottom upright, a column down the left sideways.
func card_rect(k: int) -> Rect2:
	if not wide():
		var w := (W() - 16) / 4.0
		return Rect2(8 + k * w, H() - 132, w, 124)
	var h := (H() - COL_TOP - 8.0) / 4.0
	return Rect2(8, COL_TOP + k * h, COL_W, h - 6)

## The phone turned: draw the bars, the cards and whatever is waiting for a tap again.
func _on_shape() -> void:
	if not is_inside_tree():
		return
	_draw_top()
	_draw_cards()
	if not picking.is_empty():
		_pick_target(picking[0], picking[1])
	elif menu.get_child_count() > 0:
		_show_menu(menu_mode)

# ---------------------------------------------------------------- set-up

## Stands both sides on the arena.
func stand() -> void:
	arena.clear_enemies()
	arena.hide_foxes()
	var f := 0
	for i in core.front:
		var id: String = core.units[i].id
		var at: Vector3 = Arena.FIGHT + Arena.RING_SPOTS[f]
		arena.add_fox(id, at, atan2(Arena.FIGHT.x - at.x, Arena.FIGHT.z - at.z))
		keys[i] = id
		f += 1
	if core.bench >= 0:
		var id: String = core.units[core.bench].id
		arena.add_fox(id, Arena.BENCH_SPOT, atan2(Arena.FIGHT.x - Arena.BENCH_SPOT.x, Arena.FIGHT.z - Arena.BENCH_SPOT.z))
		keys[core.bench] = id
		arena.pose(id, "type")
	var foes := core.alive(1)
	var spots: Array = Arena.FOE_SPOTS[clampi(foes.size(), 1, 3) - 1]
	var room: Vector2 = Arena.FOE_ROOM[spots.size() - 1]
	for k in foes.size():
		var i: int = foes[k]
		keys[i] = "u%d" % i
		arena.add_enemy(keys[i], core.units[i].id, Arena.FIGHT + spots[k], 0.0, room)
	arena.hem_in()

## Puts the fight on the arena and plays it. Returns true on a win.
func run() -> bool:
	stand()
	var foes := core.alive(1)
	# An entrance: close on the enemies while the crew closes in around them, then up and back.
	arena.close_in(core.front.map(func(i): return keys[i]))
	arena.frame(Arena.FIGHT + Vector3(0.4, 1.7, 3.9), Arena.FIGHT + Vector3(0, 0.9, 0), 0.0, 62)
	arena.shot_settle(1.1 if not auto else 0.3)
	_draw_top()
	_draw_cards()
	var boss := false
	for i in foes:
		boss = boss or core.units[i].boss
	_banner("BOSS FIGHT" if boss else "YOU GO FIRST" if core.teach else ("AMBUSH!" if core.round_no == 1 and core.queue.size() < core.units.size() - core.alive(1).size() else "ENCOUNTER"), UI.RED if boss else UI.GOLD)
	await _wait(1.0)
	await _present(core.events.duplicate())
	var seen := core.events.size()
	while core.phase in ["input", "enemy"]:
		if core.phase == "enemy":
			await _wait(0.25)
			core.enemy_turn()
		else:
			var a: Dictionary
			if auto:
				if show_menus:
					_show_menu("main")
					await _wait(0.9)
					if game != null and game.has_method("screen_ready"):
						await game.screen_ready("battle:main")
						_show_menu("skill")
						await _wait(0.5)
						await game.screen_ready("battle:skill")
					UI.clear(menu)
					arena.select("", false)
				await _wait(0.15)
				a = Auto.choose(core)
			else:
				_show_menu("main")
				a = await chosen
				picking = []
				UI.clear(menu)
				UI.clear(over)
				arena.select("", false)
			core.act(a)
		var ev: Array = core.events.slice(seen)
		seen = core.events.size()
		await _present(ev)
	UI.clear(menu)
	return core.phase == "won"

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _sfx(n: String, pitch := 1.0) -> void:
	if game != null and game.has_method("sfx"):
		game.sfx(n, pitch)

# ---------------------------------------------------------------- the top: enemies, hooks, intel

func _draw_top() -> void:
	UI.clear(top)
	trim.fit(size, wide(), card_rect(0).merge(card_rect(3)))
	var foes := core.alive(1)
	var w: float = (W() - 24) / maxf(1, foes.size())
	var x0 := 12.0
	if wide():
		var avail := W() - COL_W - 28.0
		w = minf(avail / maxf(1, foes.size()), 330.0)
		x0 = COL_W + 20.0 + (avail - w * foes.size()) / 2.0
	for k in foes.size():
		var i: int = foes[k]
		var u: Dictionary = core.units[i]
		var x := x0 + k * w
		UI.panel(top, Rect2(x + 4, 12, w - 8, 88), Color(0.07, 0.05, 0.09, 0.88), -0.12)
		UI.label(top, u.name + ("  DOWN" if u.down else ""), Vector2(x + 16, 14), 20, UI.RED if u.down else UI.CREAM, UI.SLANT, w - 24)
		UI.bar(top, Rect2(x + 16, 44, w - 36, 10), float(u.hp) / u.mhp, UI.RED)
		if core.base.get("wall", 0) >= 1:
			UI.label(top, "%d/%d" % [u.hp, u.mhp], Vector2(x + 16, 54), 14, UI.DIM, UI.MONO)
		# The weakness chart for this enemy, as far as the crew knows it.
		var cx := x + 14
		for t in D.TYPES:
			var known: bool = core.known.has(u.id) and core.known[u.id].has(t)
			var aff: String = u.aff.get(t, "") if known else "?"
			var tag: String = {"weak": "!", "resist": "-", "null": "x", "absorb": "<", "": "", "?": "?"}[aff]
			var c: Color = D.TYPE_COLORS[t] if aff in ["weak", "?", ""] else Color(D.TYPE_COLORS[t], 0.4)
			var chip := UI.label(top, D.TYPE_ICONS[t] + tag, Vector2(cx, 66), 17, c, UI.MONO)
			if aff == "weak":
				chip.add_theme_color_override("font_color", Color("#ff5a4a"))
			cx += (w - 24) / 5.0
	var hk := []
	for h in core.hooks:
		hk.append(D.HOOKS[h].name.trim_suffix(" Hook") + (" on" if core.hooks[h] else " CUT"))
	var harness: String = "Harness: " + (core.units[core.bench].name if core.bench >= 0 else "nobody")
	if not wide():
		hook_row = UI.label(top, harness + "   " + "   ".join(hk), Vector2(14, 104), 16, UI.CYAN, UI.BODY, W() - 28)
		intel = UI.label(top, _intel_text(), Vector2(14, 128), 18, UI.GOLD, UI.BODY, W() - 28)
		if _warning() == "":
			intel.add_theme_color_override("font_color", UI.CREAM)
	else:
		# Sideways the hooks sit over the crew column, the warning under the enemy bars.
		hook_row = UI.label(top, harness + "\n" + "   ".join(hk), Vector2(12, 10), 15, UI.CYAN, UI.BODY, COL_W)
		intel = UI.label(top, _intel_text(), Vector2(COL_W + 30, 106), 18, UI.GOLD, UI.BODY, W() - COL_W - 296)
		if _warning() == "":
			intel.add_theme_color_override("font_color", UI.CREAM)

## The warning about a big move, or else what the marks on the chart mean: only the ones up there now.
func _intel_text() -> String:
	var w := _warning()
	if w != "" or not legend:
		return w
	var marks := {}
	for i in core.alive(1):
		var u: Dictionary = core.units[i]
		for t in D.TYPES:
			marks[u.aff.get(t, "") if core.known.has(u.id) and core.known[u.id].has(t) else "?"] = true
	var out := []
	for m in [["weak", "! = weak, goes down"], ["resist", "- = resists"], ["null", "x = blocks"], ["absorb", "< = drains"], ["?", "? = not seen yet"]]:
		if marks.has(m[0]):
			out.append(m[1])
	return "    ".join(out)

func _warning() -> String:
	for i in core.alive(1):
		var u: Dictionary = core.units[i]
		if u.charging != "":
			return "⚠ %s is winding up %s. Guard, or knock it down first." % [u.name, D.SKILL[u.charging].name] if core.harness_live() else "Something big is coming."
	return ""

# ---------------------------------------------------------------- the bottom: the crew

func _draw_cards() -> void:
	UI.clear(cards)
	if wide():
		_draw_cards_wide()
		return
	var y := H() - 132
	var w := (W() - 16) / 4.0
	for k in core.front.size():
		var i: int = core.front[k]
		var u: Dictionary = core.units[i]
		var x := 8 + k * w
		var on: bool = i == core.cur and core.phase == "input"
		UI.panel(cards, Rect2(x + 2, y, w - 4, 124), Color(0.1, 0.08, 0.12, 0.94) if not on else Color(0.32, 0.22, 0.1, 0.96), 0.0, UI.GOLD if on else Color(0, 0, 0, 0))
		UI.portrait(cards, u.id, Rect2(x + 8, y + 6, 46, 46))
		UI.label(cards, u.name, Vector2(x + 58, y + 4), 18, UI.CREAM, UI.SLANT, w - 60)
		UI.label(cards, D.ROLE[u.role].short, Vector2(x + 58, y + 28), 14, D.ROLE[u.role].color, UI.MONO)
		UI.label(cards, "HP %d" % u.hp, Vector2(x + 8, y + 56), 15, UI.CREAM, UI.MONO)
		UI.bar(cards, Rect2(x + 8, y + 76, w - 20, 9), float(u.hp) / u.mhp, UI.GREEN if u.hp > u.mhp * 0.3 else UI.RED)
		UI.label(cards, "SP %d" % u.sp, Vector2(x + 8, y + 86), 15, UI.CREAM, UI.MONO)
		UI.bar(cards, Rect2(x + 8, y + 106, w - 20, 7), float(u.sp) / maxf(1, u.msp), Color("#5fb3ff"))
		if u.ko:
			UI.label(cards, "OUT", Vector2(x + 10, y + 40), 34, UI.RED, UI.SLANT, w - 20, HORIZONTAL_ALIGNMENT_CENTER)
		elif u.down:
			UI.label(cards, "DOWN", Vector2(x + 10, y + 40), 28, UI.GOLD, UI.SLANT, w - 20, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_cards_wide() -> void:
	for k in core.front.size():
		var i: int = core.front[k]
		var u: Dictionary = core.units[i]
		var r := card_rect(k)
		var on: bool = i == core.cur and core.phase == "input"
		UI.panel(cards, r, Color(0.1, 0.08, 0.12, 0.94) if not on else Color(0.32, 0.22, 0.1, 0.96), 0.0, UI.GOLD if on else Color(0, 0, 0, 0))
		var x := r.position.x
		var y := r.position.y
		var ph := minf(44.0, r.size.y - 50.0)
		UI.portrait(cards, u.id, Rect2(x + 6, y + 6, ph, ph))
		UI.label(cards, u.name, Vector2(x + ph + 14, y + 4), 18, UI.CREAM, UI.SLANT, r.size.x - ph - 20)
		UI.label(cards, D.ROLE[u.role].short, Vector2(x + ph + 14, y + 26), 14, D.ROLE[u.role].color, UI.MONO)
		var by := y + r.size.y - 40.0
		UI.label(cards, "HP %d" % u.hp, Vector2(x + 8, by - 2), 14, UI.CREAM, UI.MONO)
		UI.bar(cards, Rect2(x + 80, by + 5, r.size.x - 90, 8), float(u.hp) / u.mhp, UI.GREEN if u.hp > u.mhp * 0.3 else UI.RED)
		UI.label(cards, "SP %d" % u.sp, Vector2(x + 8, by + 17), 14, UI.CREAM, UI.MONO)
		UI.bar(cards, Rect2(x + 80, by + 24, r.size.x - 90, 6), float(u.sp) / maxf(1, u.msp), Color("#5fb3ff"))
		if u.ko:
			UI.label(cards, "OUT", Vector2(x + 110, y + 4), 30, UI.RED, UI.SLANT, r.size.x - 116, HORIZONTAL_ALIGNMENT_RIGHT)
		elif u.down:
			UI.label(cards, "DOWN", Vector2(x + 110, y + 6), 24, UI.GOLD, UI.SLANT, r.size.x - 116, HORIZONTAL_ALIGNMENT_RIGHT)

# ---------------------------------------------------------------- commands

func _show_menu(mode: String) -> void:
	menu_mode = mode
	UI.clear(menu)
	UI.clear(over)
	_draw_cards()
	var u: Dictionary = core.units[core.cur]
	arena.select(keys[core.cur], true, D.FOX[u.id].color)
	arena.shot_turn(keys[core.cur])
	arena.hem_in(arena.actors[keys[core.cur]].home)
	var acts := core.legal()
	var x := W() - 250
	var y := H() - 150
	match mode:
		"main":
			var rows := []
			if _has(acts, "all_out"):
				rows.append(["SHIP IT!", UI.RED, func(): chosen.emit({"kind": "all_out"})])
			if _has(acts, "baton"):
				rows.append(["BATON PASS", UI.CYAN, func(): _show_menu("baton")])
			rows.append(["ATTACK", UI.CREAM, func(): _pick_target({"kind": "attack"}, "one")])
			rows.append(["SKILL", UI.GOLD, func(): _show_menu("skill")])
			if _has(acts, "dual"):
				rows.append(["DUAL TECH", Color("#ff9a3a"), func(): _show_menu("dual")])
			if _has(acts, "scan"):
				rows.append(["SCAN (free)", Color("#c58cff"), func(): _pick_target({"kind": "scan"}, "one")])
			if _has(acts, "item"):
				rows.append(["ITEM", UI.GREEN, func(): _show_menu("item")])
			rows.append(["GUARD", UI.DIM, func(): chosen.emit({"kind": "guard"})])
			_tip(rows.size())
			if wide():
				# Sideways: one stack on the right, or two stacks when there are more than five.
				var cols := 1 if rows.size() <= 5 else 2
				var per := ceili(rows.size() / float(cols))
				var bw := 236.0 if cols == 1 else 214.0
				var x0 := W() - 8.0 - cols * bw - (cols - 1) * 10.0
				var y0 := H() - 8.0 - per * 70.0 + 6.0
				UI.label(menu, u.name + ("  ·  ONE MORE" if core.extra else ""), Vector2(x0, y0 - 36), 24, UI.GOLD if core.extra else UI.CREAM, UI.SLANT, cols * bw)
				for k in rows.size():
					var r: Array = rows[k]
					var c := k / per
					var b := UI.button(menu, r[0], Rect2(x0 + c * (bw + 10.0), y0 + (k % per) * 70, bw, 64), r[1], 26)
					b.pressed.connect(r[2])
					UI.slide_in(b, Vector2(260, 0), 0.22, k * 0.035)
				return
			# More than four commands stand in two stacks: one tall stack hid the fox at the near right corner.
			var stacks := 1 if rows.size() <= 4 else 2
			var deep := ceili(rows.size() / float(stacks))
			y -= deep * 70
			UI.label(menu, u.name + ("  ·  ONE MORE" if core.extra else ""), Vector2(x - 40, y - 34) if stacks == 1 else Vector2(24, y - 34), 24, UI.GOLD if core.extra else UI.CREAM, UI.SLANT)
			for k in rows.size():
				var r: Array = rows[k]
				var b := UI.button(menu, r[0], Rect2(x - k * 9 if stacks == 1 else 14.0 + (k / deep) * 260.0, y + (k % deep) * 70, 236 if stacks == 1 else 250, 62), r[1], 28 if stacks == 1 else 26)
				b.pressed.connect(r[2])
				UI.slide_in(b, Vector2(260, 0), 0.22, k * 0.035)
		"skill", "item", "dual", "baton":
			var rows := []
			match mode:
				"skill":
					for s in u.skills:
						var sk: Dictionary = D.SKILL[s]
						var ok: bool = sk.sp <= u.sp
						var c: Color = D.TYPE_COLORS.get(sk.get("type", "none"), UI.GREEN) if sk.kind == "attack" else UI.GREEN
						var txt := "%s  %s  %dSP" % [D.TYPE_NAMES.get(sk.get("type", "none"), "Support") if sk.kind == "attack" else "Support", sk.name, sk.sp]
						rows.append([txt, c, ok, sk.get("text", ""), func(): _pick_target({"kind": "skill", "skill": s}, sk.target)])
				"item":
					for it in core.items:
						if core.items[it] <= 0:
							continue
						var d: Dictionary = D.ITEM[it]
						rows.append(["%s ×%d" % [d.name, core.items[it]], UI.GREEN, true, d.text, func(): _pick_target({"kind": "item", "item": it}, d.target)])
				"dual":
					for dr in core.duals_ready(core.cur):
						var dt: Dictionary = D.DUAL[dr.key]
						var partner: String = core.units[dr.partner].name
						rows.append(["%s (+%s) %dSP" % [dt.name, partner, dt.sp], Color("#ff9a3a"), true, dt.line,
							func(): _pick_target({"kind": "dual", "dual": dr.key, "partner": dr.partner}, dt.target)])
				"baton":
					for a in acts:
						if a.kind == "baton":
							var to: Dictionary = core.units[a.to]
							var swap: bool = a.to == core.bench
							rows.append(["→ " + to.name + ("  (swap in)" if swap else ""), UI.CYAN, true,
								"Takes the One More, hits %d%% harder.%s" % [int((D.BATON_BOOST[mini(core.chain.size(), 3)] - 1.0) * 100), " Swaps into %s's role." % u.name if swap else ""],
								func(): chosen.emit(a)])
			if wide():
				_list_wide(rows)
				return
			var top_y := H() - 150 - rows.size() * 74 - 70
			top_y = maxf(top_y, 170)
			UI.panel(menu, Rect2(12, top_y - 8, W() - 24, H() - 150 - top_y + 70), Color(0.06, 0.05, 0.08, 0.9))
			for k in rows.size():
				var r: Array = rows[k]
				var b := _row(r, Rect2(24, top_y + k * 74, W() - 48, 64))
				UI.slide_in(b, Vector2(0, 30), 0.2, k * 0.03)
			var back := UI.button(menu, "BACK", Rect2(W() - 180, H() - 150 - 4, 160, 60), UI.DIM, 24)
			back.pressed.connect(func(): _show_menu("main"))

## The first fight explains each idea the first time it can be used, and why it works (Duff, Dec 22: players
## need "why you're doing it"): the weak spot, then handing over the extra go, then SHIP IT. One at a time,
## on the turn of a fox who can act on it, and gone for good once the crew has shipped one.
const WHY_WEAK := {"tick": "A Ticket Tick is paperwork, and paperwork hates a stamp.",
	"flaky": "A Flaky Test falls apart the moment you really test it."}

func _tip_words() -> String:
	var a: Dictionary = core.teach_step()
	if a.is_empty():
		return ""
	if a.kind == "all_out":
		return "They're all on the floor, so nobody can hit back. Tap SHIP IT! and everyone piles on at once."
	var foe: Dictionary = core.units[a.target]
	if a.get("ready", false):
		return "%s is set up: the next hit is sure to knock it over. Tap ATTACK, then %s." % [foe.name, foe.name]
	var again := "It's down, so you go again. " if core.extra else ""
	if a.kind == "baton":
		var to: String = core.units[a.to].name
		if a.get("set_up", false):
			return again + "Nobody up front has what %s hates, but %s can set it up. Tap BATON PASS to hand over your go." % [foe.name, to]
		return again + "%s doesn't mind anything you've got. %s has something it hates. Tap BATON PASS to hand over your go." % [foe.name, to]
	var sk: Dictionary = D.SKILL[a.skill]
	if a.get("set_up", false):
		return again + "Nobody up front has what %s hates, so set it up. Tap SKILL, then %s: the next hit on it is sure to knock it over." % [foe.name, sk.name]
	return "%s Tap SKILL, then %s. It falls over, so you go again." % [
		WHY_WEAK.get(foe.id, "%s can't stand %s moves." % [foe.name, D.TYPE_NAMES[sk.type]]), sk.name]

## `commands`: how many buttons share the screen with it.
func _tip(commands: int) -> void:
	var words := _tip_words()
	if words == "":
		return
	var px := 18
	var r: Rect2
	if wide():      # between the crew column and the commands, along the bottom
		var room := W() - COL_W - 22.0 - (258.0 if commands <= 5 else 456.0)
		r = Rect2(COL_W + 22.0, 0, room, 0)
	elif commands <= 4:      # one stack of commands: beside it
		px = 20
		r = Rect2(12, 0, 226, 0)
	else:           # two stacks: over them
		r = Rect2(12, 0, W() - 24.0, 0)
	var tall: float = UI.BODY.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, px).y
	r.size.y = tall + 3.0 * roundf(tall / UI.BODY.get_height(px)) + 18.0      # a Label adds 3 px between lines
	var foot := H() - 8.0 if wide() else (H() - 222.0 if commands <= 4 else H() - 150.0 - ceili(commands / 2.0) * 70.0 - 40.0)
	r.position.y = foot - r.size.y
	var p := UI.panel(menu, r, Color(0.07, 0.05, 0.09, 0.93), 0.0, UI.GOLD)
	p.set_meta("tip", true)
	UI.label(p, words, Vector2(12, 8), px, UI.CREAM, UI.BODY, r.size.x - 24)
	UI.pop_in(p, 0.2, 0.25)

## Sideways: the skill (item, dual, baton) list fills the space right of the crew column, in as many
## columns as it needs, with BACK in the bottom-right corner.
func _list_wide(rows: Array) -> void:
	var px := COL_W + 20.0
	var pw := W() - px - 8.0
	var top_y := 100.0
	var per := maxi(1, int((H() - top_y - 8.0 - 76.0) / 74.0))
	var cols := maxi(1, ceili(rows.size() / float(per)))
	var per_col := ceili(rows.size() / float(cols))
	var cw := (pw - 24.0 - (cols - 1) * 12.0) / cols
	UI.panel(menu, Rect2(px, top_y - 8, pw, H() - top_y), Color(0.06, 0.05, 0.08, 0.9))
	for k in rows.size():
		var r: Array = rows[k]
		var x := px + 12.0 + (k / per_col) * (cw + 12.0)
		var y := top_y + (k % per_col) * 74.0
		var b := _row(r, Rect2(x, y, cw, 64))
		UI.slide_in(b, Vector2(0, 30), 0.2, k * 0.03)
	var back := UI.button(menu, "BACK", Rect2(W() - 180, H() - 72, 160, 64), UI.DIM, 24)
	back.pressed.connect(func(): _show_menu("main"))

## One choice in a list: its name, and what it does on a line of its own under the name, both on the button.
## (Under the button, the words ran into the next one.) `r` is [name, colour, usable, what it does, on tap].
func _row(r: Array, rect: Rect2) -> Button:
	var b := UI.button(menu, r[0], rect, r[1], 22, -0.1, r[2])
	b.pressed.connect(r[4])
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s: StyleBox = b.get_theme_stylebox(state).duplicate()
		s.content_margin_top = 2.0
		s.content_margin_bottom = 26.0
		b.add_theme_stylebox_override(state, s)
	var room := rect.size.x - 36.0
	var px := 15
	while px > 11 and UI.BODY.get_string_size(r[3], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	var ink: Color = b.get_theme_color("font_color" if r[2] else "font_disabled_color")
	var l := UI.label(b, r[3], Vector2(18, 38), px, ink, UI.BODY)
	l.add_theme_constant_override("outline_size", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size = Vector2(room, 20)
	return b

func _has(acts: Array, kind: String) -> bool:
	for a in acts:
		if a.kind == kind:
			return true
	return false

## Waits for a target tap (an enemy marker or a crew card), or fires at once for all-target moves.
func _pick_target(a: Dictionary, kind: String) -> void:
	if kind in ["all", "allies", "self", "none"]:
		a["target"] = -1
		chosen.emit(a)
		return
	UI.clear(menu)
	UI.clear(over)
	picking = [a, kind]
	var pool := []
	match kind:
		"one":
			pool = core.alive(1)
		"ally":
			pool = core.front.filter(func(i): return not core.units[i].ko)
		"fallen":
			pool = core.front.filter(func(i): return core.units[i].ko)
	if not wide():
		UI.label(over, "Pick a target", Vector2(20, H() - 230), 26, UI.GOLD, UI.SLANT)
	else:
		UI.label(over, "Pick a target", Vector2(COL_W + 24, H() - 56), 26, UI.GOLD, UI.SLANT)
	var back := UI.button(over, "BACK", Rect2(W() - 180, H() - 214, 160, 60) if not wide() else Rect2(W() - 180, H() - 72, 160, 64), UI.DIM, 24)
	back.pressed.connect(func():
		picking = []
		_show_menu("main"))
	if kind == "one":
		arena.shot_targets(0.35)
		# The buttons go where the enemies are once the camera is still, however slow the frames are.
		pick_no += 1
		var mine := pick_no
		while arena.cam_tween != null and arena.cam_tween.is_valid() and arena.cam_tween.is_running():
			await get_tree().process_frame
		await get_tree().process_frame
		if mine != pick_no or picking.is_empty():
			return       # BACK was pressed or the phone turned while the camera moved
	# Each enemy's button sits on it, and is never wider than the gap to the next one.
	var spots := {}
	var pad := 160.0
	for i in pool:
		if core.units[i].side == 1:
			spots[i] = arena.on_screen(arena.chest(keys[i])) * size
			for j in spots:
				if j != i:
					pad = minf(pad, absf(spots[i].x - spots[j].x) - 6.0)
	for i in pool:
		var u: Dictionary = core.units[i]
		var r: Rect2
		if u.side == 1:
			r = Rect2(spots[i] - Vector2(pad / 2.0, 50), Vector2(pad, 100))
		else:
			r = card_rect(core.front.find(i))
		var hint := _hint(a, i)
		# The whole name shows: "Orphan Commit" and "Rubberstamp" lost their ends at the full size.
		var font_size := 22
		while font_size > 14 and UI.SLANT.get_multiline_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > r.size.x - 30.0:
			font_size -= 1
		var b := UI.button(over, hint, r, Color(1, 1, 1, 0.18) if u.side == 1 else Color(0.56, 0.89, 0.7, 0.35), font_size, 0.0)
		b.add_theme_color_override("font_color", UI.CREAM)
		b.add_theme_color_override("font_outline_color", UI.INK)      # a pale enemy or a lamp can be right behind it
		b.add_theme_constant_override("outline_size", 7)
		b.pressed.connect(func():
			a["target"] = i
			chosen.emit(a))
		UI.pop_in(b, 0.2)

## What the crew knows this move will do to target `i`: "WEAK!", "resists", "?".
func _hint(a: Dictionary, i: int) -> String:
	var u: Dictionary = core.units[i]
	if u.side == 0:
		return u.name
	var types := []
	match a.kind:
		"skill":
			types = [D.SKILL[a.skill].get("type", "")]
		"dual":
			types = D.DUAL[a.dual].get("types", [])
		"scan":
			return "SCAN\n" + u.name
		_:
			return u.name
	var best := ""
	for t in types:
		if t == "" or t == "none":
			continue
		if not (core.known.has(u.id) and core.known[u.id].has(t)):
			best = "?" if best == "" else best
			continue
		var aff: String = u.aff.get(t, "")
		if aff == "weak":
			return "WEAK!\n" + u.name
		best = {"resist": "resists", "null": "blocks", "absorb": "DRAINS", "": "normal"}[aff] if best in ["", "?"] else best
	return (best + "\n" if best != "" else "") + u.name

# ---------------------------------------------------------------- showing what happened

func _present(ev: Array) -> void:
	var k := 0
	while k < ev.size():
		var e: Dictionary = ev[k]
		match e.t:
			"turn":
				_draw_cards()
				_draw_top()
				var who: String = keys[e.who]
				if core.units[e.who].side == 1:
					arena.select(who, true, UI.RED)
					arena.hem_in(null, who)
					arena.shot_foe(who, 0.4)
					await _wait(0.35)
			"stand":
				arena.stand_up(keys[e.who])
				_float_text(core.units[e.who].name + " gets up", UI.DIM)
				await _wait(0.4)
			"act":
				await _act(e, ev, k)
				# _act shows the hits that belong to this move; skip them here.
				k += 1
				while k < ev.size() and ev[k].t in ["hit", "absorb", "heal", "buff", "sp", "mark", "guard_hook"]:
					k += 1
				_draw_top()
				_draw_cards()
				continue
			"dual":
				await _dual_cutin(e)
				var start := k + 1
				var hits := []
				var j := start
				while j < ev.size() and ev[j].t in ["hit", "absorb", "heal", "buff", "sp", "guard_hook"]:
					hits.append(ev[j])
					j += 1
				await _land(e.who, hits, "melee", UI.GOLD, e.partner)
				k = j
				_draw_top()
				_draw_cards()
				continue
			"one_more":
				await _one_more(e)
			"baton":
				await _baton(e)
			"all_out":
				await _all_out(e, ev, k)
				k += 1
				while k < ev.size() and ev[k].t == "hit":
					k += 1
				_draw_top()
				_draw_cards()
				continue
			"scan":
				_sfx("scan")
				arena.ring_burst(arena.actors[keys[e.dst]].root.position, Color("#c58cff"), 1.8)
				_banner("SCAN: " + core.units[e.dst].name, Color("#c58cff"))
				_draw_top()
				await _wait(0.6)
			"charge":
				_sfx("creak")
				_banner(core.units[e.who].name + " is winding up " + e.name + "!", UI.RED)
				arena.ring_burst(arena.actors[keys[e.who]].root.position, UI.RED, 2.4)
				_draw_top()
				await _wait(0.9)
			"cut":
				_sfx("bad")
				_banner("HOOK CUT: " + D.HOOKS[e.hook].name, UI.RED)
				_draw_top()
				await _wait(0.8)
			"enrage":
				_banner(core.units[e.who].name + " stops holding back.", UI.RED)
				await _wait(0.7)
			"revive":
				arena.revive(keys[e.dst])
				_sfx("up")
				await _wait(0.4)
			"regen":
				pass
			"win":
				_sfx("win")
				arena.select("", false)
				arena.line_up(core.front.map(func(i): return keys[i]))
				for i in core.front:
					if not core.units[i].ko:
						arena.pose(keys[i], ["arms_up", "hero", "salute", "present"][i % 4], "happy")
				_banner("CLEAR!", UI.GOLD)
				await _wait(1.6)
			"lose":
				_sfx("lose")
				_banner("THE CREW IS DOWN", UI.RED)
				await _wait(1.4)
			_:
				pass
		k += 1

func _act(e: Dictionary, ev: Array, k: int) -> void:
	var who: String = keys[e.who]
	var u: Dictionary = core.units[e.who]
	var hits := []
	var j := k + 1
	while j < ev.size() and ev[j].t in ["hit", "absorb", "heal", "buff", "sp", "mark", "guard_hook"]:
		hits.append(ev[j])
		j += 1
	var type: String = e.get("type", "")
	var color: Color = D.TYPE_COLORS.get(type, UI.GREEN) if type != "" else UI.GREEN
	if e.kind == "guard":
		arena.pose(who, "cross")
		_float_text(u.name + " guards", UI.DIM)
		await _wait(0.45)
		return
	if e.name != "Attack":
		_banner(e.name, color)
	var style := "melee"
	if e.kind in ["heal", "buff", "item", "mark", "revive"] or (e.kind == "attack" and D.SKILL.get(e.get("skill", ""), {}).get("target", "") == "all"):
		style = "cast"
	if e.kind in ["debuff", "cut", "drain"] and u.side == 1:
		style = "cast"
	if u.side == 0 and style == "melee" and not auto:
		arena.shot_turn(who, 0.25)
	await _land(e.who, hits, style, color)

## Plays a move's travel, then each of its results in time with the impact.
## A dual tech's `partner` comes at the same enemy from their own side.
func _land(src: int, hits: Array, style: String, color := UI.GOLD, partner := -1) -> void:
	var who: String = keys[src]
	var target := -1
	for h in hits:
		if h.has("dst") and core.units[h.dst].side != core.units[src].side:
			target = h.dst
			break
	var impact := 0.3
	if target >= 0:
		arena.face(who, arena.actors[keys[target]].home, 0.12)
		if core.units[src].side == 0:
			arena.hem_in(arena.actors[who].home)
		else:
			arena.shot_turn(keys[target], 0.2)      # an enemy's blow: back out to see who it goes for
	if style == "melee" and target >= 0:
		_sfx("whoosh")
		if partner >= 0:
			arena.lunge(keys[partner], keys[target])
		impact = arena.lunge(who, keys[target])
	else:
		_sfx("up" if hits.size() > 0 and hits[0].t in ["heal", "buff"] else "whoosh")
		impact = arena.cast(who, color)
	await _wait(impact)
	if target >= 0 and core.units[src].side == 0 and hits.size() == 1:
		arena.shot_foe(keys[target], 0.15, who)
	for h in hits:
		_result(h, who)
		await _wait(0.12 if hits.size() > 1 else 0.05)
	await _wait(0.5)
	if style != "melee":
		arena.face_yaw(who, arena.actors[who].rest, 0.25)

func _result(h: Dictionary, by := "") -> void:
	match h.t:
		"hit":
			var key: String = keys[h.dst]
			var at: Vector3 = arena.head(key)
			var c: Color = D.TYPE_COLORS.get(h.type, UI.CREAM)
			var big: bool = h.aff == "weak" or h.crit
			if h.aff == "null":
				arena.number(at, "BLOCK", UI.DIM, 56)
				_sfx("bad", 0.8)
				return
			arena.flinch(key, c, big, by)
			arena.number(at, str(h.dmg), UI.CREAM if core.units[h.dst].side == 1 else UI.RED, 84 if big else 66)
			if h.aff == "weak":
				arena.number(at + Vector3(0, 0.45, 0), "WEAK!", Color("#ff5a4a"), 64)
			elif h.aff == "resist":
				arena.number(at + Vector3(0, 0.45, 0), "resist", UI.DIM, 44)
			if h.crit:
				arena.number(at + Vector3(0.3, 0.75, 0), "CRITICAL", UI.GOLD, 56)
			_sfx("boom" if big else "stamp", 1.1 if big else 1.0)
			if big:
				arena.hit_stop(0.07)
			if h.down:
				arena.knock_down(key)
				arena.number(at + Vector3(-0.3, 0.2, 0), "DOWN", UI.GOLD, 60)
				_sfx("down")
			elif h.get("stagger", false):
				arena.number(at + Vector3(-0.3, 0.2, 0), "STAGGER", UI.GOLD, 44)
			if h.ko:
				arena.knock_out(key)
		"absorb":
			arena.number(arena.head(keys[h.dst]), "DRAIN +%d" % h.n, UI.GREEN, 56)
			arena.heal_fx(keys[h.dst])
			_sfx("bad")
		"heal":
			arena.heal_fx(keys[h.dst])
			arena.number(arena.head(keys[h.dst]), "+%d" % h.n, UI.GREEN, 60)
			_sfx("good")
		"sp":
			arena.number(arena.head(keys[h.dst]) + Vector3(0, -0.3, 0), ("+%d SP" if h.n > 0 else "%d SP") % h.n, Color("#5fb3ff"), 48)
		"buff":
			var up: bool = h.dir > 0
			arena.number(arena.head(keys[h.dst]) + Vector3(0, 0.3, 0), ("ATK " if h.stat == "atk" else "DEF ") + ("▲" if up else "▼"), UI.GOLD if up else UI.RED, 46)
		"mark":
			arena.number(arena.head(keys[h.dst]), "REPRO'D", UI.GREEN, 50)
		"guard_hook":
			arena.number(arena.head(keys[h.dst]), "HELD ON", UI.CYAN, 56)
			_banner("GUARD HOOK caught " + core.units[h.dst].name, UI.CYAN)

# ---------------------------------------------------------------- cut-ins

## A band under the enemies' bars, over the back wall: in the middle of the screen it hid the enemies.
func _banner(text: String, color: Color) -> void:
	var p := UI.panel(over, Rect2(-20, H() * (0.165 if not wide() else 0.205), W() + 40, 64), Color(color, 0.92), -0.25)
	var l := UI.label(p, text, Vector2(30, 6), 34, UI.INK if color.get_luminance() > 0.45 else UI.CREAM, UI.SLANT, W() - 20, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_constant_override("outline_size", 0)
	UI.slide_in(p, Vector2(-W(), 0), 0.22)
	var t := p.create_tween()
	t.tween_interval(0.9)
	if UI.still:
		t.tween_property(p, "modulate:a", 0.0, 0.2)
	else:
		t.tween_property(p, "position:x", W() + 40, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_callback(p.queue_free)

func _float_text(text: String, color: Color) -> void:
	var l := UI.label(over, text, Vector2(20, H() * 0.3), 26, color, UI.SLANT, W() - 40, HORIZONTAL_ALIGNMENT_CENTER)
	var t := l.create_tween()
	t.tween_property(l, "position:y", H() * (0.3 if UI.still else 0.27), 0.8)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	t.tween_callback(l.queue_free)

## ONE MORE: the fox's portrait slashes in from the side with the words.
func _one_more(e: Dictionary) -> void:
	var u: Dictionary = core.units[e.who]
	_sfx("good", 1.2)
	if u.side == 1:
		_banner(u.name + ": ONE MORE", UI.RED)
		await _wait(0.6)
		return
	var layer := Control.new()
	layer.size = size
	over.add_child(layer)
	var stripe := UI.panel(layer, Rect2(-60, H() * 0.24, W() + 120, H() * 0.2), Color(D.FOX[u.id].color, 0.95), -0.35)
	UI.portrait(stripe, u.id, Rect2(70, 10, H() * 0.2 - 20, H() * 0.2 - 20))
	var words := UI.label(stripe, "ONE MORE!", Vector2(H() * 0.2 + 40, H() * 0.05), 64, UI.CREAM, UI.SLANT)
	words.rotation = -0.08
	UI.slide_in(stripe, Vector2(W() + 200, 0), 0.2)
	await _wait(0.75 if not auto else 0.3)
	var t := layer.create_tween()
	t.tween_property(layer, "modulate:a", 0.0, 0.18)
	t.tween_callback(layer.queue_free)
	if e.all_down:
		_banner("Everyone's down! SHIP IT?", UI.RED)
		await _wait(0.5)

func _baton(e: Dictionary) -> void:
	_sfx("whoosh", 1.3)
	var a: Dictionary = core.units[e.from]
	var b: Dictionary = core.units[e.to]
	var layer := Control.new()
	layer.size = size
	over.add_child(layer)
	var left := UI.panel(layer, Rect2(-20, H() * 0.26, W() * 0.56, H() * 0.18), Color(D.FOX[a.id].color, 0.95), -0.3)
	UI.portrait(left, a.id, Rect2(24, 8, H() * 0.18 - 16, H() * 0.18 - 16))
	var right := UI.panel(layer, Rect2(W() * 0.46, H() * 0.26, W() * 0.56, H() * 0.18), Color(D.FOX[b.id].color, 0.95), -0.3)
	UI.portrait(right, b.id, Rect2(W() * 0.56 - H() * 0.18 - 8, 8, H() * 0.18 - 16, H() * 0.18 - 16))
	UI.slide_in(left, Vector2(-W(), 0), 0.2)
	UI.slide_in(right, Vector2(W(), 0), 0.2)
	var words := UI.label(layer, "BATON PASS" + ("  ·  SWAP IN" if e.swap else ""), Vector2(0, H() * 0.45), 46, UI.CREAM, UI.SLANT, W(), HORIZONTAL_ALIGNMENT_CENTER)
	UI.pop_in(words, 0.2, 0.15)
	if e.swap:
		# The Harness and the passer trade places on the floor.
		arena.swap_places(keys[e.from], keys[e.to])
	else:
		arena.hop(keys[e.to])
	arena.pose(keys[e.from], "present")
	arena.pose(keys[e.to], "hero", "smug")
	await _wait(0.85 if not auto else 0.3)
	var t := layer.create_tween()
	t.tween_property(layer, "modulate:a", 0.0, 0.18)
	t.tween_callback(layer.queue_free)
	_draw_cards()
	_draw_top()

func _dual_cutin(e: Dictionary) -> void:
	_sfx("boom", 0.8)
	var a: Dictionary = core.units[e.who]
	var b: Dictionary = core.units[e.partner]
	var layer := Control.new()
	layer.size = size
	over.add_child(layer)
	var back := ColorRect.new()
	back.size = size
	back.color = Color(0, 0, 0, 0.55)
	layer.add_child(back)
	var s1 := UI.panel(layer, Rect2(-30, H() * 0.18, W() + 60, H() * 0.17), Color(D.FOX[a.id].color, 0.95), -0.3)
	UI.portrait(s1, a.id, Rect2(60, 8, H() * 0.17 - 16, H() * 0.17 - 16))
	var s2 := UI.panel(layer, Rect2(-30, H() * 0.37, W() + 60, H() * 0.17), Color(D.FOX[b.id].color, 0.95), -0.3)
	UI.portrait(s2, b.id, Rect2(W() - H() * 0.17, 8, H() * 0.17 - 16, H() * 0.17 - 16))
	UI.slide_in(s1, Vector2(-W(), 0), 0.2)
	UI.slide_in(s2, Vector2(W(), 0), 0.2, 0.08)
	UI.label(layer, "DUAL TECH", Vector2(0, H() * 0.56), 30, UI.GOLD, UI.SLANT, W(), HORIZONTAL_ALIGNMENT_CENTER)
	var n := UI.label(layer, e.name, Vector2(0, H() * 0.6), 52, UI.CREAM, UI.SLANT, W(), HORIZONTAL_ALIGNMENT_CENTER)
	UI.pop_in(n, 0.25, 0.2)
	UI.label(layer, e.line, Vector2(30, H() * 0.69), 20, UI.CREAM, UI.BODY, W() - 60, HORIZONTAL_ALIGNMENT_CENTER)
	arena.pose(keys[e.who], "point", "angry")
	arena.pose(keys[e.partner], "point_up", "angry")
	arena.hop(keys[e.partner])
	await _wait(1.3 if not auto else 0.35)
	var t := layer.create_tween()
	t.tween_property(layer, "modulate:a", 0.0, 0.2)
	t.tween_callback(layer.queue_free)

## SHIP IT: the all-out attack. A full-screen slash card with the crew, then the dust cloud.
func _all_out(e: Dictionary, ev: Array, k: int) -> void:
	_sfx("boom", 0.7)
	var layer := Control.new()
	layer.size = size
	over.add_child(layer)
	var red := ColorRect.new()
	red.size = size
	red.color = Color("#c8102e")
	layer.add_child(red)
	var crew: Array = e.crew
	for c in crew.size():
		var id: String = core.units[crew[c]].id
		var s := UI.panel(layer, Rect2(-40, H() * (0.12 + c * 0.13), W() + 80, H() * 0.12), Color(UI.INK, 0.9), -0.4)
		UI.portrait(s, id, Rect2(80 + c * 60, 6, H() * 0.12 - 12, H() * 0.12 - 12))
		UI.slide_in(s, Vector2(W() * (1 if c % 2 == 0 else -1), 0), 0.18, c * 0.06)
	var words := UI.label(layer, "SHIP IT!", Vector2(0, H() * 0.66), 110, UI.CREAM, UI.SLANT, W(), HORIZONTAL_ALIGNMENT_CENTER)
	words.rotation = -0.1
	UI.pop_in(words, 0.25, 0.25)
	await _wait(1.1 if not auto else 0.3)
	var t := layer.create_tween()
	t.tween_property(layer, "modulate:a", 0.0, 0.2)
	t.tween_callback(layer.queue_free)
	var keys_crew := []
	for i in crew:
		keys_crew.append(keys[i])
	arena.shot_settle(0.4)
	var dur := arena.all_out_cloud(keys_crew, Arena.FIGHT)
	await _wait(dur)
	var j := k + 1
	while j < ev.size() and ev[j].t == "hit":
		_result(ev[j])
		j += 1
	arena.hit_stop(0.1)
	arena.shake = 1.2
	_banner("SHIPPED", UI.GOLD)
	await _wait(0.9)
