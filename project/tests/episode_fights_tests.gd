extends SceneTree
## The prologue's four fights, as rules (episode/fights.gd): what they are for is to teach the campaign's combat (Duff, Dec
## 30: "I want it to explain the combat and introduce the foxes for the main campaign").
##   - Doing only what the tips say, and pressing ATTACK when there is none, a new player wins them, and by the end has used every part of the campaign's fights:
##     a weak spot, One More, SHIP IT, Scan, Baton Pass, Guard, a heal and Coffee.
##   - Every tip is true when it's given: the move it names can be made, and does what it says.
##   - Only pressing ATTACK loses somewhere, so there is something to learn, but never in the first fight.
##   - Claude goes offline on his own turn, nobody can hit or heal him while he's away, and he's back three rounds later.
##   - All five foxes are introduced, each once.
##   godot --headless --path . --script res://tests/episode_fights_tests.gd [-- numbers]
## Last line: EPISODE FIGHTS PASS or EPISODE FIGHTS FAIL.
const D = preload("res://campaign/data.gd")
const Fights = preload("res://episode/fights.gd")
const Auto = preload("res://campaign/autoplayer.gd")
const SEEDS := 60
var fails := {}
var told := {}
var used := {}              # what the tips had a new player do, over all four

func check(ok: bool, what: String) -> void:
	if not ok:
		fails[what] = fails.get(what, 0) + 1

func _initialize() -> void:
	var met := []
	for enc in Fights.LIST:
		for w in Fights.LIST[enc].waves:
			met.append_array(w.get("meet", []))
	var sorted := met.duplicate()
	sorted.sort()
	var all := D.FOXES.duplicate()
	all.sort()
	check(sorted == all, "the foxes introduced are %s" % [met])
	for enc in Fights.LIST:
		var line := "%-8s" % enc
		for how in ["tips", "attack", "smart"]:
			var won := 0
			var rounds := 0
			var turns := 0
			var out := 0
			var ko := 0
			for seed in SEEDS:
				var r := play(enc, how, seed * 7 + 3)
				won += int(r.won)
				rounds += r.rounds
				turns += r.turns
				out += r.out
				ko += r.ko
			line += "  %s: won %d%%, %.1f rounds, %.1f turns, %.2f knocked down, %.2f out" % [how, 100 * won / SEEDS, rounds / float(SEEDS), turns / float(SEEDS), out / float(SEEDS), ko / float(SEEDS)]
			if how == "tips":
				check(won >= SEEDS * 0.95, "%s: following the tips wins only %d of %d" % [enc, won, SEEDS])
			if how == "attack" and enc == "green":
				check(won >= SEEDS * 0.8, "%s: a player who only knows ATTACK wins only %d of %d" % [enc, won, SEEDS])
			if how == "attack" and enc == "scope":
				check(won <= SEEDS * 0.6, "%s: only pressing ATTACK wins %d of %d" % [enc, won, SEEDS])
		print(line)
		for tries in 4:      # the very fights the game deals: the first try, and the next three
			var r := play(enc, "tips", 0, tries)
			check(r.won, "%s: following the tips loses try %d as it's dealt" % [enc, tries + 1])
			check(enc != "green" or r.ko == 0, "green: a fox is out of the very first fight, on try %d: he can't be shown what to do" % [tries + 1])
	print("used by the tips: ", used)
	for part in ["skill", "all_out", "scan", "baton", "guard", "heal", "coffee"]:
		check(used.get(part, 0) > 0, "no tip ever has the player try %s" % part)
	for f in fails:
		print("FAIL  %s (%d times)" % [f, fails[f]])
	print("EPISODE FIGHTS PASS" if fails.is_empty() else "EPISODE FIGHTS FAIL")
	quit(0 if fails.is_empty() else 1)

