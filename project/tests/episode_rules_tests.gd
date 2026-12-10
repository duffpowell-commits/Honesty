extends SceneTree
## Rules of the three encounters, with no scene at all.
##   godot --headless --path . --script res://tests/episode_rules_tests.gd   -> "EPISODE RULES PASS"

const Rules = preload("res://episode/rules.gd")
const V := Rules.VIG
const B := Rules.BLITZO
const T := Rules.TORQUE
const C := Rules.CLAUDE
const K := Rules.COFFEE
var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1

func has(events: Array, t: String) -> bool:
	return events.any(func(e): return e.t == t)

func fresh(enc: String, fable := false) -> Rules:
	var r := Rules.new()
	r.start(enc, 0, fable)
	return r

## Four turns that leave Button Drift alone: fix another head, coffee, fix a third, coffee. Returns turns passed.
func burn(r: Rules) -> int:
	var before := r.turns
	r.act(V, "pin", 0)        # the right fox on another head: a turn, and nothing done to head 1
	r.act(K, "coffee")
	r.act(B, "stamp", 2)
	r.act(K, "coffee")
	return r.turns - before

func _initialize() -> void:
	patty()
	drift()
	scope()
	costs_are_true()
	saves()
	print("EPISODE RULES PASS" if failed == 0 else "EPISODE RULES FAIL (%d)" % failed)
	quit(1 if failed else 0)

func patty() -> void:
	var r := fresh("patty")
	check(r.act(V, "brief").is_empty() and r.find_action(V, "brief").note == "Scan first",
		"patty: nothing but the scan is open before Torque scans")
	check(has(r.act(T, "scan"), "scan") and r.turns == 0 and r.context == 4 and r.cues().size() == 3,
		"patty: the scan is free (no Context, no turn) and names who fixes what")
	# The prototype's winning line, number for number (desk.gd): brief, glint, [sync], sear, coffee, verify.
	var trace: Array = []
	for step in [[V, "brief", -1], [B, "glint", 0], [C, "sear", 1], [K, "coffee", -1], [T, "verify", -1]]:
		r.act(step[0], step[1], step[2])
		trace.append([r.turns, r.context])
	check(trace == [[1, 3], [2, 1], [3, 0], [4, 2], [5, 1]] and r.outcome == "won" and r.quality() == 2,
		"patty: the prototype's economy holds (turn, Context): %s, won on turn 5 of 7" % str(trace))
	r = fresh("patty")
	r.act(T, "scan")
	var ev := r.act(T, "verify")
	check(has(ev, "lesson") and r.turns == 0 and r.context == 4 and "Verified against what?" in r.message,
		"patty: Verify before the brief is the free lesson (no Context, no turn)")
	ev = r.act(B, "glint", 1)
	check(has(ev, "chaos") and r.turns == 1 and r.context == 3 and r.chaos == 1 and not r.made[0] and r.mistakes == 1,
		"patty: glinting the cooked patty costs the turn and the Context, adds chaos, makes no cue")
	r.act(V, "brief"); r.act(B, "glint", 0); r.act(K, "coffee")
	check(r.find_action(T, "verify").enabled and not r.find_action(B, "glint", 0).enabled,
		"patty: a made cue reads Done; Torque has something to sign")
	r.act(T, "verify")
	check(r.quality() == 1 and not r.find_action(T, "verify").enabled and r.find_action(T, "verify").note == "Nothing new to sign",
		"patty: Torque signs only what is made, and waits when there is nothing new")
	# Persistently poor choices: a real game over.
	r = fresh("patty")
	r.act(T, "scan")
	var guard := 0
	while not r.over() and guard < 30:
		guard += 1
		if r.act(B, "glint", 1).is_empty() and r.act(C, "sear", 0).is_empty():
			r.act(K, "coffee")
	check(r.outcome == "lost" and r.turns == Rules.DEADLINES.patty and "DEADLINE" in r.message,
		"patty: wrong choices all the way run out the turns: game over on turn %d" % r.turns)
	check(r.act(V, "brief").is_empty() and r.find_action(V, "brief").note == "Closed", "patty: nothing acts after the deadline")
	var best := solve("patty")
	check(best == 5, "patty: fastest possible win is 5 turns (found %d)" % best)

