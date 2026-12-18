extends SceneTree
## The battle rules one at a time: a weakness knocks down and gives One More; hitting a downed enemy
## doesn't; all down opens SHIP IT; Baton Pass boosts and the Harness pass swaps roles; only the
## Reviewer scans, free once a turn; dual techs need the bond rank; a cut hook stops working; the
## run keeps a Harness swap; studio days run out after three. Last line CAMPAIGN RULES PASS/FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Core = preload("res://campaign/battle_core.gd")

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func fresh_battle(foes: Array, bonds := {}) -> Core:
	var s := State.new(State.fresh("vig"))
	for id in D.FOXES:
		s.data.foxes[id].lv = 10
	var b := Core.new()
	var o := s.battle_opts(3)
	o.bonds = bonds if not bonds.is_empty() else s.bond_ranks()
	o.hooks = {"lint": true, "guard": true, "budget": true}
	b.setup(s.party(), foes, o)
	# Hand the turn to the first fox, whoever is fastest. Enemies are made tough enough that no
	# single hit here finishes them: these checks are about knockdowns, not kills.
	for i in b.alive(1):
		b.units[i].hp = 5000
		b.units[i].mhp = 5000
	while b.phase == "enemy":
		b.enemy_turn()
	return b

func fox_index(b: Core, id: String) -> int:
	for i in b.units.size():
		if b.units[i].side == 0 and b.units[i].id == id:
			return i
	return -1

