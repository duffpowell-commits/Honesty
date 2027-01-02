extends Control
## A fight on screen: the arena does the moving, this draws the commands, the bars and the cut-ins
## (RERUN, PUSH COMMIT, SHIP IT, dual techs), and turns taps into actions for battle_core.
## The screen only holds what this turn needs: who's up and what they have, how hurt everyone is, a weak
## spot once it's known. The rest (the whole weakness chart, roles, SP, hooks, what the marks mean) is one
## tap away, on INFO. `run()` plays the fight to the end and returns true if the crew won.
## With `auto` on, the autoplayer picks every action (the end-to-end check, and a demo mode).

signal chosen(action: Dictionary)

const D = preload("res://campaign/data.gd")
const UI = preload("res://campaign/ui.gd")
const Core = preload("res://campaign/battle_core.gd")
const Auto = preload("res://campaign/autoplayer.gd")
const Arena = preload("res://campaign/arena.gd")
const Filigree = preload("res://campaign/filigree.gd")
const Foe = preload("res://campaign/foe.gd")

var core: Core
var arena: Arena
var game: Node                 # campaign.gd, for sound
var auto := false
var keys := {}                 # unit index -> arena key
var blows := {}                # unit index -> how many each enemy has thrown, so that they alternate
var trim := Filigree.new()     # gold scrollwork in the corners
var top := Control.new()       # enemy chips
var cards := Control.new()     # party cards
var menu := Control.new()      # commands
var over := Control.new()      # target buttons, cut-ins, banners
var under_top := 0.0           # how far down the words along the top reach
var intel: Label               # the warning about a big move, under the enemies' bars
var menu_mode := "main"
var pending := {}              # a Baton Pass awaiting Dashboard confirmation
var dashboard_large_text := false
var legend := false            # the first arc: INFO is gold, so a new player finds it
var show_menus := false        # autoplay still draws the command menu for a moment (screenshots)
var between := Callable()      # awaited before every turn: a story beat in the middle of a fight (the prologue)
var coach := Callable()        # what to tell the player on this turn when the first fight's own tips have nothing to say
var bench_seen := true        # false: the one on the Harness isn't in the room (the prologue: Draper is outside)
var pick_no := 0               # which _pick_target call is the latest
var picking := []              # [action, kind] while waiting for a target, so a turned phone redraws it
var whole_cards := false       # every fox's numbers show (choosing who to heal), not only the one who's up

## Sideways the crew stand in a column down the left: a face and a health bar each, and the one whose turn
## it is opens out to COL_W with their name and numbers. The enemies' bars are along the top, the commands
## on the right, and the middle of the screen is the fight.
const COL_W := 236.0
const COL_TOP := 84.0
const COMMAND_W := 236.0
const SIGN_W := 22.0           # the warning's sign, before its words
const TILE_W := 84.0
const STRIP_W := 290.0         # the widest one enemy's bar gets, sideways
const STRIP_H := 50.0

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

## Does crew card `k` show its name and numbers, or only a face and a health bar?
func open_card(k: int) -> bool:
	return whole_cards or not wide() or (core.phase == "input" and core.front[k] == core.cur)

## Where crew card `k` sits: a row along the bottom upright, a column down the left sideways.
func card_rect(k: int) -> Rect2:
	if not wide():
		var w := (W() - 16) / 4.0
		return Rect2(8 + k * w, H() - 132, w, 124)
	var h := (H() - COL_TOP - 12.0) / 4.0
	return Rect2(8, COL_TOP + k * h, COL_W if open_card(k) else TILE_W, h - 6)

