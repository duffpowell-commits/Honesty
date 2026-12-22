extends SceneTree
## Rules of the five encounters, with no scene at all.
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
	green()
	drift()
	backlog()
	scope()
	costs_are_true()
	tutorial_words()
	saves()
	reynard_fixes()
	print("EPISODE RULES PASS" if failed == 0 else "EPISODE RULES FAIL (%d)" % failed)
	quit(1 if failed else 0)

func patty() -> void:
	var r := fresh("patty")
	check(r.act(V, "brief").is_empty() and r.find_action(V, "brief").note == "Look first",
		"patty: nothing but the scan is open before Torque scans")
	check(has(r.act(T, "scan"), "scan") and r.turns == 0 and r.context == 4 and r.cues().size() == 3,
		"patty: the scan is free (no Focus, no turn) and names who fixes what")
	# The prototype's winning line, number for number (desk.gd): brief, glint, [sync], sear, coffee, verify.
	var trace: Array = []
	for step in [[V, "brief", -1], [B, "glint", 0], [C, "sear", 1], [K, "coffee", -1], [T, "verify", -1]]:
		r.act(step[0], step[1], step[2])
		trace.append([r.turns, r.context])
	check(trace == [[1, 3], [2, 1], [3, 0], [4, 2], [5, 1]] and r.outcome == "won" and r.quality() == 2,
		"patty: the prototype's economy holds (turn, Focus): %s, won on turn 5 of 7" % str(trace))
	r = fresh("patty")
	r.act(T, "scan")
	var ev := r.act(T, "verify")
	check(has(ev, "lesson") and r.turns == 0 and r.context == 4 and "Checked against what?" in r.message,
		"patty: Verify before the brief is the free lesson (no Focus, no turn)")
	ev = r.act(B, "glint", 1)
	check("Every third mess costs" in r.message, "patty: the first wrong move says what a mess does")
	check(has(ev, "chaos") and r.turns == 1 and r.context == 3 and r.chaos == 1 and not r.made[0] and r.mistakes == 1,
		"patty: glinting the cooked patty costs the turn and the Focus, adds chaos, makes no cue")
	r.act(V, "brief"); r.act(B, "glint", 0); r.act(K, "coffee")
	check(r.find_action(T, "verify").enabled and not r.find_action(B, "glint", 0).enabled,
		"patty: a made cue reads Done; Torque has something to sign")
	r.act(T, "verify")
	check(r.quality() == 1 and not r.find_action(T, "verify").enabled and r.find_action(T, "verify").note == "Nothing new to check",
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
		"drift: Claude freezes on his first assignment: no turn, no Focus, nothing rewired, 3 turns offline")
	check(not r.find_action(C, "rewire").enabled and "Back in 3 turns" in r.find_action(C, "rewire").note,
		"drift: offline Claude has one closed button that says when he is back")
	r.act(T, "scan")
	check(r.outage == 3 and r.turns == 0 and r.context == 3, "drift: a scan costs 1 Focus, no turn, and does not tick the outage")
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
		"drift: payday brings Focus with it, so Fable can afford his own sweep (Focus %d)" % r.context)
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
		"drift: the wrong fox costs the turn and the Focus and splits the head")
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
	check(r.known.size() == 3 and r.turns == 0 and r.context == 3, "scope: scan tags the tray for 1 Focus, no turn")
	ev = r.act(B, "rootcause")
	check(r.tray == ["credits", "savequit"] and r.context == 1 and not has(ev, "overflow"),
		"scope: Blitzo's root cause clears both stapler extras at once (2 Focus)")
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
	check(r.cue(B, "glint", 0) == ["Torque: this one", true] and r.cue(B, "glint", 1)[1] == false and r.cue(C, "sear", 1)[1] == true,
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
	for enc in ["patty", "green", "drift", "backlog", "scope"]:
		r = fresh(enc, enc in ["backlog", "scope"])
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
	for enc in ["patty", "green", "drift", "backlog"]:
		for game in 60:
			r = fresh(enc, enc == "backlog")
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
		var enc: String = ["patty", "green", "drift", "backlog", "scope"][game % 5]
		var r := fresh(enc, enc in ["backlog", "scope"])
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
			var drains := ev.filter(func(e): return e.t in ["mess_sync", "sync", "drain"]).size()
			var want: int = c0 - a.cost + a.get("gain", 0)
			var pay: int = Rules.PAYDAY_CONTEXT if has(ev, "fable_return") else 0
			pay += Rules.WAVE_CONTEXT if has(ev, "wave") else 0
			var ends: Array = [mini(Rules.MAX_CONTEXT, maxi(0, want - drains) + pay), maxi(0, mini(Rules.MAX_CONTEXT, want + pay) - drains)]
			if ev.is_empty() or r.turns - t0 != int(a.turn) or not r.context in ends:
				wrong += 1
		if not r.over():
			wrong += 1
	check(wrong == 0, "true costs: %d random actions over 600 games each took the Focus and turn on the button, and every game ended" % acts)

func saves() -> void:
	var r := fresh("drift")
	r.act(C, "rewire", 1); r.act(T, "scan"); r.act(V, "pin", 0)
	var d := r.to_dict()
	var text := var_to_str(d)
	var back := Rules.new()
	var ok := back.from_dict(str_to_var(text))
	check(ok and var_to_str(back.to_dict()) == text and back.outage == 2 and back.heads[0].state == "fixed",
		"save: a shift saved mid-outage reloads turn for turn (outage 2, Logo fixed, Focus %d, chaos %d)" % [back.context, back.chaos])
	back.from_dict(str_to_var(text))
	check(back.outage == 2 and back.turns == r.turns, "save: reloading twice ticks nothing")
	var e1 := var_to_str(r.act(B, "tape", 1))
	var e2 := var_to_str(back.act(B, "tape", 1))
	check(e1 == e2 and var_to_str(r.to_dict()) == var_to_str(back.to_dict()), "save: the reloaded shift plays on exactly like the original")
	check(not Rules.new().from_dict({"enc": "patty"}) and not Rules.new().from_dict({}), "save: a damaged save is refused, not half-loaded")
	# A save written by the three-incident build (b7ddb74) has none of the new fields. It still loads.
	var old := r.to_dict()
	for f in ["checks", "stamped", "mobs", "wave", "mob_seq", "arrived"]:
		old.erase(f)
	back = Rules.new()
	check(back.from_dict(old) and back.enc == "drift" and back.outage == r.outage and back.turns == r.turns and back.checks.size() == Rules.CHECKS.size(),
		"save: a mid-incident save from the three-incident build still loads, turn for turn")
	for enc in ["green", "backlog"]:
		r = fresh(enc, enc == "backlog")
		r.act(T, "scan")
		if enc == "green":
			r.act(B, "break", 1); r.act(B, "stamp")
		else:
			r.act(B, "rootcause"); r.act(T, "verify"); r.act(K, "coffee")
		text = var_to_str(r.to_dict())
		back = Rules.new()
		ok = back.from_dict(str_to_var(text))
		var a1 := var_to_str(r.act(K, "coffee"))
		var a2 := var_to_str(back.act(K, "coffee"))
		check(ok and a1 == a2 and var_to_str(r.to_dict()) == var_to_str(back.to_dict()), "save: %s reloads and plays on exactly like the original" % enc)

## False Green: the board says everything passed. Two of the four passes tested nothing.
func green() -> void:
	var r := fresh("green")
	check(r.checks == ["green", "green", "green", "green"] and r.deadline() == Rules.DEADLINES.green and not r.over(),
		"green: it starts looking finished: four green lights, and it is not won")
	check(r.cue(B, "break", 1).is_empty(), "green: no evidence on the buttons before Torque reads it")
	var ev := r.act(T, "scan")
	check(has(ev, "scan") and r.turns == 0 and r.context == 4 and r.cues().size() == 4,
		"green: reading the evidence is free (no Focus, no turn) and covers all four lights")
	check(r.cue(B, "break", 1)[0] == "0 checks ran" and r.cue(B, "break", 1)[1] == null and r.cue(B, "break", 0)[1] == null,
		"green: the buttons show evidence, not the answer (%s)" % str(r.cue(B, "break", 1)))
	check(not r.find_action(V, "pin", 0).enabled and r.find_action(V, "pin", 0).note == "Nothing’s red yet" and not r.find_action(T, "verify").enabled,
		"green: nothing to fix or re-run until a pass has been shown to fail")
	# The tempting one: it is free, and it is wrong.
	var stamp := r.find_action(B, "stamp")
	check(stamp.enabled and stamp.cost == 0 and stamp.turn, "green: Blitzo can stamp the green board for no Focus")
	ev = r.act(B, "stamp")
	check(has(ev, "chaos") and r.mistakes == 1 and r.turns == 1 and r.context == 4 and r.outcome == "" and r.stamped == 1 and "light bulb" in r.message,
		"green: stamping a green board passes nothing: a turn gone, chaos, and Torque says why")
	ev = r.act(B, "break", 0)
	check(r.checks[0] == "green" and r.mistakes == 2 and r.chaos == 2 and r.context == 3,
		"green: breaking a pass that had real evidence is a wrong call")
	ev = r.act(B, "break", 1)
	check(r.checks[1] == "red" and r.mistakes == 2 and has(ev, "work") and "Found the bug" in r.message,
		"green: breaking a pass that ran no checks turns it an honest red")
	check(not r.find_action(B, "break", 1).enabled and r.find_action(V, "pin", 1).enabled and r.find_action(C, "wire", 1).enabled,
		"green: a red light is off the break menu and on the fix menus")
	check(r.cue(C, "wire", 1)[0] == "Bug: never wired up", "green: the bug report says what the red one needs (%s)" % str(r.cue(C, "wire", 1)))
	r.act(K, "coffee")
	ev = r.act(V, "pin", 1)
	check(r.checks[1] == "red" and r.mistakes == 3, "green: the wrong fox on a red light fixes nothing")
	ev = r.act(C, "wire", 1)
	check(r.checks[1] == "fixed" and r.outcome == "" and r.find_action(T, "verify").enabled, "green: the right fox fixes it; fixed is not proven")
	r.act(K, "coffee")
	ev = r.act(T, "verify")
	check(r.checks[1] == "proven" and has(ev, "verify") and r.outcome == "", "green: Torque's re-run proves one; one fake pass is still up there")
	# The clean line: read, break two, fix two, re-run.
	r = fresh("green")
	r.act(T, "scan")
	for step in [[B, "break", 1], [B, "break", 2], [C, "wire", 1], [V, "pin", 2], [K, "coffee", -1], [T, "verify", -1]]:
		r.act(step[0], step[1], step[2])
	check(r.outcome == "won" and r.turns == 6 and r.mistakes == 0 and r.checks == ["green", "proven", "proven", "green"],
		"green: break two, fix two, coffee, re-run wins on turn %d of %d with no wrong calls" % [r.turns, r.deadline()])
	var best := solve("green")
	check(best == 6, "green: fastest possible win is %d turns of %d" % [best, r.deadline()])
	check(lose_by("green", [[B, "stamp", -1]]) == Rules.DEADLINES.green, "green: stamping it every turn loses on the deadline")

## Backlog Wave: three waves of what was put off. Ticks multiply, the Leech drinks, the Brute makes a mess.
func backlog() -> void:
	var r := fresh("backlog", true)
	check(r.wave == 0 and r.kinds() == ["tick", "tick"] and r.deadline() == Rules.DEADLINES.backlog, "backlog: wave one is two Ticket Ticks")
	var ev := r.act(T, "verify")
	check(has(ev, "wave_fail") and r.wave == 0 and r.turns == 1 and "Not signing" in r.message, "backlog: Torque won't sign a wave that is still crawling")
	check(r.count("tick") == 3 and has(ev, "tick_dup"), "backlog: two or more Ticks file a duplicate at the end of the turn")
	r.act(V, "park", r.first("tick")); r.act(B, "stamp", r.first("tick"))
	check(r.count("tick") == 3 and r.mistakes == 0, "backlog: one at a time doesn't catch up with three (still %d)" % r.count("tick"))
	r = fresh("backlog", true)
	r.act(B, "stamp", 0)
	check(r.count("tick") == 1 and r.turns == 1, "backlog: a lone Tick has nobody to duplicate with")
	r.act(C, "build", 0)
	check(r.mobs.is_empty() and r.outcome == "", "backlog: clearing the wave is not closing it")
	var before := r.context
	ev = r.act(T, "verify")
	check(has(ev, "wave") and r.wave == 1 and r.kinds() == ["leech", "tick", "tick"] and r.context == mini(4, before - 1 + Rules.WAVE_CONTEXT),
		"backlog: Torque signs the clear wave; the next arrives and the team gets %d Focus back" % Rules.WAVE_CONTEXT)
	check(r.count("tick") == 2, "backlog: a wave does nothing on the turn it arrives")
	# The Leech.
	var c0 := r.context
	ev = r.act(K, "coffee")
	check(has(ev, "drain") and r.context == mini(4, c0 + 2) - 1, "backlog: the Leech drinks one Focus at the end of every turn")
	ev = r.act(B, "stamp", r.first("leech"))
	check(r.count("leech") == 1 and r.mistakes == 1, "backlog: the wrong fox on the Leech is a wrong call")
	ev = r.act(V, "park", r.first("leech"))
	check(r.count("leech") == 0 and not has(ev, "drain"), "backlog: Vig cuts the thread and the drinking stops")
	# Root cause.
	r = fresh("backlog", true)
	r.act(T, "scan")
	check(r.context == 3 and r.turns == 0 and r.cue(B, "rootcause", -1) == ["Scan: every Tick at once", true] and r.cue(B, "stamp", 0)[1] == null,
		"backlog: the scan costs 1 Focus, no turn, and says what each job reaches")
	ev = r.act(B, "rootcause")
	check(r.mobs.is_empty() and r.context == 1 and r.turns == 1, "backlog: Blitzo's root cause clears every Tick at once (2 Focus)")
	r.act(T, "verify")
	check(r.scanned and r.cue(V, "park", r.first("leech")) == ["Scan: yours", true] and r.cue(C, "build", r.first("leech")) == ["Scan: needs Vig", false],
		"backlog: the scanner stays on for the waves that follow")
	# The Brute.
	r = fresh("backlog", true)
	r.wave = 2
	r.spawn()
	check(r.kinds() == ["brute", "leech", "tick", "tick"] and r.mobs[0].size == Rules.BRUTE_SIZE, "backlog: wave three is the Brute, a Leech and two Ticks")
	var chaos0 := r.chaos
	ev = r.act(V, "park", r.first("leech"))
	check(has(ev, "brute_drop") and r.chaos == chaos0 + 1, "backlog: the Brute drops a mess every turn it stands")
	ev = r.act(C, "build", r.first("brute"))
	check(r.mobs[r.first("brute")].size == Rules.BRUTE_SIZE - 1 and r.mistakes == 0, "backlog: Fable's build takes one layer off the Brute")
	ev = r.act(B, "stamp", r.first("brute"))
	check(r.mistakes == 1 and r.count("brute") == 1, "backlog: stamping the Brute is a wrong call")
	r.context = 4
	ev = r.act(C, "sweep")
	check(r.count("brute") == 0 and r.context <= 2, "backlog: Fable's sweep takes the whole pile (2 Focus)")
	check(not fresh("backlog", false).actions(C).any(func(a): return a.id == "sweep"), "backlog: no sweep without the upgrade")
	check(r.count("tick") <= Rules.TICK_CAP, "backlog: Ticks stop at %d; past that they spill as chaos" % Rules.TICK_CAP)
	var best := solve("backlog")
	check(best > 0 and best <= Rules.DEADLINES.backlog - 3, "backlog: fastest possible win is %d turns of %d" % [best, Rules.DEADLINES.backlog])
	check(solve("backlog", false) > 0, "backlog: still winnable without Fable's sweep")
	check(lose_by("backlog", [[K, "coffee", -1], [T, "verify", -1]]) == Rules.DEADLINES.backlog, "backlog: coffee and wishful signing lose on the deadline")

func key(r: Rules) -> String:
	var d := r.to_dict()
	d.erase("message"); d.erase("mistakes")
	d["chaos"] = d.chaos % Rules.SYNC_EVERY
	for h in d.heads:
		h.erase("splits")
	d.erase("known"); d.erase("parked"); d.erase("stamped"); d.erase("mob_seq")
	for m in d.mobs:
		m.erase("id")
	return var_to_str(d)

## Fewest turns to win from a fresh start (breadth first over every enabled action), or -1.
func solve(enc: String, sweep := true) -> int:
	return solve_from(fresh(enc, enc in ["backlog", "scope"]), sweep)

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
	var r := fresh(enc, enc in ["backlog", "scope"])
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


## Reynard's #12 play (Dec 13): three UI fixes, none of which changes a rule.
func reynard_fixes() -> void:
	# 1. Menu slots stay put: using one option never moves another into its place.
	var r := fresh("green")
	r.act(T, "scan")
	var slots := func(fox: int) -> Array:
		return r.actions(fox).map(func(a): return [a.id, a.target, a.label])
	var before := {V: slots.call(V), B: slots.call(B), C: slots.call(C)}
	r.act(B, "break", 1)       # a fake pass turns red
	r.act(K, "coffee")
	r.act(B, "break", 2)       # the other fake (Studio logo) turns red
	r.act(K, "coffee")
	r.act(C, "wire", 1)        # Save button fixed
	var after := {V: slots.call(V), B: slots.call(B), C: slots.call(C)}
	check(before == after, "fix 1: every fox's options keep their slots as lights change (Vig, Blitzo, Claude)")
	check(not r.find_action(B, "break", 1).enabled and r.find_action(B, "break", 1).note == "Fixed: needs a re-run"
		and r.find_action(V, "pin", 2).enabled and not r.find_action(C, "wire", 1).enabled and not r.find_action(V, "pin", 3).enabled,
		"fix 1: a spent option stays in its slot, switched off and saying why (%s)" % r.find_action(B, "break", 1).note)
	check(r.mistakes == 0, "fix 1: the same right moves as before, no rule changed (%d wrong calls)" % r.mistakes)
	check(r.find_action(C, "wire", 1).note == "Fixed: needs a re-run" and r.find_action(V, "pin", 1).note == "Fixed: needs a re-run"
		and r.find_action(C, "wire", 0).note == "Not red",
		"fix 1b: a fixed light reads Fixed on every fox's menu, an untouched one Not red (%s)" % r.find_action(C, "wire", 1).note)
	# 2. Who fixes a red light is shown as soon as a light is red, before any wrong pick.
	var Episode = load("res://episode/episode.gd")
	var ep = Episode.new()
	ep.rules = fresh("green")
	ep.rules.act(T, "scan")
	var plain: String = ep.coach()
	ep.rules.act(B, "break", 1)
	var hint: String = ep.coach()
	check(ep.rules.mistakes == 0 and "wiring is Claude, a reference is Vig" in hint and not ("wiring is Claude" in plain),
		"fix 2: with no wrong pick yet, a red light brings the routing tip (%s)" % hint)
	ep.rules.act(V, "pin", 1)  # the wrong fox: one wrong call
	check(ep.rules.mistakes == 1 and "wiring is Claude, a reference is Vig" in ep.coach(), "fix 2: the tip stays after one wrong call")
	ep.free()
	# 3. The sync label counts what really sets the sync off.
	r = fresh("patty")
	r.act(T, "scan")
	var labels: Array = [r.sync_label()]
	r.act(V, "brief")
	labels.append(r.sync_label())
	r.act(B, "glint", 0)       # the scheduled sync fires at the end of turn 2
	labels.append(r.sync_label())
	r.act(C, "sear", 1)
	labels.append(r.sync_label())
	check(labels == ["meeting in\n2 turns", "meeting in\n1 turn", "meeting\nover", "3 more:\n-1 Focus"],
		"fix 3: the scheduled sync counts down by turn and shows done when it fires: %s" % str(labels))
	r = fresh("green")
	var chaos_labels: Array = []
	for k in 4:
		chaos_labels.append(r.sync_label())
		r.act(B, "stamp")      # a wrong call: one chaos, one turn
	check(chaos_labels == ["3 more:\n-1 Focus", "2 more:\n-1 Focus", "1 more:\n-1 Focus", "3 more:\n-1 Focus"],
		"fix 3: the mess sync counts chaos, not turns, and starts over when it fires: %s" % str(chaos_labels))

## Whatever order the player does things in, what the foxes say is true of the table, and it is the reason for the
## tap the guide box asks for (Codex on PR 31: marking COOKED before the plan got "nobody's marked it yet").
func tutorial_words() -> void:
	var ep = load("res://episode/episode.gd").new()
	var hud = load("res://episode/hud.gd").new()
	var frontier: Array = [fresh("patty").to_dict()]
	var seen := {}
	var wrong := {}
	var keys := {}
	var states := 0
	while not frontier.is_empty():
		var d: Dictionary = frontier.pop_back()
		ep.rules = Rules.new()
		ep.rules.from_dict(d)
		var r: Rules = ep.rules
		states += 1
		ep.stats = ep.fresh_stats()
		hud.rules = r
		hud.mode = "foxes"
		var tap: String = hud._next_tap().get("key", "")
		var key: String = ep.why_key()
		keys[key] = true
		var marked: int = r.made.count(true)
		var line: String = ep.resume_line()
		if r.scanned:
			var want: String = {"fox0": "plan", "fox1": "raw", "fox2": "check", "fox3": "cooked", "fox4": "coffee"}.get(tap, "?")
			if not key.begins_with(want):
				wrong["%s said while the guide asks for %s" % [key, tap]] = true
			if (marked > 0) != ("%d of 2 marked" % marked in line) and not r.brief:
				wrong["%d marked and coming back says: %s" % [marked, line]] = true
			if r.brief and not "%d of 2 marked, %d checked" % [marked, r.verified.count(true)] in line:
				wrong["the count is off coming back: " + line] = true
			if (r.context == 0) != ("out of focus" in line):
				wrong["Focus %d and coming back says: %s" % [r.context, line]] = true
			if marked > 0 and key in ["plan", "raw"]:
				wrong["asks where to start with %d marked" % marked] = true
			if r.context == 0 and not (marked == 2 and r.brief) and key != "coffee_early":
				wrong["no Focus before both marks and the reason is " + key] = true
		for fox in 5:
			for a in r.actions(fox):
				if not a.enabled:
					continue
				var n := Rules.new()
				n.from_dict(d)
				n.act(fox, a.id, a.target)
				var id := str([n.scanned, n.brief, n.made, n.verified, n.context, n.turns])
				if not n.over() and not seen.has(id):
					seen[id] = true
					frontier.append(n.to_dict())
	check(wrong.is_empty() and states > 60, "tutorial: what is said is true in all %d states of the puzzle (%s)" % [states, str(wrong.keys())])
	for k in ep.WHY:
		check(keys.has(k), "tutorial: the reason '%s' can come up" % k)
	hud.free()
	ep.free()