func _init() -> void:
	# Weakness: Lint Gremlin is weak to Build. Claude's Hotfix Jab knocks it down: One More.
	var b := fresh_battle([["lint", 3], ["lint", 3]])
	var claude := fox_index(b, "claude")
	b.cur = claude
	b.phase = "input"
	var foe: int = b.alive(1)[0]
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": foe})
	check(b.units[foe].down, "a Build hit on a Build-weak enemy knocks it down")
	check(b.extra and b.cur == claude, "knocking a standing enemy down gives One More to the same fox")
	var legal_kinds := b.legal().map(func(a): return a.kind)
	check("baton" in legal_kinds, "One More in hand offers Baton Pass")
	check(not "all_out" in legal_kinds, "SHIP IT is not offered while an enemy still stands")
	# Hitting the downed one again: no One More.
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": foe})
	check(not b.extra or b.cur != claude, "hitting an enemy that's already down gives no One More")

	# All down: SHIP IT.
	b = fresh_battle([["lint", 3], ["lint", 3]])
	claude = fox_index(b, "claude")
	b.cur = claude
	b.phase = "input"
	var foes := b.alive(1)
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": foes[0]})
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": foes[1]})
	check(b.all_down() and b.extra, "two knockdowns in a row: every enemy is down and a One More is in hand")
	check("all_out" in b.legal().map(func(a): return a.kind), "every enemy down offers SHIP IT")
	var hp_before := 0
	for i in foes:
		hp_before += b.units[i].hp
	b.act({"kind": "all_out"})
	var hp_after := 0
	for i in foes:
		hp_after += b.units[i].hp
	check(hp_after < hp_before and b.stats.all_outs == 1, "SHIP IT hits every enemy")

	# Baton Pass to a front-line fox: boost; to the Harness: they swap roles.
	b = fresh_battle([["lint", 3], ["lint", 3], ["lint", 3]])
	claude = fox_index(b, "claude")
	var draper := fox_index(b, "draper")
	check(b.bench == draper and b.units[draper].role == "harness", "Draper starts on the Harness")
	b.cur = claude
	b.phase = "input"
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": b.alive(1)[0]})
	b.act({"kind": "baton", "to": draper})
	check(b.cur == draper and b.units[draper].role == "builder" and b.units[claude].role == "harness" and b.bench == claude,
		"a Baton Pass to the Harness swaps them in, in the passer's role")
	check(b.baton_boost() > 1.0, "the baton receiver hits harder")
	var s := State.new(State.fresh("vig"))
	b = s.new_battle([["lint", 2]], 5)
	claude = fox_index(b, "claude")
	draper = fox_index(b, "draper")
	b.units[claude].role = "harness"
	b.units[draper].role = "builder"
	var last: int = b.alive(1)[0]
	b.units[last].hp = 0
	b.units[last].ko = true
	s.finish_battle(b)
	check(s.data.roles.builder == "draper" and s.data.roles.harness == "claude", "a swap made in a fight stays after it")

	# Scan: only the Reviewer, free, once a turn.
	b = fresh_battle([["halluc", 5]])
	var torque := fox_index(b, "torque")
	b.cur = claude
	b.phase = "input"
	check(not "scan" in b.legal().map(func(a): return a.kind), "only the Reviewer can scan")
	b.cur = torque
	b.known.clear()
	var target: int = b.alive(1)[0]
	b.act({"kind": "scan", "target": target})
	check(b.cur == torque and b.phase == "input", "scanning doesn't end the turn")
	check(b.known.has("halluc") and b.known.halluc.size() == 5, "a scan shows every type")
	check(not "scan" in b.legal().map(func(a): return a.kind), "one free scan a turn")

	# Dual techs need the bond rank.
	var low := fresh_battle([["lint", 3]], {"claude|vig": 1})
	var vig := fox_index(low, "vig")
	low.cur = vig
	low.phase = "input"
	check(low.duals_ready(vig).is_empty(), "no dual tech below its bond rank")
	var high := fresh_battle([["lint", 3]], {"claude|vig": 2})
	vig = fox_index(high, "vig")
	high.cur = vig
	high.phase = "input"
	var ready := high.duals_ready(vig).map(func(d): return d.key)
	check("claude|vig" in ready, "Ship of Theseus unlocks at bond rank 2")

	# Hooks: the guard hook holds a fox at 1 HP once; cut, it doesn't.
	b = fresh_battle([["brute", 20]])
	vig = fox_index(b, "vig")
	b.units[vig].hp = 1
	b._strike(b.alive(1)[0], vig, 200, "none")
	check(b.units[vig].hp == 1 and not b.units[vig].ko, "the guard hook keeps a fox standing once")
	b.hooks.guard = false
	b._strike(b.alive(1)[0], vig, 200, "none")
	check(b.units[vig].ko, "with the guard hook cut, the fox goes down")

	# Studio days: three days of two slots, then the next arc.
	s = State.new(State.fresh("torque"))
	s.start_arc(0)
	s.start_days()
	var n := 0
	while not s.days_done() and n < 20:
		s.do_activity("review_session", {"a": "vig", "b": "blitzo"})
		n += 1
	check(n == D.DAYS_BETWEEN * D.SLOTS.size(), "three studio days are %d slots (got %d)" % [D.DAYS_BETWEEN * 2, n])
	check(s.bond_rank("vig", "blitzo") >= 2, "spending the days together raises a bond")
	var cash: int = s.data.cash
	s.do_activity("shop", {"buy": "coffee"})
	check(s.data.cash == cash - D.ITEM.coffee.price, "the supply run is free of time but not of budget")

	# Every lead can lead: the lead is on the front line at the start.
	for lead in D.FOXES:
		var r := State.fresh(lead)
		check(r.roles.harness != lead, "%s leads from the front line" % lead)

	# Expression portraits fall back to the neutral painting until a mood's file exists.
	var UI = load("res://campaign/ui.gd")
	for id in UI.PORTRAITS:
		for mood in ["", "calm"] + UI.MOODS:
			var tex: Texture2D = UI.portrait_texture(id, mood)
			var own := "res://portraits/%s_%s.png" % [id, mood]
			var want: Texture2D = load(own) if mood in UI.MOODS and ResourceLoader.exists(own) else UI.PORTRAITS[id]
			check(tex == want, "portrait %s %s shows %s" % [id, mood if mood != "" else "neutral", "its own painting" if want != UI.PORTRAITS[id] else "the neutral painting"])
	print("CAMPAIGN RULES PASS" if fails == 0 else "CAMPAIGN RULES FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