## Where the enemies' bars are, all of them together.
func strip_rect(foes: int) -> Rect2:
	if not wide():
		return Rect2(8, 12, W() - 88, STRIP_H + 20)      # INFO is in the corner
	var w := minf(W() - 2.0 * (TILE_W + 16.0), STRIP_W * foes)
	return Rect2((W() - w) / 2.0, 8, w, STRIP_H)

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
		arena.stand_ready(id)
		keys[i] = id
		f += 1
	if core.bench >= 0:
		var id: String = core.units[core.bench].id
		keys[core.bench] = id
		arena.add_fox(id, Arena.BENCH_SPOT, atan2(Arena.FIGHT.x - Arena.BENCH_SPOT.x, Arena.FIGHT.z - Arena.BENCH_SPOT.z))
		arena.actors[id].root.visible = bench_seen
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
		if between.is_valid():
			await between.call()
			if core.events.size() > seen:      # somebody left, or came back
				var news: Array = core.events.slice(seen)
				seen = core.events.size()
				await _present(news)
				continue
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
						_show_menu("info")
						await _wait(0.2)
						await game.screen_ready("battle:info")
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
				whole_cards = false
				UI.clear(menu)
				UI.clear(over)
				_draw_top()      # back up for the hit
				_draw_cards()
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
	top.show()
	var foes := core.alive(1)
	var all := strip_rect(maxi(1, foes.size()))
	trim.fit(size, wide(), Rect2(8, H() - 132, W() - 16, 124) if not wide() else all)
	var w := all.size.x / maxf(1, foes.size())
	for k in foes.size():
		var i: int = foes[k]
		var u: Dictionary = core.units[i]
		var x := all.position.x + k * w
		var y := all.position.y
		var room := w - 28.0
		UI.panel(top, Rect2(x + 3, y, w - 6, all.size.y), Color(0.07, 0.05, 0.09, 0.8), -0.12)
		# One thing worth saying about it: that it's down, or else the weak spot, once somebody has found it.
		var say := "DOWN" if u.down else _weak_words(u)
		var ink: Color = UI.GOLD if u.down else Color("#ff8a78")
		var say_w := 0.0
		if say != "":
			say_w = UI.BODY.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 2.0
			if wide():
				UI.label(top, say, Vector2(x + w - 16 - say_w, y + 8), 15, ink)
			else:
				UI.label(top, say, Vector2(x + 14, y + 46), 15, ink, UI.BODY, room)
		var px := 18
		var name_room := room - (say_w + 8.0 if wide() else 0.0)
		while px > 13 and UI.SLANT.get_string_size(u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > name_room:
			px -= 1
		UI.label(top, u.name, Vector2(x + 14, y + 5), px, UI.CREAM, UI.SLANT)
		var bar_w := room
		if core.base.get("wall", 0) >= 1:      # the Review Wall in the studio buys the number
			var n := "%d" % u.hp
			var nw := UI.MONO.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			UI.label(top, n, Vector2(x + w - 16 - nw, y + 28), 14, UI.CREAM, UI.MONO)
			bar_w -= nw + 8.0
		UI.bar(top, Rect2(x + 14, y + 33, bar_w, 9), float(u.hp) / u.mhp, UI.RED)
	var below := _draw_warning(all.end.y)
	under_top = below - 6.0 if intel != null else all.end.y
	if core.dashboard_baton:
		var progress := "COMMITS PUSHED %d/%d" % [mini(core.stats.batons, Core.DASHBOARD_BATON_LIMIT), Core.DASHBOARD_BATON_LIMIT]
		var px := 22 if dashboard_large_text else 18
		var long := UI.BODY.get_string_size(progress, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		UI.panel(top, Rect2((W() - long) / 2.0 - 16.0, below - 3.0, long + 32.0, px + 14.0), UI.INK, -0.1)
		under_top = below + px + 11.0
		UI.label(top, progress, Vector2(12, below), px, UI.GOLD, UI.BODY, W() - 24, HORIZONTAL_ALIGNMENT_CENTER)

## A big move on its way: the words on a red plate under the enemies' bars, since it's the one line here that a player has
## to act on. Sideways it stays right of the crew's column, whoever's card is open, and left of the commands when One More
## stacks them this high. One line if it fits, or else two or more, and never under 18. Returns where the next line can go.
func _draw_warning(from: float) -> float:
	var words := _warning()
	intel = null
	if words == "":
		return from + 14.0
	var left := COL_W + 16.0 if wide() else 12.0
	var right := W() - 12.0
	if wide() and _has_menu():
		right = menu_rect().position.x - 8.0
	if wide() and core.extra and core.phase == "input" and menu_mode == "main":      # One More's own commands reach up here
		right = minf(right, W() - 12.0 - COMMAND_W - 8.0)
	var room := right - left - 28.0 - SIGN_W
	var px := 21
	while px > 18 and wide() and _lines(words, px, room) > 1:
		px -= 1
	if _lines(words, px, room) > 1:          # what's coming on one line, what to do about it on the next
		px = 18 if wide() else 21
		words = words.replace(". ", ".\n")
	while px > 18 and _lines(words, px, room) > 2:
		px -= 1
	if _lines(words, px, room) > 2:
		words = words.replace("winding up ", "winding up\n")
	var need := UI.BODY.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, room, px)
	var long := need.x + 28.0 + SIGN_W
	var plate := Rect2(clampf((W() - long) / 2.0, left, right - long), from + (4.0 if wide() else 8.0), long, need.y + 8.0)
	UI.panel(top, plate, Color(UI.RED.darkened(0.45), 0.96), -0.1, UI.GOLD)
	# A "!" and not the warning triangle: none of the fonts that slant or read well has one, and a browser has no other
	# to borrow it from, so it drew an empty box there (Vig, Dec 30).
	UI.label(top, "!", Vector2(plate.position.x + 14.0, plate.get_center().y - UI.SLANT.get_height(30) / 2.0), 30, UI.GOLD, UI.SLANT)
	intel = UI.label(top, words, plate.position + Vector2(13.0 + SIGN_W, 3), px, UI.CREAM, UI.BODY, need.x + 2.0, HORIZONTAL_ALIGNMENT_CENTER)
	return plate.end.y + 6.0

func _lines(words: String, px: int, room: float) -> int:
	return roundi(UI.BODY.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, room, px).y / UI.BODY.get_height(px))

func _hide_top() -> void:
	top.hide()
	trim.fit(size, wide(), Rect2() if wide() else Rect2(8, H() - 132, W() - 16, 124))

## "Weak: Break", for the weak spots the crew has found on this enemy; nothing until there is one.
func _weak_words(u: Dictionary) -> String:
	var out := []
	for t in D.TYPES:
		if _mark(u, t) == "weak":
			out.append(D.TYPE_NAMES[t])
	return "" if out.is_empty() else "Weak: " + ", ".join(out)

## What the crew knows about hitting this enemy with a type: "weak", "resist", "null", "absorb", "" for
## nothing special, "?" if nobody has tried it.
func _mark(u: Dictionary, type: String) -> String:
	return u.aff.get(type, "") if core.known.has(u.id) and core.known[u.id].has(type) else "?"

func _warning() -> String:
	for i in core.alive(1):
		var u: Dictionary = core.units[i]
		if u.charging != "":
			return "%s is winding up %s. Guard, or knock it down first." % [u.name, D.SKILL[u.charging].name] if core.harness_live() else "Something big is coming."
	return ""

# ---------------------------------------------------------------- the bottom: the crew