func drift() -> void:
	var r := fresh("drift")
	var before := [r.turns, r.context]
	var ev := r.act(C, "rewire", 1)
	check(has(ev, "outage_start") and [r.turns, r.context] == before and r.outage == 3 and r.heads[1].state == "drift",
		"drift: Claude freezes on his first assignment: no turn, no Context, nothing rewired, 3 turns offline")
	check(not r.find_action(C, "rewire").enabled and "Back in 3 turns" in r.find_action(C, "rewire").note,
		"drift: offline Claude has one closed button that says when he is back")
	r.act(T, "scan")
	check(r.outage == 3 and r.turns == 0 and r.context == 3, "drift: a scan costs 1 Context, no turn, and does not tick the outage")
	var blank := r.act(T, "verify")
	check(blank.is_empty() and r.outage == 3 and r.turns == 0, "drift: Verify with nothing fixed is closed and ticks nothing")
	ev = r.act(V, "pin", 0)
	check(r.heads[0].state == "fixed" and r.outage == 2 and has(ev, "mash") and r.chaos == 1,
		"drift: a real turn ticks the outage to 2; the untaped button head mashes QUIT (chaos 1)")
	ev = r.act(B, "tape", 1)
	check(r.outage == 1 and not has(ev, "mash") and r.chaos == 1, "drift: taped, the button head does not mash")
	ev = r.act(T, "verify")
	check(r.heads[0].state == "verified" and has(ev, "fable_return") and r.outage == 0 and r.fable,
		"drift: after the third real turn Claude is back as Fable")
	check(r.claude_name() == "Fable" and r.context == 1 + Rules.PAYDAY_CONTEXT and r.find_action(C, "sweep").enabled,
		"drift: payday brings Context with it, so Fable can afford his own sweep (Context %d)" % r.context)
	r.act(K, "coffee")
	ev = r.act(C, "rewire", 1)
	check(r.heads[1].state == "fixed" and r.outcome == "", "drift: Fable rewires the buttons; it is not a win until Torque checks it")
	r.act(K, "coffee")
	r.act(B, "stamp", 2)
	check(r.heads[1].state == "fixed", "drift: tape still holds the rewire two turns on")
	r.act(T, "verify")
	check(r.outcome == "won" and r.heads_in("verified") == 3, "drift: all three verified wins (turn %d of %d)" % [r.turns, r.deadline()])
	# An unverified fix wears off.
	r = fresh("drift")
	r.act(V, "pin", 0)
	r.act(K, "coffee")
	check(r.heads[0].state == "fixed", "drift: a fix lasts the next turn")
	check(r.find_action(B, "stamp", 0).is_empty(), "drift: a fixed head is off the fix menus until it is verified or grows back")
	ev = r.act(B, "stamp", 1)
	check(has(ev, "regrow") and r.heads[0].state == "drift" and r.heads[1].splits == 1,
		"drift: two turns unverified and the head is back; the wrong fox on it splits it")
	# Auto outage when the player never asks Claude.
	r = fresh("drift")
	r.act(V, "pin", 0); r.act(T, "verify")
	ev = r.act(B, "stamp", 2)
	check(has(ev, "outage_start") and r.outage == 3, "drift: left alone, Claude drops out at the end of turn 3")
	# Wrong fox.
	r = fresh("drift")
	ev = r.act(V, "pin", 2)
	check(r.heads[2].state == "drift" and r.heads[2].splits == 1 and r.chaos == 1 and r.context == 3 and r.turns == 1,
		"drift: the wrong fox costs the turn and the Context and splits the head")
	var best := solve("drift")
	check(best > 0 and best <= 8, "drift: fastest possible win is %d turns of %d" % [best, r.deadline()])
	check(lose_by("drift", [[K, "coffee", -1], [V, "pin", 1], [B, "stamp", 0]]) == 10, "drift: coffee and wrong foxes lose on turn 10")

