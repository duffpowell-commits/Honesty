extends RefCounted
## The morning's four incidents as fights, on the campaign's own rules (campaign/battle_core.gd). They were four puzzles,
## each with its own rules, and nothing in them was any use in the campaign (Duff, Dec 30: "make the prolog scenario more
## like the campaign", "the combat was much harder to understand", "I want it to explain the combat and introduce the
## foxes for the main campaign"). So each one teaches one more part of the campaign's fights and introduces the fox
## whose part it is:
##   green    False Green   Torque          a weak spot, One More, SHIP IT; then a boss: Scan, and three hits to a fall
##   drift    Drift Hydra   Claude, Fable   health, Patch and Coffee, doing without him for three rounds
##   backlog  Backlog Wave  Blitzo          One More again and again; Baton Pass to whoever has what the other one hates
##   scope    Scope Creep   Vig, Draper     a big move on its way: Guard. The Harness warns of it, and tops up SP
## Rules and words only: bout.gd puts them on the screen, tests/episode_fights_tests.gd plays them.

const D = preload("res://campaign/data.gd")
const Core = preload("res://campaign/battle_core.gd")
const State = preload("res://campaign/state.gd")

## read: what Torque has already looked over. foes: as battle_core.setup() takes them. "hp" is a share of the campaign's: these are the same monsters, that morning.
## The Hydra's three heads are three foxes' work, so here it minds three moves; by the Archive it has grown out of that.
const LIST := {
	"green": {"lv": 1, "waves": [
			{"foes": [["flaky", 1], ["flaky", 1]], "teach": true, "meet": ["torque"]},
			{"foes": [["false_green", 1, {"hp": 0.22, "atk": 0.42, "acts": 1}]]}]},
	"drift": {"lv": 2, "coffee": 2, "outage": true, "waves": [
			{"foes": [["hydra", 1, {"hp": 0.43, "atk": 0.5, "aff": {"ship": "weak", "build": "weak", "break": "weak"}}]], "read": ["hydra"], "meet": ["claude"]}]},
	"backlog": {"lv": 3, "coffee": 2, "waves": [
			{"foes": [["tick", 2], ["tick", 2], ["tick", 2]], "read": ["tick"], "meet": ["blitzo"]},
			{"foes": [["brute", 3], ["tick", 3]], "read": ["brute"]}]},
	"scope": {"lv": 4, "coffee": 2, "harness": true, "waves": [
			{"foes": [["creep", 2, {"hp": 0.24, "atk": 1.1, "acts": 1, "big": "big_build"}]], "meet": ["vig", "draper"]}]},
}
const OUT_ON := 2              # the round Claude goes offline in, as his turn comes
const OUT_FOR := 3             # "Give me three turns."
const BETWEEN_WAVES := 0.35    # how much of what they've lost the crew gets back before the next wave

## The crew as they are for one incident: a run of the campaign's own kind, never saved.
static func crew(enc: String, difficulty: String) -> State:
	var st := State.new(State.fresh("vig", difficulty))
	for id in D.FOXES:
		st.data.foxes[id].lv = LIST[enc].lv
	st.data.items = {"coffee": LIST[enc].coffee} if LIST[enc].has("coffee") else {}
	return st

## The dice of each try. The first is the same for everybody, so tests/episode_fights_tests.gd plays that very fight.
static func seed_for(enc: String, wave: int, tries: int) -> int:
	return 1000 * (LIST.keys().find(enc) + 1) + 10 * wave + 131 * tries

static func core_for(enc: String, wave: int, st: State, seed: int) -> Core:
	var w: Dictionary = LIST[enc].waves[wave]
	for id in w.get("read", []):
		st.data.known[id] = {}
		for t in D.TYPES:
			st.data.known[id][t] = true
	var o := st.battle_opts(seed)
	o["teach"] = w.get("teach", false)
	o["bench_stays"] = true
	var party := st.party()
	if not LIST[enc].get("harness", false):      # nobody has met Draper yet
		party = party.filter(func(p): return p.role != "harness")
	var b := Core.new()
	b.setup(party, w.foes, o)
	return b

## What a won wave leaves the crew with, for the next.
static func rest(st: State, b: Core) -> void:
	var after := b.party_after()
	for id in after:
		var s := st.stats_of(id)
		st.data.foxes[id].hp = mini(s.mhp, after[id].hp + int((s.mhp - after[id].hp) * BETWEEN_WAVES))
		st.data.foxes[id].sp = mini(s.msp, after[id].sp + int((s.msp - after[id].sp) * BETWEEN_WAVES))