func _draw_cards() -> void:
	UI.clear(cards)
	for i in core.front:                    # what the red bar says shows on him too
		arena.spent(keys.get(i, ""), not core.units[i].ko and core.units[i].hp <= core.units[i].mhp * 0.3)
	if wide():
		for k in core.front.size():
			_draw_tile(k)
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
		if u.get("away", false):
			UI.label(cards, "OFFLINE", Vector2(x + 2, y + 46), 22, UI.CYAN, UI.SLANT, w - 4, HORIZONTAL_ALIGNMENT_CENTER)
		elif u.ko:
			UI.label(cards, "OUT", Vector2(x + 10, y + 40), 34, UI.RED, UI.SLANT, w - 20, HORIZONTAL_ALIGNMENT_CENTER)
		elif u.down:
			UI.label(cards, "DOWN", Vector2(x + 10, y + 40), 28, UI.GOLD, UI.SLANT, w - 20, HORIZONTAL_ALIGNMENT_CENTER)

## Sideways: a face and a health bar, and for whoever is up (or all four, when choosing who to heal) the
## name, HP and SP beside it.
func _draw_tile(k: int) -> void:
	var u: Dictionary = core.units[core.front[k]]
	var r := card_rect(k)
	var on: bool = core.front[k] == core.cur and core.phase == "input"
	var x := r.position.x
	var y := r.position.y
	UI.panel(cards, r, Color(0.32, 0.22, 0.1, 0.94) if on else Color(0.07, 0.05, 0.09, 0.72), 0.0, UI.GOLD if on else Color(0, 0, 0, 0))
	var face := minf(TILE_W - 16.0, r.size.y - 26.0)
	UI.portrait(cards, u.id, Rect2(x + (TILE_W - face) / 2.0, y + 7, face, face))
	var frac: float = float(u.hp) / u.mhp
	var ink: Color = UI.GREEN if frac > 0.3 else UI.RED
	if not open_card(k):
		UI.bar(cards, Rect2(x + 8, y + r.size.y - 15, TILE_W - 16, 9), frac, ink)
	else:
		var tx := x + TILE_W
		var bw := r.size.x - TILE_W - 12.0
		UI.label(cards, u.name, Vector2(tx, y + 4), 21, UI.CREAM, UI.SLANT, bw)
		for row in [["HP", u.hp, frac, ink, 34.0], ["SP", u.sp, float(u.sp) / maxf(1, u.msp), Color("#5fb3ff"), 60.0]]:
			UI.label(cards, "%s %d" % [row[0], row[1]], Vector2(tx, y + row[4]), 15, UI.CREAM, UI.MONO)
			UI.bar(cards, Rect2(tx + 66, y + row[4] + 6, bw - 66, 8), row[2], row[3])
	if u.ko or u.down:
		var away: bool = u.get("away", false)
		var word := "OFFLINE" if away else "OUT" if u.ko else "DOWN"
		UI.label(cards, word, Vector2(x, y + face * 0.5 - 8), 13 if away else 24, UI.CYAN if away else UI.RED if u.ko else UI.GOLD, UI.SLANT, TILE_W, HORIZONTAL_ALIGNMENT_CENTER)

# ---------------------------------------------------------------- commands

func _show_menu(mode: String) -> void:
	menu_mode = mode
	whole_cards = false
	UI.clear(menu)
	UI.clear(over)
	_draw_cards()
	_draw_top()
	if mode == "info":
		_info()
		return
	if mode == "dashboard_confirm":
		_dashboard_baton_confirm()
		return
	var u: Dictionary = core.units[core.cur]
	arena.select(keys[core.cur], true, D.FOX[u.id].color)
	arena.shot_turn(keys[core.cur])
	arena.hem_in(arena.actors[keys[core.cur]].home)
	var acts := core.legal()
	match mode:
		"main":
			var rows := []
			if _has(acts, "all_out"):
				rows.append(["SHIP IT!", UI.RED, func(): chosen.emit({"kind": "all_out"})])
			if _has(acts, "baton"):
				rows.append(["PUSH COMMIT", UI.CYAN, func(): _show_menu("baton")])
			rows.append(["ATTACK", UI.CREAM, func(): _pick_target({"kind": "attack"}, "one")])
			rows.append(["SKILL", UI.GOLD, func(): _show_menu("skill")])
			# The quieter ones, half the size, two to a row under the big ones. Always the same four in the same four
			# places, switched off when there's no use for them: ATTACK and SKILL stand on these, and a row that came and
			# went moved them under the thumb (Vig, Dec 23).
			var side := [["DUAL", _has(acts, "dual"), func(): _show_menu("dual")],
				["SCAN", _has(acts, "scan"), func(): _pick_target({"kind": "scan"}, "one")],
				["ITEM", _has(acts, "item"), func(): _show_menu("item")],
				["GUARD", true, func(): chosen.emit({"kind": "guard"})]]
			var lines: int = rows.size() + 2
			_info_button()
			_menu_button()
			_tip()
			const BW := COMMAND_W
			var x0 := W() - 8.0 - BW
			var y0 := (H() - 8.0 if wide() else H() - 146.0) - lines * 70.0 + 6.0
			if core.extra:
				# Six rows sideways leave a gap of 20 under the enemies' bars.
				var tight := wide() and y0 - 36.0 < strip_rect(3).end.y
				UI.label(menu, "RERUN", Vector2(x0, y0 - (20.0 if tight else 36.0)), 15 if tight else 24, UI.GOLD, UI.SLANT, BW, HORIZONTAL_ALIGNMENT_CENTER)
			for k in rows.size():
				var r: Array = rows[k]
				var b := UI.button(menu, r[0], Rect2(x0, y0 + k * 70, BW, 64), r[1], 26)
				b.pressed.connect(r[2])
				UI.slide_in(b, Vector2(260, 0), 0.22, k * 0.035)
			for k in side.size():
				var at := Vector2(x0 + (k % 2) * (BW + 8.0) / 2.0, y0 + (rows.size() + k / 2) * 70)
				var b := UI.button(menu, side[k][0], Rect2(at, Vector2((BW - 8.0) / 2.0, 64)), QUIET, 20, -0.18, side[k][1])
				b.pressed.connect(side[k][2])
				UI.slide_in(b, Vector2(260, 0), 0.22, (rows.size() + k / 2) * 0.035)
		"skill", "item", "dual", "baton":
			var rows := []
			match mode:
				"skill":
					for s in u.skills:
						var sk: Dictionary = D.SKILL[s]
						var ok: bool = sk.sp <= u.sp
						var c: Color = D.TYPE_COLORS.get(sk.get("type", "none"), UI.GREEN) if sk.kind == "attack" else UI.GREEN
						var txt := "%s  ·  %s  ·  %d SP" % [sk.name, D.TYPE_NAMES.get(sk.get("type", "none"), "Support") if sk.kind == "attack" else "Support", sk.sp]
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
							rows.append([push_to(to) + ("  (swap in)" if swap else ""), UI.CYAN, true,
								"Takes the rerun, hits %d%% harder.%s" % [int((D.BATON_BOOST[mini(core.chain.size(), 3)] - 1.0) * 100), " Swaps into %s's role." % u.name if swap else ""],
								func(): _pick_baton(a)])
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

