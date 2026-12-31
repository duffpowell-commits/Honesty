extends RefCounted
## One fight, as rules only: no nodes, no drawing. The view (battle_view.gd) and the tests drive it
## the same way: read `phase` and `cur`, ask `legal()` what the current fox may do, call `act()`,
## and draw the events it returns. Enemies move with `enemy_turn()` when `phase == "enemy"`.
##
## The rules, in Persona's shape:
## - A hit on a weakness, or a critical hit, knocks the target down. Knocking down a target that was
##   standing gives the attacker ONE MORE action (RERUN on screen).
## - With One More in hand the fox may BATON PASS it (PUSH COMMIT on screen) to another fox on the front line (each pass in a
##   chain hits harder), or to the Harness, who swaps in and takes the passer's role and kit.
## - When every enemy is down and a fox has One More, the crew can SHIP IT: an all-out attack.
## - A downed unit spends its next turn getting up. Bosses go down only after `down_hits` weak hits.
## - The Reviewer scans for free once a turn. The Harness is off the line: it runs the hooks and
##   feeds the front line SP each round.

const D = preload("res://campaign/data.gd")

const DASHBOARD_BATON_LIMIT := 2
const DASHBOARD_DEF_TURNS: int = D.SKILL["e_guard"]["turns"]

var dashboard_baton := false
var dashboard_def_used := false

var units: Array = []          # Dictionaries; see _fox_unit / _enemy_unit
var front: Array = []          # unit indices on the player's front line, in role order
var bench := -1                # the Harness unit, or -1
var queue: Array = []          # who still acts this round
var cur := -1                  # unit whose turn it is
var phase := "input"           # input | enemy | won | lost
var round_no := 0
var extra := false             # cur has One More in hand
var chain: Array = []          # units that have had the baton in this chain
var scanned_turn := false
var enemy_bonus := false       # an enemy has already had its One More this turn
var hooks := {}                # hook -> live
var guard_used := false
var diff := "normal"
var rng := RandomNumberGenerator.new()
var base := {}                 # studio upgrades: room -> level
var known: Dictionary = {}     # enemy id -> {type: true}: what the player has learned (shared with the run)
var events: Array = []
var stats := {"weak_hits": 0, "downs": 0, "batons": 0, "all_outs": 0, "duals": 0, "scans": 0, "turns": 0, "fox_downs": 0}
var bonds := {}                # "a|b" -> rank (for dual techs)
var bench_stays := false       # the one on the Harness can't be swapped in (the prologue: he's outside the window)
var teach := false             # the very first fight: see _teach
var taught := false            # the crew has had a One More in it
var items := {}                # item -> count (shared with the run; the view writes it back)

## party: [{id, lv, hp, sp, role, mhp, msp, atk, def, agi, skills}] from the run (state.gd builds it),
## role "harness" for the bench. foes: [[enemy id, level], ...], or [id, level, {"hp": times, "atk": times, "acts": turns a round,
## "big": move}] for an enemy
## that isn't as tough as its table says, winds up a move of its own, or ("aff") minds other things (the prologue's).
func setup(party: Array, foes: Array, opts := {}) -> void:
	dashboard_baton = opts.get("dashboard_baton", false)
	diff = opts.get("difficulty", "normal")
	bench_stays = opts.get("bench_stays", false)
	rng.seed = opts.get("seed", 1)
	hooks = opts.get("hooks", {}).duplicate()
	base = opts.get("base", {})
	known = opts.get("known", {})
	bonds = opts.get("bonds", {})
	items = opts.get("items", {})
	for p in party:
		var u := _fox_unit(p)
		units.append(u)
		if p.role == "harness":
			bench = units.size() - 1
		else:
			front.append(units.size() - 1)
	for f in foes:
		units.append(_enemy_unit(f[0], f[1], f[2] if f.size() > 2 else {}))
		if dashboard_baton:
			var u: Dictionary = units.back()
			u.mhp = int(round(u.mhp * D.DASHBOARD_LINK.hp[diff]))
			u.hp = u.mhp
			u.down_hits = D.DASHBOARD_LINK.down_hits.get(u.id, u.down_hits)
	if bench < 0:
		for h in hooks:
			hooks[h] = false      # nobody is running the hooks
	_start_round()
	teach = opts.get("teach", false)
	if teach:
		_teach()
	elif opts.get("opening") == "enemies_first":
		# The room catches the crew off guard. Keep each side's order and turn count.
		queue = queue.filter(func(i): return units[i].side == 1) + queue.filter(func(i): return units[i].side == 0)
	elif opts.get("opening") == "crew_first":
		# The check buys one opening action; the rest of the round keeps initiative order.
		for i in queue.size():
			if units[queue[i]].side == 0:
				queue.push_front(queue.pop_at(i))
				break
	elif opts.get("ambush", false):
		# The party gets a free first turn: every enemy waits until the next round.
		queue = queue.filter(func(i): return units[i].side == 0)
	_next()

