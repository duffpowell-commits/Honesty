extends RefCounted
## A player that plays the campaign by itself, for the end-to-end checks (tests/campaign_sim.gd plays
## every fight on the rules alone; tests/campaign_autoplay.gd taps through the real screens with it).
## "smart" reads the weakness chart, scans, passes the baton and ships it; "mash" only ever attacks
## the first enemy, which is what the tuning must not let through a boss.

const D = preload("res://campaign/data.gd")
const Core = preload("res://campaign/battle_core.gd")

static func choose(b: Core, style := "smart") -> Dictionary:
	var acts := b.legal()
	if acts.is_empty():
		return {}
	if style == "mash":
		for a in acts:
			if a.kind == "attack":
				return a
		return acts[0]
	var u: Dictionary = b.units[b.cur]
	# 1. Everyone down: ship it.
	for a in acts:
		if a.kind == "all_out":
			return a
	# 2. One More in hand: pass it to whoever can knock down a standing enemy, if this fox can't.
	if b.extra:
		if _best_attack(b, acts, true).is_empty():
			for a in acts:
				if a.kind == "baton" and a.to != b.bench and _can_down(b, a.to):
					return a
	# 3. Keep the crew standing.
	var hurt := -1
	var hurt_frac := 1.0
	var fallen := -1
	for i in b.front:
		var f: Dictionary = b.units[i]
		if f.ko:
			fallen = i
			continue
		var frac: float = float(f.hp) / f.mhp
		if frac < hurt_frac:
			hurt_frac = frac
			hurt = i
	if fallen >= 0:
		for a in acts:
			if a.kind == "item" and a.item == "duck" and a.target == fallen:
				return a
	var low := 0
	for i in b.front:
		if not b.units[i].ko and float(b.units[i].hp) / b.units[i].mhp < 0.5:
			low += 1
	if low >= 2:
		for a in acts:
			if (a.kind == "skill" and D.SKILL[a.skill].kind == "heal" and D.SKILL[a.skill].target == "allies") or (a.kind == "item" and a.item == "snack") or (a.kind == "dual" and D.DUAL[a.dual].kind == "rally"):
				return a
	if hurt >= 0 and hurt_frac < 0.38:
		for a in acts:
			if a.kind == "skill" and D.SKILL[a.skill].kind == "heal" and (a.target == hurt or D.SKILL[a.skill].target == "allies"):
				return a
		for a in acts:
			if a.kind == "item" and a.item == "coffee" and a.target == hurt:
				return a
	# 4. Low on SP: drink.
	if u.sp < 6 and u.msp >= 20:
		for a in acts:
			if a.kind == "item" and a.item == "energy" and a.target == b.cur:
				return a
	# 5. Scan what we don't know yet (free for the Reviewer).
	for a in acts:
		if a.kind == "scan" and not _knows(b, a.target):
			return a
	# 6. A big move is coming and this fox is hurt: guard.
	var charging := false
	for i in b.alive(1):
		if b.units[i].charging != "":
			charging = true
	if charging and float(u.hp) / u.mhp < 0.5:
		return {"kind": "guard"}
	# 7. Buff once at the start of a boss fight.
	var boss := false
	for i in b.alive(1):
		if b.units[i].boss:
			boss = true
	if boss:
		for a in acts:
			if a.kind == "skill" and a.skill in ["rally", "scaffold", "stand_down", "red_pen"]:
				var stat: String = D.SKILL[a.skill].stat
				var tgt: int = b.front[0] if D.SKILL[a.skill].kind == "buff" else b.alive(1)[0]
				if not b.units[tgt].buff.has(stat):
					return a
	# 8. Hit a weakness, or the best known hit.
	var best := _best_attack(b, acts, false)
	if not best.is_empty():
		return best
	for a in acts:
		if a.kind == "attack":
			return a
	return acts[-1]

static func _knows(b: Core, t: int) -> bool:
	var id: String = b.units[t].id
	return b.known.has(id) and b.known[id].size() >= D.TYPES.size()

static func _aff(b: Core, t: int, type: String) -> String:
	if type == "none":
		return ""
	var u: Dictionary = b.units[t]
	if b.known.has(u.id) and b.known[u.id].has(type):
		return u.aff.get(type, "")
	return "?"

static func _score(b: Core, a: Dictionary) -> float:
	var types: Array
	var power: float
	var all := false
	if a.kind == "attack":
		types = ["none"]
		power = 26.0
	elif a.kind == "skill":
		var sk: Dictionary = D.SKILL[a.skill]
		if sk.kind != "attack":
			return -1.0
		types = [sk.type]
		power = sk.pow
		all = sk.target == "all"
	elif a.kind == "dual":
		var dt: Dictionary = D.DUAL[a.dual]
		if dt.kind != "attack":
			return -1.0
		types = dt.types
		power = dt.pow
		all = dt.target == "all"
	else:
		return -1.0
	var targets: Array = b.alive(1) if all else [a.target]
	var total := 0.0
	for t in targets:
		var best := 0.0
		for ty in types:
			var m := 1.0
			match _aff(b, t, ty):
				"weak":
					m = 1.5 if b.units[t].down else 2.4     # knocking down is worth more than damage
				"resist":
					m = 0.4
				"null":
					m = 0.0
				"absorb":
					m = -1.0
				"?":
					m = 0.9
			best = maxf(best, m)
		total += best * power
	if a.kind == "skill":
		total -= D.SKILL[a.skill].sp * 0.8
	if a.kind == "dual":
		total -= D.DUAL[a.dual].sp * 1.0
	return total

static func _best_attack(b: Core, acts: Array, need_down: bool) -> Dictionary:
	var best := {}
	var best_s := 0.0
	for a in acts:
		var s := _score(b, a)
		if need_down:
			var downs := false
			if a.kind in ["skill", "dual"]:
				var types: Array = [D.SKILL[a.skill].get("type", "none")] if a.kind == "skill" else D.DUAL[a.dual].get("types", [])
				for t in (b.alive(1) if (a.kind == "skill" and D.SKILL[a.skill].target == "all") else [a.target]):
					if t >= 0 and not b.units[t].down:
						for ty in types:
							if _aff(b, t, ty) == "weak":
								downs = true
			if not downs:
				continue
		if s > best_s:
			best_s = s
			best = a
	return best

static func _can_down(b: Core, i: int) -> bool:
	var u: Dictionary = b.units[i]
	for s in u.skills:
		var sk: Dictionary = D.SKILL[s]
		if sk.kind != "attack" or sk.sp > u.sp:
			continue
		for t in b.alive(1):
			if not b.units[t].down and _aff(b, t, sk.type) == "weak":
				return true
	return false