## The button that hands a rerun over says who gets it (Duff, Dec 30: PUSH COMMIT, "PUSH TO VIG").
static func push_to(u: Dictionary) -> String:
	return "PUSH TO " + u.name.to_upper()

## The size, `px` at most, at which these words show whole on a button this wide.
static func _fit(words: String, px: int, width: float) -> int:
	while px > 14 and UI.SLANT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width - 34.0:
		px -= 1
	return px

func _pick_baton(action: Dictionary) -> void:
	if not core.can_baton(action.to):
		return
	if core.dashboard_baton and core.stats.batons == Core.DASHBOARD_BATON_LIMIT - 1:
		pending = action
		_show_menu("dashboard_confirm")
	else:
		chosen.emit(action)

func _dashboard_baton_confirm() -> void:
	var width := minf(480.0, W() - 32.0)
	var rect := Rect2((W() - width) / 2.0, (H() - 208.0) / 2.0, width, 208)
	var panel := UI.panel(menu, rect, Color(0.07, 0.05, 0.09, 0.98), 0.0, UI.GOLD)
	var px := 28 if dashboard_large_text else 23
	UI.label(panel, "SECOND PUSH COMMIT", Vector2(20, 10), px, UI.GOLD, UI.SLANT, width - 40, HORIZONTAL_ALIGNMENT_CENTER)
	var warning := "The next enemy to act gets DEF Up for %d of its turns." % Core.DASHBOARD_DEF_TURNS
	UI.label(panel, warning, Vector2(20, 54), px, UI.CREAM, UI.BODY, width - 40, HORIZONTAL_ALIGNMENT_CENTER)
	var back_width := 140.0          # the other one says whose it is, whole
	var push := push_to(core.units[pending.to])
	var back := UI.button(panel, "BACK", Rect2(20, 130, back_width, 66), QUIET, px, 0.0)
	var confirm := UI.button(panel, push, Rect2(32 + back_width, 130, width - 52 - back_width, 66), UI.CYAN, _fit(push, px, width - 52 - back_width), 0.0)
	back.pressed.connect(func():
		pending = {}
		_show_menu("baton"))
	confirm.pressed.connect(func():
		var action := pending
		pending = {}
		if not action.is_empty() and core.can_baton(action.to):
			chosen.emit(action))

const QUIET := Color(0.25, 0.2, 0.31, 0.95)      # the commands you need less often

func _info_button() -> void:
	var b := UI.button(menu, "INFO", Rect2(8, 12, 76, 64) if wide() else Rect2(W() - 76, 14, 68, 64), UI.GOLD if legend else QUIET, 18, 0.0)
	b.pressed.connect(func(): _show_menu("info"))

## The way to the settings and out, for a game that has one to open from a fight (the prologue: episode/bout.gd).
func _has_menu() -> bool:
	return game != null and game.has_method("open_menu")

## Across from INFO sideways, in the corner the enemies' bars leave free; upright under it, below the warning.
func menu_rect() -> Rect2:
	return Rect2(W() - 80, 12, 72, 64) if wide() else Rect2(W() - 76, maxf(84.0, under_top + 10.0), 68, 64)

func _menu_button() -> void:
	if not _has_menu():
		return
	var b := UI.button(menu, "MENU", menu_rect(), QUIET, 18, 0.0)
	b.pressed.connect(func(): game.open_menu())