func scope() -> void:
	var r := fresh("scope", true)
	check(r.visible_tray() == ["stapler", "credits", "matchmaking"] and r.deck.size() == 6, "scope: three tickets on the tray, six in the printer")
	var ev := r.act(T, "ship")
	check(has(ev, "ship_fail") and "credits" in r.message and r.turns == 1 and has(ev, "print") and has(ev, "overflow") and r.chaos == 1,
		"scope: shipping early is refused with what is missing; the turn prints a ticket onto a full tray (chaos)")
	r = fresh("scope", true)
	r.act(T, "scan")
	check(r.known.size() == 3 and r.turns == 0 and r.context == 3, "scope: scan tags the tray for 1 Context, no turn")
	ev = r.act(B, "rootcause")
	check(r.tray == ["credits", "savequit"] and r.context == 1 and not has(ev, "overflow"),
		"scope: Blitzo's root cause clears both stapler extras at once (2 Context)")
	ev = r.act(V, "park", 0)
	check(not ev.is_empty() and r.mistakes == 1 and "credits" in r.deck and "We need that" in r.message,
		"scope: parking something that must ship is a mistake and it comes back")
	r = fresh("scope", true)
	ev = r.act(C, "build", 0)
	check(r.mistakes == 1 and "stapler" in r.tray and not "stapler" in r.built, "scope: building an extra wastes the turn; it stays on the tray")
	ev = r.act(C, "sweep")
	check("credits" in r.built and r.known.size() >= 3, "scope: Fable's sweep builds every must-ship ticket on the tray and tags the rest")
	r = fresh("scope", true)
	r.act(V, "freeze")
	check(r.deck.size() == 6 and r.freeze == 1, "scope: a freeze stops the printer on its own turn")
	r.act(K, "coffee")
	check(r.deck.size() == 6 and r.freeze == 0, "scope: ...and the next")
	r.act(T, "ship")
	check(r.deck.size() == 5, "scope: then it prints again")
	var best := solve("scope")
	check(best > 0 and best <= 11, "scope: fastest possible win is %d turns of %d" % [best, r.deadline()])
	check(lose_by("scope", [[C, "build", 0], [K, "coffee", -1]]) == Rules.DEADLINES.scope, "scope: building everything the printer asks for loses on the deadline")
	# Torque's scanner stays on: one scan tags the tray and every ticket printed after it.
	r = fresh("scope", true)
	r.act(T, "scan")
	r.act(K, "coffee")
	r.act(V, "park", 0)
	var untagged: Array = r.tray.filter(func(id): return not id in r.known)
	check(r.tray.size() >= 3 and untagged.is_empty(), "scope: tickets printed after the scan arrive tagged (untagged: %s)" % str(untagged))
	check(not r.find_action(T, "scan").enabled, "scope: there is nothing left to pay a second scan for")
	# Fable's sweep in the Hydra fight: its fix is labelled, so it does not wear off before Torque signs.
	r = fresh("drift", true)
	r.outage = 0
	r.act(C, "sweep")
	var passed := burn(r)
	check(passed == 4, "drift: the test really let four turns pass (%d)" % passed)
	check(r.heads[1].state == "fixed", "drift: a swept fix holds without Verify (state %s after four turns)" % r.heads[1].state)
	r = fresh("drift", true)
	r.outage = 0
	r.act(T, "scan")
	r.act(C, "rewire", 1)
	burn(r)
	check(r.heads[1].state == "drift", "drift: ...while a plain rewire still wears off")
	check(solve("scope", false) > 0, "scope: still winnable without Fable's sweep (the team, not the upgrade)")
	cues_and_dead_ends()

## What the scan puts on the buttons, and the game knowing when an incident can no longer be closed.
func cues_and_dead_ends() -> void:
	var r := fresh("patty")
	check(r.cue(B, "glint", 0).is_empty(), "cue: nothing on the buttons before a scan")
	r.act(T, "scan")
	check(r.cue(B, "glint", 0) == ["Scan: this one", true] and r.cue(B, "glint", 1)[1] == false and r.cue(C, "sear", 1)[1] == true,
		"cue: after the scan each patty job says whether it is the right patty")
	r = fresh("drift")
	r.act(T, "scan")
	check(r.cue(V, "pin", 0) == ["Scan: yours", true] and r.cue(V, "pin", 2) == ["Scan: needs Blitzo", false],
		"cue: after the scan each head job names the fox it needs (%s)" % str(r.cue(V, "pin", 2)))
	r = fresh("scope", true)
	check(r.cue(C, "build", 0).is_empty(), "cue: an untagged ticket says nothing")
	r.act(T, "scan")
	var must_at := -1
	var extra_at := -1
	for i in r.visible_tray().size():
		if Rules.TICKETS[r.visible_tray()[i]].must:
			must_at = i
		else:
			extra_at = i
	check(must_at >= 0 and r.cue(C, "build", must_at) == ["MUST SHIP", true] and r.cue(V, "park", must_at) == ["MUST SHIP", false],
		"cue: a tagged must-ship ticket is right to build and wrong to park")
	check(extra_at < 0 or r.cue(V, "park", extra_at) == ["NOBODY ASKED", true], "cue: a tagged extra is right to park")
	# Dead ends: never called on a fresh incident, called once the jobs left outnumber the turns.
	for enc in ["patty", "drift", "scope"]:
		r = fresh(enc, enc == "scope")
		check(not r.hopeless(), "dead end: a fresh %s incident is not called hopeless" % enc)
	r = fresh("patty")
	r.act(T, "scan")
	r.turns = Rules.DEADLINES.patty - 3          # four jobs left, three turns
	check(r.hopeless(), "dead end: four patty jobs and three turns is called")
	r.turns = Rules.DEADLINES.patty - 4
	check(not r.hopeless(), "dead end: four patty jobs and four turns is not")
	# Agreement with the full search: wherever the game says hopeless, no line wins.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var called := 0
	var wrong := 0
	for enc in ["patty", "drift"]:
		for game in 60:
			r = fresh(enc)
			while not r.over():
				var menu: Array = []
				for fox in 5:
					for a in r.actions(fox):
						if a.enabled:
							menu.append([fox, a])
				var pick: Array = menu[rng.randi() % menu.size()]
				r.act(pick[0], pick[1].id, pick[1].target)
				if not r.over() and r.hopeless() and r.turns_left() <= 4:
					called += 1
					if solve_from(r) > 0:
						wrong += 1
	check(called > 0 and wrong == 0, "dead end: %d states called hopeless in random play, %d of them still winnable" % [called, wrong])