## The first fight of a run has one thing to show: hit a weakness, the enemy goes down, you get One More
## (Duff, Dec 21). So the crew acts before the enemies in its first round; a fox who can do it right away
## goes first, with that enemy's chart already read; and no enemy is finished off by the first weakness hit
## it takes (_strike), so there is a knock-down to see.
func _teach() -> void:
	queue = queue.filter(func(i): return units[i].side == 0)
	for i in queue:
		var m := teach_move(i)
		if not m.is_empty():
			queue.erase(i)
			queue.push_front(i)
			_reveal(m.target)
			return

## A skill the fox at `i` can use on one standing enemy it is weak to, or {}.
func teach_move(i: int) -> Dictionary:
	for s in units[i].skills:
		var sk: Dictionary = D.SKILL[s]
		if sk.kind != "attack" or sk.target != "one" or sk.sp > units[i].sp:
			continue
		for t in alive(1):
			if units[t].aff.get(sk.type, "") == "weak" and not units[t].down:
				return {"skill": s, "target": t}
	return {}

## What the first fight would have the current fox do next, as an action, or {}: hit what an enemy hates; pass One
## More to whoever can; SHIP IT with everyone down. When nobody the go can reach has it, set
## the enemy up instead: after Repro the next hit on it is a sure crit, and a crit knocks it over too.
func teach_step() -> Dictionary:
	if not teach or phase != "input" or stats.all_outs > 0:
		return {}
	if extra and all_down():
		return {"kind": "all_out"}
	var m := teach_move(cur)
	if not m.is_empty():
		return {"kind": "skill", "skill": m.skill, "target": m.target}
	var up := alive(1).filter(func(t): return not units[t].down)
	for t in up:
		if units[t].marked:
			return {"kind": "attack", "target": t, "ready": true}
	if up.is_empty() or not taught:
		return {}
	for i in front + [bench]:
		if can_baton(i) and not teach_move(i).is_empty():
			return {"kind": "baton", "to": i, "target": teach_move(i).target}
	if front.any(func(i): return not units[i].ko and not teach_move(i).is_empty()):
		return {}              # somebody up front has it: their turn comes
	var set_up := _mark_skill(cur)
	if set_up != "":
		return {"kind": "skill", "skill": set_up, "target": up[0], "set_up": true}
	for i in front:
		if can_baton(i) and _mark_skill(i) != "":
			return {"kind": "baton", "to": i, "target": up[0], "set_up": true}
	return {}

func _mark_skill(i: int) -> String:
	for s in units[i].skills:
		if D.SKILL[s].kind == "mark" and D.SKILL[s].sp <= units[i].sp:
			return s
	return ""

func _fox_unit(p: Dictionary) -> Dictionary:
	var f: Dictionary = D.FOX[p.id]
	var aff := {f.weak: "weak", f.resist: "resist"}
	return {"side": 0, "id": p.id, "name": f.name, "lv": p.lv, "hp": p.hp, "mhp": p.mhp, "sp": p.sp, "msp": p.msp,
		"atk": p.atk, "def": p.def, "agi": p.agi, "aff": aff, "role": p.role, "skills": p.skills, "kits": p.get("kits", {}),
		"down": false, "ko": p.hp <= 0, "buff": {}, "marked": false, "guard": false, "hits": 0, "down_hits": 1}