## Everything that isn't needed this second: what the crew knows about each enemy, how the four are doing,
## and what the one on the Harness and the hooks do.
func _info() -> void:
	_hide_top()
	UI.clear(cards)
	var box := Rect2(40, 12, W() - 80, H() - 24) if wide() else Rect2(8, 12, W() - 16, H() - 24)
	UI.panel(menu, box, Color(0.06, 0.05, 0.08, 0.94), 0.0, Color(UI.GOLD, 0.5))
	var x := box.position.x + 18.0
	var y := box.position.y + 12.0
	var pw := box.size.x - 36.0
	var foes := core.alive(1)
	var first := pw * (0.26 if wide() else 0.3)
	var cw := (pw - first) / D.TYPES.size()
	UI.label(menu, "Them", Vector2(x, y), 22, UI.GOLD, UI.SLANT)
	for k in D.TYPES.size():
		UI.label(menu, D.TYPE_NAMES[D.TYPES[k]], Vector2(x + first + k * cw, y + 4), 17, D.TYPE_COLORS[D.TYPES[k]], UI.BODY, cw, HORIZONTAL_ALIGNMENT_CENTER)
	y += 32.0
	for i in foes:
		var u: Dictionary = core.units[i]
		UI.label(menu, u.name, Vector2(x, y), 17 if wide() else 15, UI.CREAM, UI.BODY)
		for k in D.TYPES.size():
			var m := _mark(u, D.TYPES[k])
			UI.label(menu, {"weak": "weak", "resist": "resists", "null": "blocks", "absorb": "drains", "": "normal", "?": "?"}[m], Vector2(x + first + k * cw, y), 17 if wide() else 15,
				Color("#ff8a78") if m == "weak" else UI.CREAM if m in ["resist", "null", "absorb"] else UI.DIM, UI.BODY, cw, HORIZONTAL_ALIGNMENT_CENTER)
		y += 25.0
	y += 4.0
	y += _para("Hit a weak spot and it falls over, so you get a rerun: you go again. ? = nobody has tried that on it yet.", Vector2(x, y), pw, UI.DIM)
	y += 12.0
	var half := pw * 0.5 if wide() else pw
	UI.label(menu, "Us", Vector2(x, y), 22, UI.GOLD, UI.SLANT)
	var yy := y + 32.0
	for i in core.front:
		var u: Dictionary = core.units[i]
		UI.label(menu, u.name, Vector2(x, yy), 17, UI.CREAM)
		UI.label(menu, D.ROLE[u.role].name, Vector2(x + 74, yy), 17, D.ROLE[u.role].color)
		UI.label(menu, "HP %d/%d  SP %d" % [u.hp, u.mhp, u.sp], Vector2(x + 200, yy), 15, UI.CREAM, UI.MONO)
		yy += 25.0
	var hx := x + half + 14.0 if wide() else x
	var hy := y if wide() else yy + 10.0
	var hw := half - 14.0 if wide() else pw
	UI.label(menu, "Behind the crew", Vector2(hx, hy), 22, UI.GOLD, UI.SLANT)
	hy += 32.0
	if core.bench >= 0:
		hy += _para("%s, on the Harness. %s" % [core.units[core.bench].name, D.ROLE.harness.text] if core.harness_live() else core.units[core.bench].name + " is out.", Vector2(hx, hy), hw, UI.CREAM) + 6.0
	var on := []
	for h in core.hooks:
		if core.hooks[h]:
			on.append(h)
			hy += _para("%s: %s" % [D.HOOKS[h].name, D.HOOKS[h].text], Vector2(hx, hy), hw, UI.CYAN) + 4.0
	if on.is_empty():
		_para("No hooks yet. The crew finds them on the way.", Vector2(hx, hy), hw, UI.DIM)
	var back := UI.button(menu, "BACK", Rect2(box.end - Vector2(176, 76), Vector2(160, 64)), UI.CREAM, 24)
	back.pressed.connect(func(): _show_menu("main"))

## A wrapped line of words; returns how tall it is.
func _para(words: String, at: Vector2, w: float, color: Color) -> float:
	UI.label(menu, words, at, 16, color, UI.BODY, w)
	var tall: float = UI.BODY.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w, 16).y
	return tall + 3.0 * roundf(tall / UI.BODY.get_height(16))

## The first fight explains each idea the first time it can be used, and why it works (Duff, Dec 22: players
## need "why you're doing it"): the weak spot, then handing over the extra go, then SHIP IT. One at a time,
## on the turn of a fox who can act on it, and gone for good once the crew has shipped one.
const WHY_WEAK := {"tick": "A Ticket Tick is paperwork, and paperwork hates a stamp.",
	"flaky": "A Flaky Test falls apart the moment you really test it."}

func _tip_words() -> String:
	var a: Dictionary = core.teach_step()
	if a.is_empty():
		return coach.call() if coach.is_valid() else ""
	if a.kind == "all_out":
		return "Tap SHIP IT! Everyone piles on. Anyone with HP left gets back up."
	var foe: Dictionary = core.units[a.target]
	if a.get("ready", false):
		return "%s is set up: the next hit is sure to knock it over. Tap ATTACK, then %s." % [foe.name, foe.name]
	var again := "It's down, so you get a rerun. " if core.extra else ""
	if a.kind == "baton":
		var to: String = core.units[a.to].name
		if a.get("set_up", false):
			return again + "Nobody up front has what %s hates, but %s can set it up. Tap PUSH COMMIT, then %s, to hand over your rerun." % [foe.name, to, push_to(core.units[a.to])]
		return again + "%s doesn't mind anything you've got. %s has something it hates. Tap PUSH COMMIT, then %s, to hand over your rerun." % [foe.name, to, push_to(core.units[a.to])]
	var sk: Dictionary = D.SKILL[a.skill]
	if a.get("set_up", false):
		return again + "Nobody up front has what %s hates, so set it up. Tap SKILL, then %s: the next hit on it is sure to knock it over." % [foe.name, sk.name]
	return "%s Tap SKILL, then %s. It falls over, so you get a rerun: you go again." % [
		WHY_WEAK.get(foe.id, "%s can't stand %s moves." % [foe.name, D.TYPE_NAMES[sk.type]]), sk.name]

func _tip() -> void:
	var words := _tip_words()
	if words == "":
		return
	var px := 18
	var r: Rect2
	if wide():      # between the crew column and the commands, along the bottom
		var room := W() - COL_W - 22.0 - 258.0
		r = Rect2(COL_W + 22.0, 0, room, 0)
	else:           # beside the commands
		px = 20
		r = Rect2(12, 0, W() - 280.0, 0)
	var tall: float = UI.BODY.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, px).y
	r.size.y = tall + 3.0 * roundf(tall / UI.BODY.get_height(px)) + 18.0      # a Label adds 3 px between lines
	var foot := H() - 8.0 if wide() else H() - 146.0
	r.position.y = foot - r.size.y
	var p := UI.panel(menu, r, Color(0.07, 0.05, 0.09, 0.93), 0.0, UI.GOLD)
	p.set_meta("tip", true)
	UI.label(p, words, Vector2(12, 8), px, UI.CREAM, UI.BODY, r.size.x - 24)
	UI.pop_in(p, 0.2, 0.25)