## Every enabled action takes exactly the Context and turn its button says (plus a meeting the
## mess calls, which the events name).
func costs_are_true() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261213
	var acts := 0
	var wrong := 0
	for game in 600:
		var enc: String = ["patty", "drift", "scope"][game % 3]
		var r := fresh(enc, enc == "scope")
		var guard := 0
		while not r.over() and guard < 80:
			guard += 1
			var menu: Array = []
			for fox in 5:
				for a in r.actions(fox):
					if a.enabled:
						menu.append([fox, a])
			if menu.is_empty():
				wrong += 1
				break
			var pick: Array = menu[rng.randi() % menu.size()]
			var a: Dictionary = pick[1]
			var c0 := r.context
			var t0 := r.turns
			var ev := r.act(pick[0], a.id, a.target)
			acts += 1
			var drains := ev.filter(func(e): return e.t == "mess_sync" or e.t == "sync").size()
			var want: int = c0 - a.cost + a.get("gain", 0)
			var pay: int = Rules.PAYDAY_CONTEXT if has(ev, "fable_return") else 0
			var ends: Array = [mini(Rules.MAX_CONTEXT, maxi(0, want - drains) + pay), maxi(0, mini(Rules.MAX_CONTEXT, want + pay) - drains)]
			if ev.is_empty() or r.turns - t0 != int(a.turn) or not r.context in ends:
				wrong += 1
		if not r.over():
			wrong += 1
	check(wrong == 0, "true costs: %d random actions over 600 games each took the Context and turn on the button, and every game ended" % acts)

func saves() -> void:
	var r := fresh("drift")
	r.act(C, "rewire", 1); r.act(T, "scan"); r.act(V, "pin", 0)
	var d := r.to_dict()
	var text := var_to_str(d)
	var back := Rules.new()
	var ok := back.from_dict(str_to_var(text))
	check(ok and var_to_str(back.to_dict()) == text and back.outage == 2 and back.heads[0].state == "fixed",
		"save: a shift saved mid-outage reloads turn for turn (outage 2, Logo fixed, Context %d, chaos %d)" % [back.context, back.chaos])
	back.from_dict(str_to_var(text))
	check(back.outage == 2 and back.turns == r.turns, "save: reloading twice ticks nothing")
	var e1 := var_to_str(r.act(B, "tape", 1))
	var e2 := var_to_str(back.act(B, "tape", 1))
	check(e1 == e2 and var_to_str(r.to_dict()) == var_to_str(back.to_dict()), "save: the reloaded shift plays on exactly like the original")
	check(not Rules.new().from_dict({"enc": "patty"}) and not Rules.new().from_dict({}), "save: a damaged save is refused, not half-loaded")

func key(r: Rules) -> String:
	var d := r.to_dict()
	d.erase("message"); d.erase("mistakes")
	d["chaos"] = d.chaos % Rules.SYNC_EVERY
	for h in d.heads:
		h.erase("splits")
	d.erase("known"); d.erase("parked")
	return var_to_str(d)

## Fewest turns to win from a fresh start (breadth first over every enabled action), or -1.
func solve(enc: String, sweep := true) -> int:
	return solve_from(fresh(enc, enc == "scope"), sweep)

func solve_from(first: Rules, sweep := true) -> int:
	var frontier: Array = [first.to_dict()]
	var seen := {key(first): true}
	var r := Rules.new()
	var best := -1
	while not frontier.is_empty():
		var next: Array = []
		for d in frontier:
			for fox in 5:
				r.from_dict(d)
				for a in r.actions(fox):
					if not a.enabled or (a.id == "sweep" and not sweep):
						continue
					r.from_dict(d)
					r.act(fox, a.id, a.target)
					if r.outcome == "won":
						best = r.turns if best < 0 else mini(best, r.turns)
					elif r.outcome == "":
						var k := key(r)
						if not seen.has(k):
							seen[k] = true
							next.append(r.to_dict())
		if best >= 0:
			return best
		frontier = next
	return best

## Plays the first enabled action from `prefer` every turn; returns the turn it lost on (-1 if it didn't).
func lose_by(enc: String, prefer: Array) -> int:
	var r := fresh(enc, enc == "scope")
	var guard := 0
	while not r.over() and guard < 60:
		guard += 1
		var did := false
		for p in prefer:
			if not r.act(p[0], p[1], p[2]).is_empty():
				did = true
				break
		if not did:
			return -1
	return r.turns if r.outcome == "lost" else -1