func _enemy_unit(id: String, lv: int, but := {}) -> Dictionary:
	var e: Dictionary = D.ENEMY[id]
	var g := 1.0 + lv * (D.BOSS_HP_K if e.get("boss", false) else D.MOB_HP_K)
	var hp := int(round(e.hp * g * D.DIFFICULTY[diff].enemy_hp * (D.VILLAIN_HP if e.get("villain", false) else (D.MID_HP if e.get("boss", false) else 1.0)) * but.get("hp", 1.0)))
	return {"side": 1, "id": id, "name": e.name, "lv": lv, "hp": hp, "mhp": hp, "sp": 0, "msp": 0,
		"atk": (e.atk + lv * 1.25) * but.get("atk", 1.0), "def": e.def + lv * 1.4, "agi": e.agi + lv * 1.1, "aff": but.get("aff", e.aff), "role": "",
		"skills": [], "moves": e.moves, "big": but.get("big", e.get("big", "")), "boss": e.get("boss", false), "villain": e.get("villain", false),
		"down": false, "ko": false, "buff": {}, "marked": false, "guard": false, "hits": 0, "down_hits": e.get("down_hits", 1),
		"charging": "", "charged_at": -9, "xp": e.xp, "cash": e.cash, "enraged": false,
		"acts": but.get("acts", 2 if e.get("boss", false) and not e.get("villain", false) else 1)}

# ---------------------------------------------------------------- reading

func alive(side: int) -> Array:
	var out := []
	for i in units.size():
		var u: Dictionary = units[i]
		if u.side == side and not u.ko and (side == 1 or i != bench):
			out.append(i)
	return out

func all_down() -> bool:
	for i in alive(1):
		if not units[i].down:
			return false
	return not alive(1).is_empty()

func unit(i: int) -> Dictionary:
	return units[i]

## A fox drops out of the fight for a while, not hurt: nobody can hit him, heal him or wake him, and his turns pass
## (Claude's outage, in the prologue). come_back() puts him in again, whole, and it's his turn next.
func leave(i: int) -> void:
	units[i].ko = true
	units[i].down = false
	units[i].away = true
	queue.erase(i)
	events.append({"t": "leave", "who": i})
	if i == cur and phase == "input":
		_next()

func come_back(i: int) -> void:
	var u: Dictionary = units[i]
	u.ko = false
	u.away = false
	u.hp = u.mhp
	u.sp = u.msp
	queue.erase(i)
	queue.push_front(i)
	events.append({"t": "back", "who": i})

func harness_live() -> bool:
	return bench >= 0 and not units[bench].ko

## What the current fox may do now: a list of action dictionaries the view turns into buttons.
func legal() -> Array:
	var out := []
	if phase != "input" or cur < 0:
		return out
	var u: Dictionary = units[cur]
	var foes := alive(1)
	if extra and all_down():
		out.append({"kind": "all_out"})
	if extra:
		for i in front:
			if can_baton(i):
				out.append({"kind": "baton", "to": i})
		if can_baton(bench):
			out.append({"kind": "baton", "to": bench})
	for t in foes:
		out.append({"kind": "attack", "target": t})
	for s in u.skills:
		var sk: Dictionary = D.SKILL[s]
		if sk.sp > u.sp:
			continue
		for t in _targets(sk.target):
			out.append({"kind": "skill", "skill": s, "target": t})
	if u.role == "reviewer" and not scanned_turn:
		for t in foes:
			out.append({"kind": "scan", "target": t})
	for d in duals_ready(cur):
		var dt: Dictionary = D.DUAL[d.key]
		for t in _targets(dt.target):
			out.append({"kind": "dual", "dual": d.key, "partner": d.partner, "target": t})
	for it in items:
		if items[it] <= 0:
			continue
		for t in _targets(D.ITEM[it].target):
			out.append({"kind": "item", "item": it, "target": t})
	out.append({"kind": "guard"})
	return out

func _targets(kind: String) -> Array:
	match kind:
		"one":
			return alive(1)
		"all", "allies", "self", "none":
			return [-1]
		"ally":
			return front.filter(func(i): return not units[i].ko)
		"fallen":
			return front.filter(func(i): return units[i].ko and not units[i].get("away", false))
	return [-1]