## Sideways: the skill (item, dual, baton) list stands on the right where the commands were, only as big as it
## needs, in two columns when one is too tall, with BACK under it.
const LIST_W := 420.0
func _list_wide(rows: Array) -> void:
	var foot := H() - 8.0 - 74.0                 # over BACK
	var per := maxi(1, floori((foot - maxf(72.0, under_top + 10.0)) / 72.0 + 0.05))      # clear of the words along the top
	var cols := maxi(1, ceili(rows.size() / float(per)))
	var per_col := ceili(rows.size() / float(cols))
	var room := W() - (COL_W + 20.0) - 8.0 - 20.0 - (cols - 1) * 10.0
	var cw := minf(LIST_W, room / cols)
	var pw := cols * cw + (cols - 1) * 10.0 + 20.0
	var px := W() - 8.0 - pw
	var top_y := foot - per_col * 72.0
	UI.panel(menu, Rect2(px, top_y - 8, pw, H() - top_y), Color(0.06, 0.05, 0.08, 0.82))
	for k in rows.size():
		var r: Array = rows[k]
		var b := _row(r, Rect2(px + 10.0 + (k / per_col) * (cw + 10.0), top_y + (k % per_col) * 72.0, cw, 64))
		UI.slide_in(b, Vector2(0, 30), 0.2, k * 0.03)
	var back := UI.button(menu, "BACK", Rect2(W() - 180, H() - 76, 160, 64), QUIET, 22)
	back.pressed.connect(func(): _show_menu("main"))

## One choice in a list: its name, and what it does on a line of its own under the name, both on the button.
## (Under the button, the words ran into the next one.) `r` is [name, colour, usable, what it does, on tap].
func _row(r: Array, rect: Rect2) -> Button:
	var big := 22
	while big > 14 and UI.SLANT.get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > rect.size.x - 32.0:
		big -= 1
	var b := UI.button(menu, r[0], rect, r[1], big, -0.1, r[2])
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
	whole_cards = kind != "one"      # who needs it most is a question of numbers
	_draw_cards()
	if kind == "one":
		_hide_top()      # each enemy's name and health are on its own button instead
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
	var back := UI.button(over, "BACK", Rect2(W() - 180, H() - 214, 160, 60) if not wide() else Rect2(W() - 180, H() - 76, 160, 64), QUIET, 22)
	back.pressed.connect(func():
		picking = []
		_show_menu("main"))
	if kind == "one":
		arena.shot_targets(0.35)
		# The buttons go where the enemies are once the camera is still, however slow the frames are.
		pick_no += 1
		var mine := pick_no
		while is_inside_tree() and arena.cam_tween != null and arena.cam_tween.is_valid() and arena.cam_tween.is_running():
			await get_tree().process_frame
		if not is_inside_tree():
			return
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
		var hint := _hint(a, i) if u.side == 1 else ""      # a fox's card already says who it is
		# The whole name shows: "Orphan Commit" and "Rubberstamp" lost their ends at the full size.
		var font_size := 22
		while font_size > 14 and UI.SLANT.get_multiline_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > r.size.x - 30.0:
			font_size -= 1
		var b := UI.button(over, hint, r, Color(0.07, 0.05, 0.09, 0.42) if u.side == 1 else Color(0.56, 0.89, 0.7, 0.22), font_size, 0.0)
		b.set_meta("label", u.name)
		if u.side == 0:      # over his card, which says who he is and how he's doing: a ring and a tint, never a plate
			for state in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(state, _ring(state == "pressed"))
		if u.side == 1:
			UI.bar(b, Rect2(14, r.size.y - 18, r.size.x - 28, 8), float(u.hp) / u.mhp, UI.RED)
		b.add_theme_color_override("font_color", UI.CREAM)
		b.add_theme_color_override("font_outline_color", UI.INK)      # a pale enemy or a lamp can be right behind it
		b.add_theme_constant_override("outline_size", 7)
		b.pressed.connect(func():
			a["target"] = i
			chosen.emit(a))
		UI.pop_in(b, 0.2)

static func _ring(held: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.56, 0.89, 0.7, 0.4 if held else 0.14)
	s.border_color = UI.GOLD
	s.set_border_width_all(4)
	s.set_corner_radius_all(6)
	return s