func play(enc: String, how: String, seed: int, dealt := -1) -> Dictionary:
	var st := Fights.crew(enc, "normal")
	told = {}
	var r := {"won": true, "rounds": 0, "turns": 0, "out": 0, "ko": 0}
	for w in Fights.LIST[enc].waves.size():
		var b := Fights.core_for(enc, w, st, seed + w if dealt < 0 else Fights.seed_for(enc, w, dealt))
		var left_on := -1
		var back := enc in ["backlog", "scope"]
		if back:
			Fights.upgrade(b)
		for n in 400:
			if b.phase not in ["input", "enemy"]:
				break
			match Fights.outage_step(enc, b, left_on):
				"go":
					left_on = b.round_no
					var c := Fights.claude_in(b)
					check(b.cur == c, "%s: Claude goes offline on somebody else's turn" % enc)
					b.leave(c)
					continue
				"back":
					Fights.upgrade(b)
					back = true
			if b.phase == "enemy":
				var before := b.events.size()
				b.enemy_turn()
				if left_on >= 0 and not back:
					for e in b.events.slice(before):
						check(e.get("dst", -1) != Fights.claude_in(b), "%s: Claude is hit while he's offline" % enc)
				continue
			r.turns += 1
			b.act(choose(enc, how, b))
		r.rounds += b.round_no
		r.out += b.stats.fox_downs
		r.ko += b.events.filter(func(e): return e.t == "hit" and e.ko and b.units[e.dst].side == 0).size()
		if Fights.LIST[enc].get("outage", false):
			check(left_on >= 0, "%s: over before the outage (%s)" % [enc, how])
		if b.phase != "won":
			r.won = false
			return r
		Fights.rest(st, b)
	return r

func choose(enc: String, how: String, b) -> Dictionary:
	if how == "smart":
		return Auto.choose(b)
	var plain := {"kind": "attack", "target": b.alive(1)[0]}
	if how == "attack":
		return plain
	var a: Dictionary = b.teach_step()
	if a.is_empty():
		a = follow(enc, b)
	if a.is_empty():
		return plain
	a.erase("ready")
	if a.kind == "baton":
		a = {"kind": "baton", "to": a.to}
	a.erase("set_up")
	check(b.legal().any(func(l): return same(l, a)), "%s: a tip says to do what can't be done: %s" % [enc, a])
	var part: String = a.kind
	if a.kind == "skill" and D.SKILL[a.skill].kind == "heal":
		part = "heal"
	if a.kind == "item":
		part = "coffee"
	used[part] = used.get(part, 0) + 1
	return a

func same(l: Dictionary, a: Dictionary) -> bool:
	for k in a:
		if k != "target" and l.get(k) != a[k]:
			return false
	return not a.has("target") or l.get("target", -1) in [a.target, -1]

## The tip of this turn, as the action it asks for.
func follow(enc: String, b) -> Dictionary:
	var t := Fights.say(enc, b, told)
	if t.is_empty():
		return {}
	var hit := Fights.weak_move(b, b.cur)
	match t[0]:
		"ship":
			return {"kind": "all_out"}
		"weak", "stop":
			check(b.units[hit.target].aff[D.SKILL[hit.skill].type] == "weak" and D.SKILL[hit.skill].name in t[1], "%s: '%s' isn't true" % [enc, t[1]])
			return {"kind": "skill", "skill": hit.skill, "target": hit.target}
		"guard":
			return {"kind": "guard"}
		"scan":
			return {"kind": "scan", "target": b.alive(1).filter(func(i): return not Fights.reads(b, i))[0]}
		"baton":
			for i in b.front:
				if b.can_baton(i) and not Fights.weak_move(b, i).is_empty():
					return {"kind": "baton", "to": i}
		"sweep":
			return {"kind": "skill", "skill": "diagnostic_sweep", "target": -1}
		"heal", "coffee":
			var worst := -1
			for i in b.front:
				if not b.units[i].ko and (worst < 0 or b.units[i].hp * b.units[worst].mhp < b.units[worst].hp * b.units[i].mhp):
					worst = i
			if t[0] == "coffee":
				return {"kind": "item", "item": "coffee", "target": worst}
			for s in b.units[b.cur].skills:
				if D.SKILL[s].kind == "heal" and D.SKILL[s].name in t[1]:
					return {"kind": "skill", "skill": s, "target": worst if D.SKILL[s].target == "ally" else -1}
	return {}