## Dual techs the fox at `i` can start now: partner on the front line, bond high enough, SP for both.
func duals_ready(i: int) -> Array:
	var out := []
	var u: Dictionary = units[i]
	for j in front:
		if j == i or units[j].ko:
			continue
		var key := pair_key(u.id, units[j].id)
		if not D.DUAL.has(key):
			continue
		var dt: Dictionary = D.DUAL[key]
		if bonds.get(key, 0) < dt.rank:
			continue
		if u.sp < dt.sp or units[j].sp < dt.sp:
			continue
		out.append({"key": key, "partner": j})
	return out

static func pair_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a

# ---------------------------------------------------------------- the round

func _start_round() -> void:
	round_no += 1
	var order := []
	for i in units.size():
		var u: Dictionary = units[i]
		if u.ko or i == bench:
			continue
		order.append(i)
	order.sort_custom(func(a, b):
		var ua: Dictionary = units[a]
		var ub: Dictionary = units[b]
		if ua.agi != ub.agi:
			return ua.agi > ub.agi
		return ua.side < ub.side)
	# Mid-bosses act twice a round: once in turn, once more at the end of it.
	for i in order.duplicate():
		if units[i].side == 1 and units[i].get("acts", 1) > 1:
			order.append(i)
	queue = order
	# The Harness and the budget hook top up the front line.
	var sp := 0
	if harness_live():
		sp += D.HARNESS_SP
		if hooks.get("budget", false):
			sp += D.HOOK_SP
	if sp > 0 and round_no > 1:
		for i in front:
			var u: Dictionary = units[i]
			if not u.ko:
				u.sp = mini(u.msp, u.sp + sp)
		events.append({"t": "regen", "sp": sp})

func _next() -> void:
	while true:
		if alive(1).is_empty():
			phase = "won"
			events.append({"t": "win"})
			return
		if _front_alive().is_empty():
			phase = "lost"
			events.append({"t": "lose"})
			return
		if queue.is_empty():
			_start_round()
		var i: int = queue.pop_front()
		var u: Dictionary = units[i]
		if u.ko or (u.side == 0 and not i in front):
			continue
		if u.down:
			u.down = false
			u.hits = 0
			events.append({"t": "stand", "who": i})
			_tick_buffs(u)
			continue
		cur = i
		extra = false
		chain = [i]
		scanned_turn = false
		enemy_bonus = false
		u.guard = false
		phase = "input" if u.side == 0 else "enemy"
		events.append({"t": "turn", "who": i})
		if phase == "enemy" and dashboard_baton and not dashboard_def_used and stats.batons >= DASHBOARD_BATON_LIMIT:
			dashboard_def_used = true
			_buff(i, "def", 1, DASHBOARD_DEF_TURNS)
		return

func _front_alive() -> Array:
	return front.filter(func(i): return not units[i].ko)

func _end_turn() -> void:
	var u: Dictionary = units[cur]
	_tick_buffs(u)
	extra = false
	stats.turns += 1
	_next()

func _tick_buffs(u: Dictionary) -> void:
	for s in u.buff.keys():
		u.buff[s][1] -= 1
		if u.buff[s][1] <= 0:
			u.buff.erase(s)

# ---------------------------------------------------------------- acting

## Does `a` for the current fox. Returns the events since the last call (also kept in `events`).
func act(a: Dictionary) -> Array:
	var start := events.size()
	if phase != "input":
		return []
	var u: Dictionary = units[cur]
	match a.kind:
		"scan":
			if u.role != "reviewer" or scanned_turn:
				return []
			scanned_turn = true
			_reveal(a.target)
			stats.scans += 1
			events.append({"t": "scan", "who": cur, "dst": a.target})
			return events.slice(start)
		"baton":
			_baton(a.to)
			return events.slice(start)
		"all_out":
			_all_out()
			_end_turn()
			return events.slice(start)
		"guard":
			u.guard = true
			events.append({"t": "act", "who": cur, "name": "Guard", "kind": "guard"})
			_end_turn()
			return events.slice(start)
	var knocked := false
	match a.kind:
		"attack":
			knocked = _use(cur, "poke", a.target)
		"skill":
			var sk: Dictionary = D.SKILL[a.skill]
			if sk.sp > u.sp:
				return []
			u.sp -= sk.sp
			knocked = _use(cur, a.skill, a.target)
		"dual":
			knocked = _dual(a.dual, a.partner, a.target)
		"item":
			_item(a.item, a.target)
	if phase == "won" or phase == "lost":
		return events.slice(start)
	if alive(1).is_empty():
		_next()
		return events.slice(start)
	if knocked:
		extra = true
		taught = true
		chain = chain if chain.size() > 0 else [cur]
		events.append({"t": "one_more", "who": cur, "all_down": all_down()})
	else:
		_end_turn()
	return events.slice(start)