## What an incident's save has to say about the crew between two waves: how they are, what is left in the bag, what they
## have found out. Without it, leaving and pressing Continue was a free night's sleep (Vig's check of PR 46, Dec 30).
static func left(st: State) -> Dictionary:
	var foxes := {}
	for id in D.FOXES:
		foxes[id] = [st.data.foxes[id].hp, st.data.foxes[id].sp]
	return {"foxes": foxes, "items": st.data.items.duplicate(), "known": st.data.known.duplicate(true)}

## And back out of a save, which is only a text file: what isn't the right kind of thing, or is better than whole, isn't used.
static func as_left(st: State, kept) -> void:
	if not kept is Dictionary:
		return
	var foxes = kept.get("foxes")
	for id in D.FOXES:
		var two = foxes.get(id) if foxes is Dictionary else null
		if two is Array and two.size() == 2 and two.all(func(n): return n is int and n >= 0):
			var s := st.stats_of(id)
			st.data.foxes[id].hp = clampi(two[0], 1, s.mhp)
			st.data.foxes[id].sp = clampi(two[1], 0, s.msp)
	var items = kept.get("items")
	if items is Dictionary:
		for it in st.data.items:
			var n = items.get(it, 0)
			if n is int:
				st.data.items[it] = clampi(n, 0, st.data.items[it])
	var known = kept.get("known")
	if known is Dictionary:
		for id in known:
			if D.ENEMY.has(id) and known[id] is Dictionary:
				st.data.known[id] = known[id].duplicate()

# ---------------------------------------------------------------- Claude's three rounds away

static func claude_in(b: Core) -> int:
	for i in b.front:
		if b.units[i].id == "claude":
			return i
	return -1

## "go" when his turn comes and the connection drops, "back" when Duff has paid the bill, or "".
static func outage_step(enc: String, b: Core, left_on: int) -> String:
	if not LIST[enc].get("outage", false) or b.phase not in ["input", "enemy"]:
		return ""
	var c := claude_in(b)
	if left_on < 0:
		return "go" if b.round_no >= OUT_ON and b.cur == c and b.phase == "input" and not b.extra else ""
	return "back" if b.units[c].get("away", false) and b.round_no >= left_on + OUT_FOR else ""

## Back, whole, and better at it: he can put everyone right at once.
static func upgrade(b: Core) -> void:
	var c := claude_in(b)
	b.units[c].name = "Fable"
	if not "diagnostic_sweep" in b.units[c].skills:
		b.units[c].skills = b.units[c].skills + ["diagnostic_sweep"]
	if b.units[c].get("away", false):
		b.come_back(c)

# ---------------------------------------------------------------- what to tell the player this turn

## How many turns an idea is explained on in one incident. After that he knows; what's left are the ones that would cost him
## the fight to miss.
const OFTEN := {"weak": 9, "baton": 4, "scan": 2, "dark": 2, "feed": 2}

## The tip for this turn, or []: tip()'s, unless it has been given often enough. `told` is the incident's own tally.
static func say(enc: String, b: Core, told: Dictionary) -> Array:
	var t := tip(enc, b)
	if t.is_empty():
		return []
	var turn := "%s %d %d %d" % [t[0], b.round_no, b.cur, b.stats.turns]
	if told.get("turn", "") != turn:
		if told.get(t[0], 0) >= OFTEN.get(t[0], 99):
			return []
		told[t[0]] = told.get(t[0], 0) + 1
		told.turn = turn
	return t