## What the crew knows this move will do to target `i`: "WEAK!", "resists", "untested".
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
			best = "untested" if best == "" else best
			continue
		var aff: String = u.aff.get(t, "")
		if aff == "weak":
			return "WEAK!\n" + u.name
		best = {"resist": "resists", "null": "blocks", "absorb": "DRAINS", "": "normal"}[aff] if best in ["", "untested"] else best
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
				arena.open_up(who)                # his guard was up until now
				if core.units[e.who].side == 1:
					arena.select(who, true, UI.RED)
					arena.hem_in(null, who)
					arena.shot_foe(who, 0.4)
					await _wait(0.35)
			"buff":
				_result(e)
			"stand":
				arena.stand_up(keys[e.who])
				_float_text(core.units[e.who].name + " gets up", UI.DIM)
				await _wait(0.5)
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
				await _land(e.who, hits, "melee", UI.GOLD, e.partner, null, "smash" if hits.size() < 2 or not _on_many(e.who, hits) else "all")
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
				arena.gesture(keys[e.who], "call", "point")
				var seen := create_tween()
				seen.tween_interval(0.0 if arena.reduced else 0.4)
				seen.tween_callback(func(): if arena.actors.has(keys[e.dst]): arena.ring_burst(arena.actors[keys[e.dst]].root.position, Color("#c58cff"), 1.8))
				_banner("SCAN: " + core.units[e.dst].name, Color("#c58cff"))
				_draw_top()
				await _wait(0.6)
			"charge":
				_sfx("creak")
				_banner(core.units[e.who].name + " is winding up " + e.name + "!", UI.RED)
				arena.wind_up(keys[e.who])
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
				arena.cast(keys[e.who], UI.RED, "big")
				await _wait(0.7)
			"revive":
				arena.revive(keys[e.dst])
				_sfx("up")
				await _wait(0.4)
			"leave":
				arena.switch_off(keys[e.who], true)
				_draw_cards()
			"back":
				arena.switch_off(keys[e.who], false)
				arena.revive(keys[e.who])
				_sfx("up")
				_draw_cards()
				await _wait(0.6)
			"regen":
				pass
			"win":
				_sfx("win")
				arena.select("", false)
				arena.line_up(core.front.map(func(i): return keys[i]))
				if arena.reduced:
					for i in core.front:
						if not core.units[i].ko:
							arena.pose(keys[i], ["arms_up", "hero", "salute", "present"][i % 4], "happy")
				_banner("CLEAR!", UI.GOLD)
				await _wait(1.6)
			"lose":
				_sfx("lose")
				_banner("THE CREW IS DOWN", UI.RED)
				arena.gloat()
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
		if u.side == 0 and not auto:
			arena.shot_fox(who, 0.2)
		arena.guard(who)
		_float_text(u.name + " guards", UI.DIM)
		await _wait(0.55)
		return
	var action_banner: Panel
	if e.name != "Attack":
		action_banner = _banner(e.name, color)
	var style := "melee"
	if e.kind in ["heal", "buff", "item", "mark", "revive"] or (e.kind == "attack" and D.SKILL.get(e.get("skill", ""), {}).get("target", "") == "all"):
		style = "cast"
	if e.kind in ["debuff", "cut"] and u.side == 1:
		style = "cast"
	var move := move_of(e)
	if u.side == 0 and move not in KIND:
		style = "melee"
	elif u.side == 1:
		move = blow_of(e, style)
	await _land(e.who, hits, style, color, -1, action_banner, move)

const KIND := ["help", "call", "pour"]      # done from his own place, to nobody who minds
## Which of a fox's own moves shows this: his plain attack, a skill on one, a heavy one, one for the whole room, showing
## them something, handing something over, or help.
static func move_of(e: Dictionary) -> String:
	var s: Dictionary = D.SKILL.get(e.get("skill", ""), {})
	if e.kind in ["attack", "debuff"] and not s.is_empty() and e.skill != "poke":
		if s.get("target", "") == "all":
			return "all"
		return "smash" if s.get("pow", 0) >= 80 else "skill"
	return {"attack": "attack", "drain": "attack", "cut": "attack", "mark": "call", "item": "pour"}.get(e.kind, "help")

## Which of an enemy's own: one of its two blows, the big one it was winding up, shutting itself up tight, or showing off.
func blow_of(e: Dictionary, style: String) -> String:
	if style == "cast":
		if e.get("skill", "").begins_with("big_") or e.get("skill", "") == "close_loop":
			return "big"
		return "brace" if e.get("skill", "") == "e_guard" else "cast"
	var id: String = core.units[e.who].id
	blows[e.who] = blows.get(e.who, -1) + 1
	return Foe.Moves.blow(D.ENEMY[id].moves, e.get("skill", ""), blows[e.who]) if D.ENEMY.has(id) else "attack"

func _on_many(src: int, hits: Array) -> bool:
	var who := {}
	for h in hits:
		if h.t == "hit" and core.units[h.dst].side != core.units[src].side:
			who[h.dst] = true
	return who.size() > 1