## Whether the fox with One More may hand it to unit `to` now. Not to a fox that is out, or down
## (a downed fox spends its next turn getting up), or already in this chain; nor to a
## Harness who stays where he is (the prologue).
func can_baton(to: int) -> bool:
	if not extra or to < 0 or to >= units.size() or to == cur or to in chain:
		return false
	var u: Dictionary = units[to]
	if u.side != 0 or u.ko or u.down:
		return false
	return to in front or (to == bench and not bench_stays)

func _baton(to: int) -> void:
	if not can_baton(to):
		return
	var from := cur
	var swap := to == bench
	if swap:
		# The Harness steps in and takes the passer's role; the passer goes to the bench.
		var slot := front.find(from)
		var role: String = units[from].role
		units[to].role = role
		units[from].role = "harness"
		# Kits follow the role at once: the incoming fox gets the role's skills, the outgoing
		# one keeps only what it knows on the bench.
		for i in [to, from]:
			var kits: Dictionary = units[i].get("kits", {})
			if kits.has(units[i].role):
				units[i].skills = kits[units[i].role]
		front[slot] = to
		bench = from
	chain.append(to)
	stats.batons += 1
	cur = to
	extra = false
	scanned_turn = false
	var u: Dictionary = units[to]
	u.hp = mini(u.mhp, u.hp + int(u.mhp * 0.08))
	events.append({"t": "baton", "from": from, "to": to, "swap": swap, "boost": baton_boost()})

func baton_boost() -> float:
	return D.BATON_BOOST[clampi(chain.size() - 1, 0, D.BATON_BOOST.size() - 1)]

func _all_out() -> void:
	stats.all_outs += 1
	var crew := _front_alive()
	events.append({"t": "all_out", "who": cur, "crew": crew})
	var power: float = D.ALL_OUT_POWER * crew.size() * (1.0 + 0.15 * base.get("dock", 0))
	var lv := 0.0
	var atk := 0.0
	for i in crew:
		lv += units[i].lv
		atk += units[i].atk
	lv /= crew.size()
	atk /= crew.size()
	for t in alive(1):
		var e: Dictionary = units[t]
		var dmg := int(power * D.DAMAGE_K * (1.0 + lv * 0.1) * atk / maxf(1.0, e.def) * rng.randf_range(0.95, 1.05) * (D.ALL_OUT_BOSS if e.boss else 1.0))
		dmg = maxi(1, dmg)
		e.hp = maxi(0, e.hp - dmg)
		e.down = false
		e.hits = 0
		var ko: bool = e.hp <= 0
		if ko:
			e.ko = true
		events.append({"t": "hit", "src": cur, "dst": t, "dmg": dmg, "aff": "", "crit": false, "down": false, "ko": ko, "type": "ship"})
	_after_kos()

## Uses a skill (or the plain attack) from unit `src`. Returns true if it knocked a standing target down.
func _use(src: int, skill: String, target: int) -> bool:
	var sk: Dictionary = D.SKILL[skill]
	var u: Dictionary = units[src]
	events.append({"t": "act", "who": src, "name": sk.name, "kind": sk.kind, "type": sk.get("type", ""), "skill": skill, "target": target})
	var knocked := false
	match sk.kind:
		"attack":
			for t in _hit_list(src, sk.target, target):
				if _strike(src, t, sk.pow, sk.type):
					knocked = true
			_after_kos()
		"drain":
			for t in _hit_list(src, sk.target, target):
				var hp_before: int = units[t].hp
				_strike(src, t, sk.pow, "none")
				var took: int = hp_before - units[t].hp
				u.hp = mini(u.mhp, u.hp + took)
				if units[t].side == 0:
					var sp_lost := mini(units[t].sp, 6)
					units[t].sp -= sp_lost
					events.append({"t": "sp", "dst": t, "n": -sp_lost})
			_after_kos()
		"heal":
			for t in _ally_list(src, sk.target, target):
				_heal(t, sk.heal)
		"buff":
			for t in _ally_list(src, sk.target, target):
				_buff(t, sk.stat, 1, sk.turns)
				if sk.has("heal"):
					_heal(t, sk.heal)
		"debuff":
			for t in _hit_list(src, sk.target, target):
				_buff(t, sk.stat, -1, sk.turns)
		"mark":
			units[target].marked = true
			events.append({"t": "mark", "dst": target})
		"cut":
			var live := hooks.keys().filter(func(h): return hooks[h])
			if not live.is_empty():
				var h: String = live[rng.randi() % live.size()]
				hooks[h] = false
				events.append({"t": "cut", "hook": h, "who": src})
	return knocked