## Which idea this turn is a chance to use, as [key, words], or []. One at a time, the most pressing first. The words say what to
## tap and why. The first incident's first fight has the campaign's own tips (battle_core.teach_step) instead.
static func tip(enc: String, b: Core) -> Array:
	if b.phase != "input":
		return []
	var u: Dictionary = b.units[b.cur]
	var foes := b.alive(1)
	if b.extra and b.all_down():
		return ["ship", "They can't hit back from the floor. Tap SHIP IT! and everyone piles on."]
	var hit := weak_move(b, b.cur)
	var up := foes.filter(func(i): return not b.units[i].down)
	for i in up:
		if b.units[i].charging != "":
			var one_off: bool = not hit.is_empty() and b.units[i].hits + 1 >= b.units[i].down_hits
			if one_off:
				return ["stop", "One more weak hit and %s falls over, and the big move with it. Tap SKILL, then %s." % [b.units[i].name, D.SKILL[hit.skill].name]]
			return ["guard", "%s hits everyone next turn, hard. Tap GUARD and %s takes half." % [b.units[i].name, u.name]]
	var help := aid(b)
	if not help.is_empty():
		return help
	if not hit.is_empty():
		var foe: Dictionary = b.units[hit.target]
		var name: String = D.SKILL[hit.skill].name
		if foe.down_hits > 1:
			var left: int = foe.down_hits - foe.hits
			return ["weak", "%s hates %s. It's big, so it takes three hits like that to fall over: %s to go. Tap SKILL, then %s." % [
				foe.name, D.TYPE_NAMES[D.SKILL[hit.skill].type], ["none", "one", "two", "three"][left], name]]
		return ["weak", "%s hates %s. Tap SKILL, then %s: it falls over and %s gets a rerun." % [foe.name, D.TYPE_NAMES[D.SKILL[hit.skill].type], name, u.name]]
	if b.extra:
		for i in b.front:
			var theirs := weak_move(b, i)
			if b.can_baton(i) and not theirs.is_empty():
				return ["baton", "%s has nothing %s hates, but %s does. Tap PUSH COMMIT, then PUSH TO %s, to hand over the rerun. It hits harder, too." % [u.name, b.units[theirs.target].name, b.units[i].name, b.units[i].name.to_upper()]]
	var dark := up.filter(func(i): return not reads(b, i))
	if not dark.is_empty():
		var who: String = b.units[dark[0]].name
		if u.role == "reviewer" and not b.scanned_turn:
			return ["scan", "Nobody knows what %s hates yet. Tap SCAN. It's free, and %s still gets his go." % [who, u.name]]
		return ["dark", "Nobody knows what %s hates yet. Torque can scan it on his turn. Tap ATTACK for now: it costs nothing." % who]
	for i in up:
		for s in u.skills:
			var sk: Dictionary = D.SKILL[s]
			if sk.kind == "attack" and b.units[i].aff.get(sk.type, "") == "absorb":
				return ["feed", "%s eats %s, so %s would only feed it. Tap ATTACK instead." % [b.units[i].name, D.TYPE_NAMES[sk.type], sk.name]]
	return []

## An attack the fox at `i` can afford that some standing enemy is known to hate: {skill, target}, or {}. The one
## nearest to falling over comes first.
static func weak_move(b: Core, i: int) -> Dictionary:
	var best := {}
	var near := 99
	for t in b.alive(1):
		var foe: Dictionary = b.units[t]
		if foe.down:
			continue
		for s in b.units[i].skills:
			var sk: Dictionary = D.SKILL[s]
			if sk.kind == "attack" and sk.target == "one" and sk.sp <= b.units[i].sp and foe.aff.get(sk.type, "") == "weak" \
					and b.known.get(foe.id, {}).has(sk.type) and foe.down_hits - foe.hits < near:
				near = foe.down_hits - foe.hits
				best = {"skill": s, "target": t}
	return best

## Has the crew seen every weak spot this enemy has?
static func reads(b: Core, i: int) -> bool:
	var foe: Dictionary = b.units[i]
	for t in foe.aff:
		if foe.aff[t] == "weak" and not b.known.get(foe.id, {}).has(t):
			return false
	return true

## Somebody is badly hurt and the fox who is up can do something about it.
static func aid(b: Core) -> Array:
	var u: Dictionary = b.units[b.cur]
	var hurt := b.front.filter(func(i): return not b.units[i].ko and b.units[i].hp < b.units[i].mhp * 0.45)
	if hurt.is_empty():
		return []
	hurt.sort_custom(func(x, y): return b.units[x].hp * b.units[y].mhp < b.units[y].hp * b.units[x].mhp)
	var who: String = "%s is" % b.units[hurt[0]].name if hurt[0] != b.cur else "%s is" % u.name
	if hurt.size() > 1 and "diagnostic_sweep" in u.skills and u.sp >= D.SKILL.diagnostic_sweep.sp:
		return ["sweep", "Half the crew is hurt. Tap SKILL, then Diagnostic Sweep: Fable puts everyone right at once."]
	for s in u.skills:
		var sk: Dictionary = D.SKILL[s]
		if sk.kind == "heal" and sk.sp <= u.sp:
			return ["heal", "%s nearly out. Tap SKILL, then %s, and give back some health." % [who, sk.name]]
	if b.items.get("coffee", 0) > 0:
		return ["coffee", "%s nearly out. Tap ITEM, then Coffee. Anyone can pour it." % who]
	return []