## Plays a move's travel, then each of its results in time with the impact.
## A dual tech's `partner` comes at the same enemy from their own side.
func _land(src: int, hits: Array, style: String, color := UI.GOLD, partner := -1, action_banner: Panel = null, move := "attack") -> void:
	var who: String = keys[src]
	var ours: bool = core.units[src].side == 0
	var target := -1
	for h in hits:
		if h.has("dst") and core.units[h.dst].side != core.units[src].side:
			target = h.dst
			break
	var impact := 0.3
	if target >= 0:
		arena.face(who, arena.actors[keys[target]].home, 0.12)
		if ours:
			arena.hem_in(arena.actors[who].home)
	if not auto:
		if target < 0:
			if ours:
				arena.shot_fox(who, 0.25)
		elif ours and (move == "all" or _on_many(src, hits)):
			arena.shot_strike(who, "", 0.28, move)
		elif _on_many(src, hits) or (ours and move in KIND):      # he does it from his place, to one of them
			arena.shot_turn(who, 0.3)
		else:
			arena.shot_strike(who, keys[target], 0.28, move)
	arena.actors[who].trail_color = color
	if style == "melee" and target >= 0:
		_sfx("whoosh")
		if partner >= 0:      # the two of them land together
			arena.actors[keys[partner]].trail_color = color
			var mine: float = arena.hits_at(who, move)
			var theirs: float = arena.hits_at(keys[partner], move)
			arena.lunge(keys[partner], keys[target], "melee", move, maxf(0.0, mine - theirs))
			impact = arena.lunge(who, keys[target], "melee", move, maxf(0.0, theirs - mine))
		else:
			impact = arena.lunge(who, keys[target], "melee", move)
	else:
		_sfx("up" if hits.size() > 0 and hits[0].t in ["heal", "buff"] else "whoosh")
		impact = arena.cast(who, color, "cast" if ours else move, move if move in KIND else "help")
	await _wait(impact)
	if target < 0 and ours and not auto:
		arena.shot_turn(who, 0.45)      # and out again, to see who it reached
	if move == "all" and ours:
		arena.ring_burst(Arena.FIGHT, color, 3.2)
		arena.shake = maxf(arena.shake, 0.8)
	for h in hits:
		if h.t == "hit" and h.get("down", false) and is_instance_valid(action_banner):
			action_banner.hide()
		_result(h, who)
		await _wait(0.12 if hits.size() > 1 else 0.05)
	# Long enough to read the number, and for him to be back in his place.
	await _wait(maxf(0.5, minf(arena.busy_for(who) - 0.12, 1.0)))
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
				if core.units[h.dst].side == 0:
					arena.flinch(key, UI.DIM, false, by, true)
				else:
					arena.react(key, "shrug")
				arena.number(at, "BLOCK", UI.DIM, 56)
				_sfx("bad", 0.8)
				return
			arena.flinch(key, c, big, by, h.aff == "resist")
			arena.number(at, str(h.dmg), UI.CREAM if core.units[h.dst].side == 1 else UI.RED, 84 if big else 66)
			if h.aff == "weak":
				arena.number(at + Vector3(0, 0.45, 0), "WEAK!", Color("#ff5a4a"), 64)
			elif h.aff == "resist":
				arena.number(at + Vector3(0, 0.45, 0), "resist", UI.DIM, 44)
			if h.crit:
				arena.number(at + Vector3(0.3, 0.75, 0), "CRITICAL", UI.GOLD, 56)
			_sfx("boom" if big else "stamp", 1.1 if big else 1.0)
			arena.hit_stop(0.1 if big else 0.045)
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
			arena.react(keys[h.dst], "soak")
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
func _banner(text: String, color: Color) -> Panel:
	# As deep as its words: upright, "... is winding up ..." takes two lines.
	var deep := maxf(64.0, UI.SLANT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, W() - 20, 34).y + 24)
	var p := UI.panel(over, Rect2(-40, H() * (0.165 if not wide() else 0.205), W() + 80, deep), Color(color, 0.92), -0.25)
	var l := UI.label(p, text, Vector2(50, 6), 34, UI.INK if color.get_luminance() > 0.45 else UI.CREAM, UI.SLANT, W() - 20, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_constant_override("outline_size", 0)
	UI.slide_in(p, Vector2(-W(), 0), 0.22)
	var t := p.create_tween()
	t.tween_interval(0.9)
	if UI.still:
		t.tween_property(p, "modulate:a", 0.0, 0.2)
	else:
		t.tween_property(p, "position:x", W() + 40, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_callback(p.queue_free)
	return p

func _float_text(text: String, color: Color) -> void:
	var l := UI.label(over, text, Vector2(20, H() * 0.3), 26, color, UI.SLANT, W() - 40, HORIZONTAL_ALIGNMENT_CENTER)
	var t := l.create_tween()
	t.tween_property(l, "position:y", H() * (0.3 if UI.still else 0.27), 0.8)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	t.tween_callback(l.queue_free)

## RERUN: the fox's portrait slashes in from the side with the words.
func _one_more(e: Dictionary) -> void:
	var u: Dictionary = core.units[e.who]
	_sfx("good", 1.2)
	if u.side == 1:
		_banner(u.name + ": RERUN", UI.RED)
		await _wait(0.6)
		return
	var layer := Control.new()
	layer.size = size
	over.add_child(layer)
	var stripe := UI.panel(layer, Rect2(-60, H() * 0.24, W() + 120, H() * 0.2), Color(D.FOX[u.id].color, 0.95), -0.35)
	UI.portrait(stripe, u.id, Rect2(70, 10, H() * 0.2 - 20, H() * 0.2 - 20))
	var words := UI.label(stripe, "RERUN!", Vector2(H() * 0.2 + 40, H() * 0.05), 64, UI.CREAM, UI.SLANT)
	words.rotation = -0.08
	UI.slide_in(stripe, Vector2(W() + 200, 0), 0.2)
	await _wait(0.75 if not auto else 0.3)
	var t := layer.create_tween()
	t.tween_property(layer, "modulate:a", 0.0, 0.18)
	t.tween_callback(layer.queue_free)
	if e.all_down:
		_banner("All down! SHIP IT for team damage?", UI.RED)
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
	var said: String = "PUSH COMMIT" + ("  ·  SWAP IN" if e.swap else "")
	var words := UI.label(layer, said, Vector2(0, H() * 0.45), _fit(said, 46, W()), UI.CREAM, UI.SLANT, W(), HORIZONTAL_ALIGNMENT_CENTER)
	UI.pop_in(words, 0.2, 0.15)
	if e.swap:
		# The Harness and the passer trade places on the floor.
		arena.swap_places(keys[e.from], keys[e.to])
		arena.stand_ready(keys[e.from], false)
		arena.stand_ready(keys[e.to])
		arena.pose(keys[e.from], "present")
		arena.pose(keys[e.to], "hero", "smug")
	else:
		arena.gesture(keys[e.from], "pass", "present")
		arena.gesture(keys[e.to], "take", "hero", "smug")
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
	arena.gesture(keys[e.who], "call", "point", "angry")
	arena.gesture(keys[e.partner], "take", "point_up", "angry")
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
	# Only a win immediately following this pile-on belongs to it.
	var won: bool = j < ev.size() and ev[j].t == "win"
	_banner("SHIPPED" if won else "STILL IN IT!", UI.GOLD)
	await _wait(0.9)
	for i in core.alive(1):      # whoever is left gets up: the rules have him on his feet, and he lay there for the rest of the fight
		arena.stand_up(keys[i])