func _hit_list(src: int, kind: String, target: int) -> Array:
	var foe_side: int = 1 - units[src].side
	var pool := alive(foe_side)
	if kind == "all":
		return pool
	if target >= 0 and target in pool:
		return [target]
	return [pool[0]] if not pool.is_empty() else []

func _ally_list(src: int, kind: String, target: int) -> Array:
	var side: int = units[src].side
	var pool := alive(side) if side == 1 else _front_alive()
	match kind:
		"self":
			return [src]
		"allies":
			return pool
	return [target] if target >= 0 else [src]

## One hit. Returns true if it knocked a standing target down.
func _strike(src: int, dst: int, power: float, type: String) -> bool:
	var a: Dictionary = units[src]
	var d: Dictionary = units[dst]
	var aff: String = d.aff.get(type, "") if type != "none" else ""
	var mult := 1.0
	match aff:
		"weak":
			mult = D.WEAK_MULT * (1.0 + 0.06 * _lab_bonus(a))
		"resist":
			mult = D.RESIST_MULT
		"null":
			mult = 0.0
	var crit := false
	if aff != "null" and aff != "absorb" and aff != "resist":
		var chance := D.CRIT_BASE if a.side == 0 else D.ENEMY_CRIT
		if a.role == "reviewer":
			chance += D.REVIEWER_CRIT
		if a.side == 0:
			chance += 0.03 * maxi(0, base.get("wall", 0) - 1)
		if d.marked or rng.randf() < chance:
			crit = true
			mult *= D.CRIT_MULT
		d.marked = false
	if a.side == 0 and D.ROLE.has(a.role) and D.ROLE[a.role].boost == type:
		mult *= D.ROLE_BOOST
	if a.side == 0 and src == cur:
		mult *= baton_boost()
	if d.down:
		mult *= D.DOWN_DMG_MULT
	if d.guard:
		mult *= D.GUARD_MULT
	var atk: float = a.atk * _stat_mult(a, "atk")
	var def: float = d.def * _stat_mult(d, "def")
	var dmg: float = power * D.DAMAGE_K * (1.0 + a.lv * (0.1 if a.side == 0 else D.ENEMY_LV_K)) * atk / maxf(1.0, def) * mult
	dmg *= rng.randf_range(1.0 - D.VARIANCE, 1.0 + D.VARIANCE)
	if a.side == 1:
		dmg *= D.DIFFICULTY[diff].enemy_dmg
	if d.side == 1 and hooks.get("lint", false) and harness_live():
		_reveal(dst)
	if aff != "" and d.side == 1:
		if not known.has(d.id):
			known[d.id] = {}
		known[d.id][type] = true
	if aff == "absorb":
		var n := int(dmg)
		d.hp = mini(d.mhp, d.hp + n)
		events.append({"t": "absorb", "src": src, "dst": dst, "n": n, "type": type})
		return false
	var n := 0 if aff == "null" else maxi(1, int(round(dmg)))
	d.hp = maxi(0, d.hp - n)
	if teach and d.side == 1 and (aff == "weak" or crit) and not d.get("shown", false):
		d["shown"] = true
		d.hp = maxi(1, d.hp)
	var downed := false
	if (aff == "weak" or crit) and not d.guard and d.hp > 0 and not d.down:
		d.hits += 1
		if d.hits >= d.down_hits:
			d.down = true
			downed = true
			if d.side == 1:
				d.charging = ""      # and the big move it was winding up goes with it, as the warning says
			stats.downs += 1
			if d.side == 0:
				stats.fox_downs += 1
	if aff == "weak" and a.side == 0:
		stats.weak_hits += 1
	var ko := false
	if d.hp <= 0:
		if d.side == 0 and hooks.get("guard", false) and harness_live() and not guard_used:
			guard_used = true
			d.hp = 1
			events.append({"t": "guard_hook", "dst": dst})
		else:
			ko = true
			d.ko = true
			d.down = false
	events.append({"t": "hit", "src": src, "dst": dst, "dmg": n, "aff": aff, "crit": crit, "down": downed, "ko": ko, "type": type,
		"stagger": (aff == "weak" or crit) and not downed and d.hits > 0 and not ko})
	return downed

func _after_kos() -> void:
	# When one of a villain pair falls, the other one stops holding back.
	var villains := []
	for i in units.size():
		if units[i].side == 1 and units[i].villain:
			villains.append(i)
	if villains.size() == 2:
		for i in villains:
			var other: int = villains[0] if i == villains[1] else villains[1]
			if units[other].ko and not units[i].ko and not units[i].enraged:
				units[i].enraged = true
				_buff(i, "atk", 1, 99)
				events.append({"t": "enrage", "who": i})

func _lab_bonus(a: Dictionary) -> float:
	if a.side != 0:
		return 0.0
	return [0.0, 1.0, 2.0, 3.33][clampi(base.get("lab", 0), 0, 3)]

func _stat_mult(u: Dictionary, stat: String) -> float:
	if not u.buff.has(stat):
		return 1.0
	var dir: int = u.buff[stat][0]
	if stat == "atk":
		return 1.3 if dir > 0 else 0.75
	return 1.35 if dir > 0 else 0.7

func _buff(i: int, stat: String, dir: int, turns: int) -> void:
	units[i].buff[stat] = [dir, turns]
	events.append({"t": "buff", "dst": i, "stat": stat, "dir": dir})

func _heal(i: int, frac: float) -> void:
	var u: Dictionary = units[i]
	if u.ko:
		return
	var n := int(u.mhp * frac)
	u.hp = mini(u.mhp, u.hp + n)
	events.append({"t": "heal", "dst": i, "n": n})

func _reveal(i: int) -> void:
	var d: Dictionary = units[i]
	if not known.has(d.id):
		known[d.id] = {}
	for t in D.TYPES:
		known[d.id][t] = true

func _dual(key: String, partner: int, target: int) -> bool:
	var dt: Dictionary = D.DUAL[key]
	var a: Dictionary = units[cur]
	var b: Dictionary = units[partner]
	if a.sp < dt.sp or b.sp < dt.sp:
		return false
	a.sp -= dt.sp
	b.sp -= dt.sp
	stats.duals += 1
	var rank5: bool = bonds.get(key, 0) >= D.BOND_MAX
	events.append({"t": "dual", "who": cur, "partner": partner, "name": dt.name, "key": key, "line": dt.line, "kind": dt.kind})
	var knocked := false
	if dt.kind == "rally":
		for t in _front_alive():
			_heal(t, dt.heal * (1.4 if rank5 else 1.0))
			_buff(t, dt.stat, 1, dt.turns)
		return false
	var power: float = dt.pow * (1.4 if rank5 else 1.0)
	var hit := _hit_list(cur, dt.target, target)
	for t in hit:
		var best: String = dt.types[0]
		var best_m := -1.0
		for ty in dt.types:
			var m := _aff_rank(units[t].aff.get(ty, ""))
			if m > best_m:
				best_m = m
				best = ty
		# Two foxes' worth of attack.
		var keep: float = a.atk
		a.atk = (a.atk + b.atk) * 0.6
		if _strike(cur, t, power, best):
			knocked = true
		a.atk = keep
		if dt.get("debuff", "") != "" and not units[t].ko:
			_buff(t, dt.debuff, -1, 3)
	if dt.get("scan_all", false):
		for t in alive(1):
			_reveal(t)
	if dt.get("buff", "") != "":
		for t in _front_alive():
			_buff(t, dt.buff, 1, 3)
	_after_kos()
	return knocked

static func _aff_rank(aff: String) -> float:
	return {"weak": 3.0, "": 2.0, "resist": 1.0, "null": 0.0, "absorb": -1.0}.get(aff, 2.0)

func _item(it: String, target: int) -> void:
	if items.get(it, 0) <= 0:
		return
	items[it] -= 1
	var d: Dictionary = D.ITEM[it]
	var k := D.PLAYTESTER_ITEM if units[cur].role == "playtester" else 1.0
	events.append({"t": "act", "who": cur, "name": d.name, "kind": "item", "target": target})
	match d.kind:
		"heal":
			for t in (_front_alive() if d.target == "allies" else [target]):
				_heal(t, d.heal * k)
		"sp":
			var u: Dictionary = units[target]
			var n := int(d.sp * k)
			u.sp = mini(u.msp, u.sp + n)
			events.append({"t": "sp", "dst": target, "n": n})
		"revive":
			var u: Dictionary = units[target]
			if u.ko:
				u.ko = false
				u.hp = int(u.mhp * d.heal * k)
				events.append({"t": "revive", "dst": target, "n": u.hp})

# ---------------------------------------------------------------- enemies

## The current enemy moves. Returns its events.
func enemy_turn() -> Array:
	var start := events.size()
	if phase != "enemy":
		return []
	var u: Dictionary = units[cur]
	if u.charging != "":
		var big: String = u.charging
		u.charging = ""
		var knocked := _use(cur, big, -1)
		_enemy_after(knocked)
		return events.slice(start)
	if u.big != "" and round_no - u.charged_at >= 4 and (u.hp < u.mhp * 0.7 or round_no >= 4):
		# A big move is telegraphed one turn ahead; the Harness reads it out.
		u.charging = u.big
		u.charged_at = round_no
		events.append({"t": "charge", "who": cur, "move": u.big, "name": D.SKILL[u.big].name})
		_end_turn()
		return events.slice(start)
	var move := _pick_move(u)
	var sk: Dictionary = D.SKILL[move]
	var target := -1
	if sk.target == "one":
		target = _pick_target(sk.get("type", "none"))
	var knocked := _use(cur, move, target)
	_enemy_after(knocked)
	return events.slice(start)

func _enemy_after(knocked: bool) -> void:
	if phase == "won" or phase == "lost":
		return
	if _front_alive().is_empty():
		_next()
		return
	if knocked and not enemy_bonus:
		enemy_bonus = true
		events.append({"t": "one_more", "who": cur, "all_down": false})
		return     # still this enemy's turn: phase stays "enemy"
	_end_turn()

func _pick_move(u: Dictionary) -> String:
	if u.id == "rubberstamp" and not u.buff.has("def"):
		for i in alive(1):
			if units[i].id == "greenlight" and units[i].charging == "big_ship" and not units[i].down:
				return "e_guard"
	var pool := []
	var total := 0
	for m in u.moves:
		if m[0] == "cut_hook" and hooks.keys().filter(func(h): return hooks[h]).is_empty():
			continue
		if m[0] == "e_guard" and u.buff.has("def"):
			continue
		pool.append(m)
		total += m[1]
	var r := rng.randi() % maxi(1, total)
	for m in pool:
		r -= m[1]
		if r < 0:
			return m[0]
	return "slop"

func _pick_target(type: String) -> int:
	var pool := _front_alive()
	if type != "none" and rng.randf() < 0.55:
		var weak := pool.filter(func(i): return units[i].aff.get(type, "") == "weak" and not units[i].down)
		if not weak.is_empty():
			return weak[rng.randi() % weak.size()]
	return pool[rng.randi() % pool.size()]

# ---------------------------------------------------------------- after

## Party HP/SP as it stands, for the run to keep. KO'd foxes get up with 1 HP.
func party_after() -> Dictionary:
	var out := {}
	for i in units.size():
		var u: Dictionary = units[i]
		if u.side == 0:
			out[u.id] = {"hp": maxi(1, u.hp), "sp": u.sp, "role": u.role}
	return out

func rewards() -> Dictionary:
	var xp := 0
	var cash := 0
	for u in units:
		if u.side == 1:
			xp += int(u.xp * (1.0 + u.lv * 0.12))
			cash += int(u.cash * D.CASH_K * (1.0 + u.lv * 0.05))
	return {"xp": xp, "cash": cash}
