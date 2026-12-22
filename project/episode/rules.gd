extends RefCounted
## Encounter rules for the Slop Wars episode. Pure state: no nodes, no clock, no dice.
## Five encounters (patty, green, drift, backlog, scope) share one team resource (Context, the prototype's Focus), a turn deadline and
## the studio's running chaos count. The patty numbers are the tested prototype's (desk.gd): four
## Context, a job costs one, coffee gives two back for a turn, the sync on turn two costs one, seven
## turns. There is no hit-point bar anywhere: you lose to the deadline.
##
##   var r := Rules.new()
##   r.start("patty")
##   for a in r.actions(Rules.TORQUE): ...      # what a fox can do now, with its true cost
##   var events := r.act(Rules.TORQUE, "scan")  # what happened, for the stage to show
##   r.to_dict() / r.from_dict(d)               # save and resume, turn for turn

const VIG := 0
const BLITZO := 1
const TORQUE := 2
const CLAUDE := 3
const COFFEE := 4
const MAX_CONTEXT := 4
const PAYDAY_CONTEXT := 2
const DEADLINES := {"patty": 8, "green": 9, "drift": 10, "backlog": 16, "scope": 14}
const SYNC_EVERY := 3      # every third point of chaos the mess calls a meeting: one Context gone
const OUTAGE_TURNS := 3
const REGROW_AFTER := 2    # turns an unverified fix lasts
const TAPE_TURNS := 3
const TRAY := 3            # tickets the tray shows (and holds without spilling)
const PATTIES := ["RAW", "COOKED"]
## False Green: four passes on the build board. `fake` ones tested nothing; `fox` is who can fix it.
const CHECKS := [
	{"name": "Patty labels", "fake": false, "fox": -1, "evidence": "12 checks ran", "detail": "12 checks ran, on both patties.", "bug": ""},
	{"name": "Save button", "fake": true, "fox": CLAUDE, "evidence": "0 checks ran", "detail": "0 checks ran. All of them passed.", "bug": "never wired up"},
	{"name": "Studio logo", "fake": true, "fox": VIG, "evidence": "Matched itself", "detail": "Compared the logo to itself. A match.", "bug": "no real reference"},
	{"name": "Lunch", "fake": false, "fox": -1, "evidence": "Blitzo ate one", "detail": "Blitzo ate one. Blitzo is fine.", "bug": ""},
]
## Backlog Wave: what crawls out, wave by wave. Each kind is one of the morning's troubles again:
## Ticks pile up like the printer's tray, the Leech is a meeting that never ends, the Brute makes
## the mess an untaped Hydra head did.
const WAVES := [["tick", "tick"], ["leech", "tick", "tick"], ["brute", "leech", "tick", "tick"]]
const MOB_NAMES := {"tick": "Ticket Tick", "leech": "Focus Leech", "brute": "Backlog Brute"}
const TICK_CAP := 4        # Ticks on the floor; past that a duplicate spills as chaos
const BRUTE_SIZE := 3      # layers of old tickets
const WAVE_CONTEXT := 2    # a signed-off wave gives the team its breath back
const HEADS := [
	{"name": "Logo Drift", "hint": "Wrong emblem. Three slit eyes.", "fox": VIG, "needs": "the real reference: Vig"},
	{"name": "Button Drift", "hint": "SAVE quits. QUIT saves.", "fox": CLAUDE, "needs": "rewiring: Claude"},
	{"name": "Green Drift", "hint": "Passes everything. Tested nothing.", "fox": BLITZO, "needs": "a real bug report: Blitzo"},
]
const TICKETS := {
	"credits": {"title": "Credits line missing", "must": true, "short": "credits"},
	"savequit": {"title": "SAVE button says QUIT", "must": true, "short": "save button"},
	"labels": {"title": "Patty labels: RAW / COOKED", "must": true, "short": "patty labels"},
	"stapler": {"title": "Multiplayer stapler", "must": false, "short": "stapler"},
	"matchmaking": {"title": "Stapler matchmaking", "must": false, "short": "matchmaking"},
	"biglogo": {"title": "Make the logo bigger", "must": false, "short": "bigger logo"},
	"battlepass": {"title": "Coffee machine battle pass", "must": false, "short": "battle pass"},
	"darkmode": {"title": "Dark mode for the cabinet", "must": false, "short": "dark mode"},
	"onemore": {"title": "One more thing…", "must": false, "short": "one more thing"},
}
const MUSTS := ["credits", "savequit", "labels"]
const SCOPE_TRAY := ["stapler", "credits", "matchmaking"]
const SCOPE_DECK := ["savequit", "biglogo", "battlepass", "labels", "darkmode", "onemore"]

var enc := "patty"
var turns := 0
var context := MAX_CONTEXT
var chaos := 0
var scanned := false
var outcome := ""          # "" while playing, then "won" or "lost"
var message := ""
var mistakes := 0
# The gray patty incident
var brief := false
var made := [false, false]
var verified := [false, false]
# False Green
var checks: Array = []     # one per CHECKS: green (claimed) | red (shown to fail) | fixed | proven
var stamped := 0           # times Blitzo has stamped the board PASSED
# Drift Hydra
var heads: Array = []      # one per HEADS: {state: drift|fixed|verified, timer, tape, splits}
var outage := -1           # -1 not yet; 3..1 turns Claude is still offline; 0 back, as Fable
var fable := false
# Scope Creep
var tray: Array = []       # ticket ids waiting, oldest first; the first TRAY are on the tray
var deck: Array = []       # ticket ids the printer hasn't printed yet
var built: Array = []
var parked: Array = []
var known: Array = []      # ticket ids Torque has tagged
var freeze := 0
# Backlog Wave
var mobs: Array = []       # what is on the floor: {id, kind, size}
var wave := 0
var mob_seq := 0           # ids handed out so far, so the stage can tell one Tick from the next
var arrived := false       # a wave came in this turn: it does nothing until the next one

func start(encounter: String, chaos_in := 0, fable_in := false) -> void:
	enc = encounter
	turns = 0
	context = MAX_CONTEXT
	chaos = chaos_in
	scanned = false
	outcome = ""
	mistakes = 0
	brief = false
	made = [false, false]
	verified = [false, false]
	heads = []
	for h in HEADS.size():
		heads.append({"state": "drift", "timer": 0, "tape": 0, "splits": 0})
	outage = -1
	fable = fable_in
	tray = SCOPE_TRAY.duplicate()
	deck = SCOPE_DECK.duplicate()
	built = []
	parked = []
	known = []
	freeze = 0
	checks = []
	for c in CHECKS.size():
		checks.append("green")
	stamped = 0
	mobs = []
	wave = 0
	mob_seq = 0
	arrived = false
	if enc == "backlog":
		spawn()
	match enc:
		"patty": message = "Printer: LUNCH IS SERVED. ONE IS RAW. GUESS."
		"green": message = "Build board: ALL CHECKS PASSED. 0.0 seconds."
		"drift": message = "Torque: “It’s us.”"
		"backlog": message = "Vig: “That’s every ‘after lunch’ since nine o’clock.”"
		"scope": message = "Duff pokes his head in. “Who gave the printer a roadmap?”"

func deadline() -> int:
	return DEADLINES[enc]

func turns_left() -> int:
	return maxi(0, deadline() - turns)

func over() -> bool:
	return outcome != ""

func quality() -> int:
	return int(verified[0]) + int(verified[1])

func claude_name() -> String:
	return "Fable" if fable else "Claude"

func fox_name(fox: int) -> String:
	return ["Vig", "Blitzo", "Torque", claude_name()][fox]

func offline() -> bool:
	return enc == "drift" and outage > 0

func heads_in(state: String) -> int:
	var n := 0
	for h in heads:
		n += int(h.state == state)
	return n

func checks_in(state: String) -> int:
	return checks.count(state)

## Fake passes not yet proven honest.
func fakes_left() -> int:
	var n := 0
	for c in CHECKS.size():
		n += int(CHECKS[c].fake and checks[c] != "proven")
	return n

## Puts the current wave on the floor.
func spawn() -> void:
	mobs = []
	for kind in WAVES[wave]:
		_add_mob(kind)

func _add_mob(kind: String) -> Dictionary:
	mob_seq += 1
	var m := {"id": mob_seq, "kind": kind, "size": BRUTE_SIZE if kind == "brute" else 1}
	mobs.append(m)
	return m

func kinds() -> Array:
	return mobs.map(func(m): return m.kind)

func count(kind: String) -> int:
	return kinds().count(kind)

## Index of the first mob of that kind, or -1.
func first(kind: String) -> int:
	return kinds().find(kind)

func visible_tray() -> Array:
	return tray.slice(0, TRAY)

func musts_built() -> int:
	var n := 0
	for id in MUSTS:
		n += int(id in built)
	return n

## One line under the title: what winning takes.
func objective() -> String:
	match enc:
		"patty": return "One patty is raw, one is cooked, and they look the same. Mark them so nobody has to guess, before Blitzo eats one."
		"green": return "The board says everything passed. Find the passes that tested nothing, fix them, and have Torque re-run them."
		"backlog": return "Clear each wave, then have Torque sign it off. Ticks multiply, the Leech drinks Focus, the Brute makes a mess."
		"drift": return "Fix each head with the right fox, then have Torque verify it before the fix wears off."
		_: return "Build what must ship, clear the rest off the tray, then have Torque verify and ship."

## What the scan found, for the board. Empty until Torque has scanned.
func cues() -> Array:
	if not scanned and enc != "scope":
		return []
	match enc:
		"patty": return ["RAW gets the shine: Blitzo", "COOKED gets grill lines: Claude", "Torque checks both against Vig’s plan"]
		"green": return CHECKS.map(func(c): return c.name + ": " + c.detail)
		"drift": return HEADS.map(func(h): return h.name + " needs " + h.needs)
		"backlog": return ["Two or more Ticks file a duplicate every turn", "The Leech drinks 1 Focus every turn", "The Brute drops a mess every turn"]
	return []

## What the scan says about one job, for its button: [words, whether it is the right call].
## The second item is null when the words are evidence to weigh, not a verdict.
## Empty when nothing has been scanned or the scan has nothing to say about that job.
func cue(fox: int, id: String, target: int) -> Array:
	match enc:
		"green":
			if id == "break" and scanned and target >= 0:
				return [CHECKS[target].evidence, null]
			if id in ["pin", "wire"] and target >= 0:
				return ["Bug: " + CHECKS[target].bug, null]     # Blitzo's bug report, scan or no scan
			if id == "stamp" and scanned:
				return ["Evidence: none", false]
		"backlog":
			if not scanned:
				return []
			if id == "rootcause":
				return ["Scan: every Tick at once", true] if count("tick") >= 2 else ["Scan: just the one", null]
			if id == "sweep":
				return ["Scan: the whole pile", true]
			if target >= 0 and target < mobs.size():
				match mobs[target].kind:
					"tick":
						return ["Scan: the last one", true] if count("tick") == 1 else ["Scan: one of %d" % count("tick"), null]
					"leech":
						return ["Scan: yours", true] if fox == VIG else ["Scan: needs Vig", false]
					"brute":
						return ["Scan: one layer of %d" % mobs[target].size, null] if fox == CLAUDE else ["Scan: needs " + claude_name(), false]
		"patty":
			if scanned and id in ["glint", "sear"]:
				var right: bool = target == (0 if id == "glint" else 1)
				return ["Torque: this one" if right else "Torque: not this one", right]
		"drift":
			if scanned and id in ["pin", "stamp", "rewire"] and target >= 0:
				var right: bool = HEADS[target].fox == fox
				return ["Scan: yours" if right else "Scan: needs " + fox_name(HEADS[target].fox), right]
		"scope":
			var shown := visible_tray()
			if id in ["build", "park"] and target >= 0 and target < shown.size() and shown[target] in known:
				var must: bool = TICKETS[shown[target]].must
				return ["MUST SHIP" if must else "NOBODY ASKED", must == (id == "build")]
	return []

## True when no line of play can still close this incident, so the game can say so instead of
## letting the turns run out. Never true for a state that can still be won: a count of the
## jobs left comes first, and an exact search only when three or fewer turns remain (it is
## small then, and gives up in favour of "still possible" if it grows).
func hopeless() -> bool:
	if over():
		return false
	if _least_turns() > turns_left():
		return true
	if turns_left() > 3:
		return false
	var budget := [700]
	return not _can_win(to_dict(), {}, budget) and budget[0] > 0

## The fewest turns any line needs from here: the jobs still to do, plus the coffee to pay for them.
func _least_turns() -> int:
	var jobs := 0
	var wait := 0
	match enc:
		"patty":
			jobs = int(not brief) + int(not made[0]) + int(not made[1]) + int(verified != [true, true])
		"green":
			for c in CHECKS.size():
				if CHECKS[c].fake:
					jobs += {"green": 2, "red": 1}.get(checks[c], 0)
			jobs += int(fakes_left() > 0)
		"backlog":
			jobs = int(count("tick") > 0) + int(count("leech") > 0) + int(count("brute") > 0) + 1
			for w in range(wave + 1, WAVES.size()):
				jobs += 1
				for kind in MOB_NAMES:
					jobs += int(kind in WAVES[w])
		"drift":
			jobs = heads_in("drift") + int(heads_in("verified") < heads.size())
			if outage > 0 and heads[1].state == "drift":
				wait = outage + 2      # he has to come back, fix it, and have it verified
		_:
			jobs = int(musts_built() < MUSTS.size()) + 1
	var have: int = context + (PAYDAY_CONTEXT if enc == "drift" and not fable else 0)
	if enc == "backlog":
		have += WAVE_CONTEXT * (WAVES.size() - 1 - wave)
	return maxi(wait, jobs + int(ceil(maxi(0, jobs - have) / 2.0)))

func _can_win(from: Dictionary, seen: Dictionary, budget: Array) -> bool:
	var r = get_script().new()
	for fox in 5:
		r.from_dict(from)
		for a in r.actions(fox):
			if not a.enabled:
				continue
			budget[0] -= 1
			if budget[0] <= 0:
				return true
			r.from_dict(from)
			r.act(fox, a.id, a.target)
			if r.outcome == "won":
				return true
			if r.outcome != "":
				continue
			var d: Dictionary = r.to_dict()
			d.erase("message")
			var key := str(d)
			if seen.has(key):
				continue
			seen[key] = true
			if _can_win(r.to_dict(), seen, budget):
				return true
	return false

## Everything `fox` could do this turn: {id, target, label, cost, turn, enabled, note}. `cost` is
## Context, `turn` is whether it uses one of the deadline's turns; both are exactly what act() takes.
func actions(fox: int) -> Array:
	var out: Array = []
	if fox == COFFEE:
		out.append(_a("coffee", -1, "Coffee break", 0, true, context < MAX_CONTEXT, "Focus is full"))
		out[0]["gain"] = mini(MAX_CONTEXT, context + 2) - context
	else:
		match enc:
			"patty": _patty_actions(fox, out)
			"green": _green_actions(fox, out)
			"drift": _drift_actions(fox, out)
			"backlog": _backlog_actions(fox, out)
			"scope": _scope_actions(fox, out)
	for a in out:
		if over():
			a.enabled = false
			a.note = "Closed"
		elif enc == "patty" and not scanned and a.id != "scan":
			a.enabled = false
			a.note = "Look first"
		elif a.enabled and context < a.cost:
			a.enabled = false
			a.note = "Need %d Focus" % a.cost
	return out

const STATE_WORD := {"red": "Red: needs a fix", "fixed": "Fixed: needs a re-run", "proven": "Proven"}

## What the HUD shows beside CHAOS about the next sync, from the real rules: the scheduled sync in the
## Patty incident counts down in turns and says when it is done; the mess sync is set off by chaos (every
## SYNC_EVERY points), not by turns, so it counts chaos.
func sync_label() -> String:
	if enc == "patty" and turns < 2:
		return "meeting in\n%d turn%s" % [2 - turns, "" if 2 - turns == 1 else "s"]
	if enc == "patty" and turns == 2:
		return "meeting\nover"
	var left: int = SYNC_EVERY - chaos % SYNC_EVERY
	return "%d more:\n-1 Focus" % left

func _a(id: String, target: int, label: String, cost: int, turn: bool, enabled := true, note := "") -> Dictionary:
	return {"id": id, "target": target, "label": label, "cost": cost, "turn": turn, "enabled": enabled,
		"note": "" if enabled else note}

func _patty_actions(fox: int, out: Array) -> void:
	match fox:
		VIG:
			out.append(_a("brief", -1, "Write down the plan", 1, true, not brief, "Done"))
		BLITZO:
			for p in 2:
				out.append(_a("glint", p, "Make the %s one shiny" % PATTIES[p], 1, true, not made[0], "Done"))
		CLAUDE:
			for p in 2:
				out.append(_a("sear", p, "Grill lines on the %s one" % PATTIES[p], 1, true, not made[1], "Done"))
		TORQUE:
			out.append(_a("scan", -1, "Look inside both", 0, false, not scanned, "Looked"))
			var free := not brief
			out.append(_a("verify", -1, "Check them against the plan", 0 if free else 1, not free,
				free or made != verified, "Nothing new to check"))

func _green_actions(fox: int, out: Array) -> void:
	var red: Array = []
	for c in checks.size():
		if checks[c] == "red":
			red.append(c)
	# One button per light, always in the same slot: a light that isn't this job's right now stays on
	# the menu, switched off and saying why, so the other lights never move under the player's thumb.
	var not_red := "Nothing’s red yet" if red.is_empty() else "Not red"
	var why_off := func(c: int) -> String: return STATE_WORD[checks[c]] if checks[c] in ["fixed", "proven"] else not_red
	match fox:
		VIG:
			for c in checks.size():
				out.append(_a("pin", c, "Pin a reference on " + CHECKS[c].name, 1, true, checks[c] == "red", why_off.call(c)))
		BLITZO:
			for c in checks.size():
				out.append(_a("break", c, "Try to break " + CHECKS[c].name, 1, true, checks[c] == "green",
					STATE_WORD.get(checks[c], "")))
			out.append(_a("stamp", -1, "Stamp it PASSED", 0, true))
		CLAUDE:
			for c in checks.size():
				out.append(_a("wire", c, "Wire up the %s test" % CHECKS[c].name, 1, true, checks[c] == "red", why_off.call(c)))
		TORQUE:
			out.append(_a("scan", -1, "Read the evidence", 0, false, not scanned, "Read"))
			out.append(_a("verify", -1, "Re-run with evidence", 1, true, checks_in("fixed") > 0, "Nothing fixed to re-run"))

func _backlog_actions(fox: int, out: Array) -> void:
	var verb: String = ["park", "stamp", "", "build"][fox] if fox < 4 else ""
	if fox != TORQUE:
		for kind in ["tick", "leech", "brute"]:
			var at := first(kind)
			if at >= 0:
				out.append(_a(verb, at, _mob_job(fox, kind), 1, true))
		if mobs.is_empty():
			out.append(_a(verb, -1, ["Park", "Stamp", "", "Build"][fox], 1, true, false, "Wave’s clear"))
	match fox:
		BLITZO:
			out.append(_a("rootcause", -1, "Find the root cause", 2, true, count("tick") > 0, "No Ticks"))
		CLAUDE:
			if fable:
				out.append(_a("sweep", -1, "Diagnostic sweep", 2, true, count("brute") > 0, "Nothing that big"))
		TORQUE:
			out.append(_a("scan", -1, "Scan the wave", 1, false, not scanned, "Scanner’s on"))
			out.append(_a("verify", -1, "Sign off the wave", 1, true))

func _mob_job(fox: int, kind: String) -> String:
	match [fox, kind]:
		[VIG, "tick"]: return "Park a Ticket Tick"
		[VIG, "leech"]: return "Cut the Leech’s thread"
		[VIG, "brute"]: return "Park the Backlog Brute"
		[BLITZO, "tick"]: return "Stamp a Ticket Tick"
		[BLITZO, "leech"]: return "Stamp the Focus Leech"
		[BLITZO, "brute"]: return "Stamp the Backlog Brute"
		[CLAUDE, "tick"]: return "Close a Ticket Tick"
		[CLAUDE, "leech"]: return "Answer the Focus Leech"
	return "Do a layer of the Brute"

func _drift_actions(fox: int, out: Array) -> void:
	var live: Array = []
	for h in heads.size():
		if heads[h].state == "drift":
			live.append(h)
	match fox:
		VIG:
			for h in live:
				out.append(_a("pin", h, "Pin the reference on " + HEADS[h].name, 1, true))
		BLITZO:
			for h in live:
				out.append(_a("stamp", h, "Stamp the bug on " + HEADS[h].name, 1, true))
			for h in heads.size():
				if heads[h].state != "verified":
					out.append(_a("tape", h, "Tape %s shut" % HEADS[h].name, 0, true, heads[h].tape == 0, "Taped"))
		CLAUDE:
			if outage > 0:
				out.append(_a("rewire", -1, "Offline", 0, false, false, "Back in %d turn%s" % [outage, "" if outage == 1 else "s"]))
				return
			var waiting := outage < 0   # the first assignment is the one he freezes on
			for h in live:
				out.append(_a("rewire", h, "Rewire " + HEADS[h].name, 0 if waiting else 1, not waiting))
			if fable:
				out.append(_a("sweep", -1, "Diagnostic sweep", 2, true,
					heads[1].state == "drift" or not scanned, "Nothing left to find"))
		TORQUE:
			out.append(_a("scan", -1, "Scan the heads", 1, false, not scanned, "Scanned"))
			out.append(_a("verify", -1, "Verify the fixes", 1, true, heads_in("fixed") > 0, "Nothing to sign"))

func _scope_actions(fox: int, out: Array) -> void:
	var shown := visible_tray()
	match fox:
		VIG:
			for i in shown.size():
				out.append(_a("park", i, "Park “%s”" % TICKETS[shown[i]].title, 1, true))
			out.append(_a("freeze", -1, "Scope freeze", 2, true, freeze == 0 and not deck.is_empty(),
				"Frozen" if freeze > 0 else "Printer’s empty"))
		BLITZO:
			out.append(_a("rootcause", -1, "Find the root cause", 2, true, not shown.is_empty(), "Tray’s clear"))
		CLAUDE:
			for i in shown.size():
				out.append(_a("build", i, "Build “%s”" % TICKETS[shown[i]].title, 1, true))
			if fable:
				out.append(_a("sweep", -1, "Diagnostic sweep", 2, true, not shown.is_empty(), "Tray’s clear"))
		TORQUE:
			var untagged := shown.filter(func(id): return not id in known)
			out.append(_a("scan", -1, "Scan the tray", 1, false, not untagged.is_empty(), "All tagged"))
			out.append(_a("ship", -1, "Verify & ship", 1, true))

func find_action(fox: int, id: String, target := -1) -> Dictionary:
	for a in actions(fox):
		if a.id == id and a.target == target:
			return a
	return {}

## Does it, if it's on the menu and enabled. Returns what happened as a list of {t: ...} events
## (empty if nothing did), in the order the stage should show them.
func act(fox: int, id: String, target := -1) -> Array:
	var events: Array = []
	var a := find_action(fox, id, target)
	if a.is_empty() or not a.enabled:
		return events
	if id == "coffee":
		context = mini(MAX_CONTEXT, context + 2)
		message = {"patty": "Coffee acquired. It tastes like a meeting that ended early.",
			"green": "Coffee break. The board gives the coffee a green light. Nobody asked it.",
			"backlog": "Coffee break. A Tick files a ticket about the mug." if count("tick") > 0 else "Coffee break. For once the mug has no paperwork.",
			"drift": "Coffee break. The Hydra tries the decaf. All five heads regret it.",
			"scope": "Coffee break. The printer tries to expense the mug."}[enc]
		events.append({"t": "coffee"})
		_end_turn(events)
		return events
	context -= a.cost
	match enc:
		"patty": _patty_act(fox, id, target, events)
		"green": _green_act(fox, id, target, events)
		"drift": _drift_act(fox, id, target, events)
		"backlog": _backlog_act(fox, id, target, events)
		"scope": _scope_act(fox, id, target, events)
	if a.turn:
		_end_turn(events)
	return events

func _work(events: Array, fox: int, id: String, target: int, good: bool) -> void:
	events.append({"t": "work", "fox": fox, "id": id, "target": target, "good": good})
	if not good:
		mistakes += 1
		_mess(1, events)
		if enc == "patty" and mistakes == 1:
			message += "\nA wrong move leaves a mess. Every third mess costs the team 1 Focus."

func _mess(n: int, events: Array) -> void:
	for k in n:
		chaos += 1
		events.append({"t": "chaos", "level": chaos})
		if chaos % SYNC_EVERY == 0:
			context = maxi(0, context - 1)
			events.append({"t": "mess_sync"})

func _patty_act(fox: int, id: String, target: int, events: Array) -> void:
	match id:
		"scan":
			scanned = true
			message = "Torque: “Left one’s raw. Right one’s cooked. Good thing we looked.”"
			events.append({"t": "scan"})
		"brief":
			brief = true
			message = "Vig: “Shiny means raw. Grill lines mean cooked. That’s the plan. We call it a brief, because it is.”"
			_work(events, fox, id, target, true)
		"glint":
			if target == 0:
				made[0] = true
				message = "Blitzo: “Shiny! And pink! Nobody’s eating that by accident. Not even me.”"
			else:
				message = "Blitzo: “I shined up the cooked one.” Now it looks raw. That’s the opposite of helping."
			_work(events, fox, id, target, target == 0)
		"sear":
			if target == 1:
				made[1] = true
				message = "Claude: “I drew up a rotating grill.” He looks at the patty. “Three lines. Three lines is fine.”"
			else:
				message = "Claude: “I put grill lines on the raw one.” Now it looks safe to eat. It is not safe to eat."
			_work(events, fox, id, target, target == 1)
		"verify":
			if not brief:
				# The lesson is free (Duff, Dec 10: "Make it free"): no Context, no turn.
				message = "Torque: “Checked against what? Nobody’s said what the marks mean yet. Vig, write it down.”"
				events.append({"t": "lesson"})
				return
			var before := quality()
			verified = made.duplicate()
			message = ("Torque: “Raw is shiny. Cooked has lines. Same as the plan. Now it’s safe.”" if quality() == 2
				else "Torque: “That one matches the plan. One more to go.”")
			events.append({"t": "verify", "count": quality() - before})
			if quality() == 2:
				outcome = "won"

func _green_act(fox: int, id: String, target: int, events: Array) -> void:
	match id:
		"scan":
			scanned = true
			message = "Torque: “A green light is a claim. Here’s what each one actually did.” The evidence prints under every light."
			events.append({"t": "scan"})
		"stamp":
			stamped += 1
			message = ("Blitzo: “Green means lunch.” STAMP. The board prints PROOF OK four times. Torque: “You stamped a light bulb.”"
				if stamped == 1 else "Blitzo stamps it again. It is now extremely passed. Nothing else has changed.")
			_work(events, fox, id, target, false)
		"break":
			var good: bool = CHECKS[target].fake
			if good:
				checks[target] = "red"
			message = ["Blitzo swaps the patty labels to see if the test notices. It notices. Now the labels are swapped.",
				"Blitzo presses SAVE. The game quits. “Found the bug! The save test never ran!” The light goes red. An honest red.",
				"Blitzo holds the logo up to the real one. “Found the bug! It only ever looked in a mirror!” An honest red.",
				"Blitzo re-tests lunch. Thoroughly. The test was right the first time. Lunch is gone."][target]
			_work(events, fox, id, target, good)
		"pin", "wire":
			var good: bool = CHECKS[target].fox == fox
			if good:
				checks[target] = "fixed"
			match [fox, target]:
				[VIG, 2]: message = "Vig: “This is the reference.” The real sheet goes up beside the light. “Now it has something to fail against.”"
				[CLAUDE, 1]: message = "Claude: “The test wasn’t plugged in.” He plugs it in. It fails, properly. He fixes the button. “Torque, check me.”"
				[VIG, 1]: message = "Vig: “I wrote the save test a brief.” It still never runs. It has goals now."
				_: message = "Claude: “I wired the logo test to a second logo.” They agree with each other."
			_work(events, fox, id, target, good)
		"verify":
			var n := 0
			for c in checks.size():
				if checks[c] == "fixed":
					checks[c] = "proven"
					n += 1
			message = "Torque: “Re-run, with evidence this time. %d real pass%s.”" % [n, "" if n == 1 else "es"]
			if fakes_left() > 0:
				message += " He looks at the board. “I count another one up there that hasn’t earned its green.”"
			events.append({"t": "verify", "count": n})
			if fakes_left() == 0:
				outcome = "won"

func _backlog_act(fox: int, id: String, target: int, events: Array) -> void:
	match id:
		"scan":
			scanned = true
			message = "Torque: “Scanner stays on. Watch what changes at the end of the turn.”"
			events.append({"t": "scan"})
		"rootcause":
			var n := count("tick")
			message = "One bent staple. %d Tick%s cleared." % [n, "" if n == 1 else "s"]
			_work(events, fox, id, -1, true)      # the fox acts, then they go
			for m in mobs.duplicate():
				if m.kind == "tick":
					mobs.erase(m)
					events.append({"t": "mob_gone", "id": m.id, "kind": "tick"})
		"sweep":
			var m: Dictionary = mobs[first("brute")]
			mobs.erase(m)
			message = "Fable: “Diagnostics.” Cyan lines go through the pile. “It’s three tickets in a coat. Two are each other. One’s already done.” The Brute folds."
			_work(events, fox, id, -1, true)
			events[-1]["mob"] = m.id
			events.append({"t": "mob_gone", "id": m.id, "kind": "brute"})
		"verify":
			if not mobs.is_empty():
				message = "Torque: “Not signing. I can count %d from here.”" % mobs.size()
				events.append({"t": "wave_fail"})
				return
			events.append({"t": "wave_clear", "wave": wave})
			if wave == WAVES.size() - 1:
				outcome = "won"
				message = "Torque: “Wave three: clear. Nothing reopened. I’ll sign.”"
				return
			wave += 1
			spawn()
			arrived = true
			context = mini(MAX_CONTEXT, context + WAVE_CONTEXT)
			message = "Torque: “Wave %d: clear. Signed.” The team breathes: +%d Focus. The cabinet coughs up wave %d." % [wave, WAVE_CONTEXT, wave + 1]
			events.append({"t": "wave", "n": wave})
		_:
			var m: Dictionary = mobs[target]
			var good: bool = m.kind == "tick" or (m.kind == "leech" and fox == VIG) or (m.kind == "brute" and fox == CLAUDE)
			if good:
				m.size -= 1
			message = _mob_line(fox, m, good)
			var at := events.size()
			_work(events, fox, id, target, good)
			events[at]["mob"] = m.id               # which one the fox is facing; `target` is only its place in line
			if good and m.size <= 0:
				mobs.erase(m)
				events.append({"t": "mob_gone", "id": m.id, "kind": m.kind})
			elif good:
				events.append({"t": "mob_hit", "id": m.id})

func _mob_line(fox: int, m: Dictionary, good: bool) -> String:
	match [fox, m.kind]:
		[VIG, "tick"]: return "Vig: “Duplicate. Parked.” The Tick pops like bubble wrap."
		[BLITZO, "tick"]: return "Blitzo: STAMP. “One down!” It was one."
		[CLAUDE, "tick"]: return "%s closes the ticket by doing it. The Tick looks betrayed." % claude_name()
		[VIG, "leech"]: return "Vig: “This could have been an email.” The thread is cut. The Leech lets go of everyone’s Focus."
		[BLITZO, "leech"]: return "Blitzo stamps the Leech. It loves the attention. It replies all."
		[CLAUDE, "leech"]: return "%s answers the thread. The thread answers back. Twice." % claude_name()
		[VIG, "brute"]: return "Vig parks the Brute. It was already parked. That’s how it got this big."
		[BLITZO, "brute"]: return "Blitzo stamps the Brute. It has been stamped before. It has a collection."
	if m.size > 0:
		return "%s does the oldest ticket in the pile. The Brute is a layer shorter. %d to go." % [claude_name(), m.size]
	return "%s does the last ticket in the pile. There is no Brute. There is a tidy stack." % claude_name()

func _drift_act(fox: int, id: String, target: int, events: Array) -> void:
	match id:
		"scan":
			scanned = true
			message = "Torque: “Five heads. Mine and Draper’s are just ugly. Three are broken. Logo wants the reference. Buttons want rewiring. The green one wants a real bug report.”"
			events.append({"t": "scan"})
		"tape":
			heads[target].tape = TAPE_TURNS + 1   # this turn's end takes the first one
			message = "Blitzo: “Temporary fix.” He tapes its mouth shut. “So, permanent.”"
			events.append({"t": "tape", "head": target})
		"verify":
			var n := 0
			for h in heads.size():
				if heads[h].state == "fixed":
					heads[h].state = "verified"
					heads[h].tape = 0
					n += 1
					events.append({"t": "retract", "head": h})
			message = "Torque: “Checked against the reference. %d head%s signed off. Close the drawer.”" % [n, "" if n == 1 else "s"]
			events.append({"t": "verify", "count": n})
			if heads_in("verified") == heads.size():
				outcome = "won"
		"sweep":
			scanned = true
			if heads[1].state == "drift":
				_fix(1)
				heads[1].timer = 99   # a diagnosed fix is labelled: it holds until Torque signs it
				message = "Fable: “Running diagnostics.” Cyan lines cross the room. “The buttons were wired to each other. Fixed, and labelled so it stays fixed. Torque, check me.”"
			else:
				message = "Fable: “Diagnostics.” Every head gets a tidy cyan label. “That’s what’s wrong with each. You’re welcome.”"
			events.append({"t": "sweep"})
			_work(events, fox, id, 1, true)
		"pin", "stamp", "rewire":
			if id == "rewire" and outage < 0:
				outage = OUTAGE_TURNS
				message = "Claude: “On it. Rewiring the—” He stops mid-step. His status light goes gray."
				events.append({"t": "outage_start"})
				return
			var good: bool = HEADS[target].fox == fox
			if good:
				_fix(target)
			else:
				heads[target].splits += 1
			message = _drift_line(fox, target, good)
			_work(events, fox, id, target, good)

func _fix(h: int) -> void:
	heads[h].state = "fixed"
	heads[h].timer = REGROW_AFTER + 1   # this turn's end takes the first one

func _drift_line(fox: int, h: int, good: bool) -> String:
	if good:
		return ["Vig: “That is not the reference. This is the reference.” The real sheet goes on its forehead. The head droops.",
			"%s: “SAVE saves. QUIT quits. I labeled them this time.” The head goes quiet. “Torque, check me.”" % claude_name(),
			"Blitzo: “Found the bug! The test only tests whether the test exists.” STAMP."][h]
	match [fox, h]:
		[VIG, 1]: return "Vig: “I wrote the buttons a brief.” The buttons have notes. Now there are more buttons."
		[VIG, 2]: return "Vig: “I gave it acceptance criteria.” It accepted them. It accepts everything."
		[BLITZO, 0]: return "Blitzo: “Stamped the logo REJECTED.” It grows a second, more rejected logo."
		[BLITZO, 1]: return "Blitzo: “I filed the bug by pressing the button.” It was QUIT. It’s always QUIT."
		[CLAUDE, 0]: return "%s: “I rewired the logo.” It’s animated now. Nobody asked for that." % claude_name()
		_: return "%s: “I optimized the fake test.” It passes faster now." % claude_name()

func _scope_act(fox: int, id: String, target: int, events: Array) -> void:
	var shown := visible_tray()
	match id:
		"scan":
			for t in shown:
				if not t in known:
					known.append(t)
			scanned = true
			message = "Torque: “Tagged. MUST SHIP in green, NOBODY ASKED in red. I’ll tag the new ones as they print.”"
			events.append({"t": "scan"})
		"freeze":
			freeze = 2
			message = "Vig: “Scope is frozen.” One foot finds the printer’s plug. “Two turns. Use them.”"
			events.append({"t": "freeze"})
		"park":
			var t: String = shown[target]
			tray.erase(t)
			if TICKETS[t].must:
				deck.append(t)
				message = "Vig: “Parked the %s.” Torque: “We need that to ship.” It crawls back into the queue." % TICKETS[t].short
			else:
				parked.append(t)
				message = _park_line(t)
			_work(events, fox, id, target, not TICKETS[t].must)
		"build":
			var t: String = shown[target]
			if TICKETS[t].must:
				tray.erase(t)
				built.append(t)
				message = _build_line(t)
			else:
				message = "%s: “Built the %s.” It compiles. Nobody asked. The Creep grows an arm to hold it." % [claude_name(), TICKETS[t].short]
			_work(events, fox, id, target, TICKETS[t].must)
		"sweep":
			var n := 0
			for t in shown:
				if not t in known:
					known.append(t)
				if TICKETS[t].must:
					tray.erase(t)
					built.append(t)
					n += 1
			if n > 0:
				message = "Fable: “Diagnostics say %d of these must ship.” Done before the sentence is. “The rest is garnish.”" % n
			else:
				message = "Fable: “Diagnostics: nothing on this tray must ship.” A beat. “It’s all garnish.”"
			events.append({"t": "sweep"})
			_work(events, fox, id, -1, true)
		"rootcause":
			var extras := shown.filter(func(t): return not TICKETS[t].must)
			for t in extras:
				tray.erase(t)
				parked.append(t)
			if extras.is_empty():
				message = "Blitzo: “Root cause: there’s no bug here. It’s just work.” He looks let down."
			else:
				message = "Blitzo parks %d extra%s together." % [extras.size(), "" if extras.size() == 1 else "s"]
			_work(events, fox, id, -1, not extras.is_empty())
		"ship":
			var missing: Array = []
			for t in MUSTS:
				if not t in built:
					missing.append(TICKETS[t].short)
			if missing.is_empty() and tray.is_empty():
				outcome = "won"
				message = "Torque: “Credits, buttons, labels. Tray’s clear.” He uncaps the pen. “I’ll sign.”"
				events.append({"t": "ship"})
			else:
				var why := "The tray isn’t clear."
				if not missing.is_empty():
					why = "Still missing: " + ", ".join(missing) + "."
					if not tray.is_empty():
						why += " And clear the tray."
				message = "Torque: “Not signing.” " + why
				events.append({"t": "ship_fail"})

func _park_line(t: String) -> String:
	match t:
		"stapler": return "Vig: “Multiplayer stapler: parked. It can staple alone.”"
		"matchmaking": return "Vig: “Stapler matchmaking: parked. The stapler can meet people the normal way.”"
		"biglogo": return "Vig: “The logo stays the size it is. It’s a logo, not a billboard.”"
		"battlepass": return "Vig: “No battle pass for the coffee machine. Coffee is already pay-to-win.”"
		"darkmode": return "Vig: “Dark mode for the cabinet is called closing the drawer.”"
		_: return "Vig: “‘One more thing’ is three things in a coat. Parked.”"

func _build_line(t: String) -> String:
	match t:
		"credits": return "%s: “One missing line.” He puts the name back. “The stapler can apply in writing.”" % claude_name()
		"savequit": return "%s: “SAVE says SAVE. I’ve rewired it once today already.”" % claude_name()
		_: return "%s: “RAW. COOKED. Printed on the label, not implied by the vibe.”" % claude_name()

## A turn of the deadline goes by: the encounter's own clockwork, then the deadline itself.
func _end_turn(events: Array) -> void:
	turns += 1
	match enc:
		"patty":
			if turns == 2:
				context = maxi(0, context - 1)
				message += "\nThe calendar pings. Team meeting. It takes 1 Focus and decides nothing."
				events.append({"t": "sync"})
		"drift":
			if outcome == "":
				_drift_clock(events)
		"backlog":
			if outcome == "" and not arrived:
				_backlog_clock(events)
			arrived = false
		"scope":
			if outcome == "":
				if freeze > 0:
					freeze -= 1
				elif not deck.is_empty():
					var t: String = deck.pop_front()
					tray.append(t)
					if scanned and not t in known:
						known.append(t)   # the scanner is still on
					events.append({"t": "print", "id": t})
					if tray.size() > TRAY:
						events.append({"t": "overflow"})
						_mess(1, events)
	if outcome == "" and turns >= deadline():
		outcome = "lost"
		message = "DEADLINE. " + lose_line()
	if outcome != "":
		events.append({"t": outcome})

## What the wave does while the team is busy: the Leech drinks, the Brute drops, Ticks duplicate.
func _backlog_clock(events: Array) -> void:
	if count("leech") > 0:
		context = maxi(0, context - 1)
		message += "\nThe Focus Leech drinks. -1 Focus."
		events.append({"t": "drain"})
	if count("brute") > 0:
		message += "\nThe Backlog Brute drops a ticket from three years ago."
		events.append({"t": "brute_drop"})
		_mess(1, events)
	if count("tick") >= 2:
		if count("tick") < TICK_CAP:
			var m := _add_mob("tick")
			message += "\nThe Ticks file a duplicate."
			events.append({"t": "tick_dup", "id": m.id})
		else:
			message += "\nThe Ticks file a duplicate. There’s no room. It spills."
			events.append({"t": "overflow"})
			_mess(1, events)

func _drift_clock(events: Array) -> void:
	for h in heads.size():
		var head: Dictionary = heads[h]
		var held: bool = head.tape > 0
		if head.tape > 0:
			head.tape -= 1
		if head.state == "fixed" and not held:
			head.timer -= 1
			if head.timer <= 0:
				head.state = "drift"
				events.append({"t": "regrow", "head": h})
				message += "\nThe unverified fix on %s wears off. Blitzo: “It said it was fixed!” Torque: “It also says PROOF OK.”" % HEADS[h].name
				_mess(1, events)
		if h == 1 and outage > 0 and head.state == "drift" and not held:
			events.append({"t": "mash"})
			message += "\nButton Drift mashes QUIT. Something important closes."
			_mess(1, events)
	if outage > 0:
		outage -= 1
		events.append({"t": "outage_tick", "left": outage})
		if outage == 0:
			fable = true
			context = mini(MAX_CONTEXT, context + PAYDAY_CONTEXT)   # payday: he comes back with something to spend
			events.append({"t": "fable_return"})
	elif outage < 0 and turns >= 3:
		outage = OUTAGE_TURNS
		message += "\nClaude stops mid-sentence. His status light goes gray."
		events.append({"t": "outage_start"})

func win_line() -> String:
	match enc:
		"patty": return "LUNCH IS SAFE   /   Two marks, one plan, both checked."
		"green": return "FALSE GREEN CLOSED   /   Two honest reds, fixed and re-run. The other two were telling the truth."
		"backlog": return "BACKLOG CLEARED   /   Three waves, signed off one at a time."
		"drift": return "DRIFT CLOSED   /   Three wrong heads signed off against the real reference."
		_: return "SHIPPED"

func lose_line() -> String:
	match enc:
		"patty": return "Blitzo got hungry and picked one. He picked wrong."
		"green": return "The board shipped green. %d of 2 fake passes went out with it." % fakes_left()
		"backlog": return "The backlog shipped itself. %d thing%s still crawling on the release notes." % [mobs.size(), "" if mobs.size() == 1 else "s"]
		"drift": return "The drift shipped. The store page now shows three foxes nobody approved."
		_: return "The release slip is unsigned. The stapler has booked a retrospective."

const FIELDS := ["enc", "turns", "context", "chaos", "scanned", "outcome", "message", "mistakes", "brief", "made",
	"verified", "heads", "outage", "fable", "tray", "deck", "built", "parked", "known", "freeze"]
## Added with the five-incident build. A save from before it has none of these, and still loads.
const NEW_FIELDS := ["checks", "stamped", "mobs", "wave", "mob_seq", "arrived"]

func to_dict() -> Dictionary:
	var d := {}
	for f in FIELDS + NEW_FIELDS:
		var v = get(f)
		d[f] = v.duplicate(true) if v is Array else v
	return d

## False (and nothing changed) if `d` isn't one of ours.
func from_dict(d: Dictionary) -> bool:
	for f in FIELDS:
		if not d.has(f) or typeof(d[f]) != typeof(get(f)):
			return false
	if not DEADLINES.has(d.enc) or d.heads.size() != HEADS.size():
		return false
	var blank = get_script().new()
	blank.start(d.enc)
	for f in NEW_FIELDS:
		if d.has(f) and typeof(d[f]) != typeof(get(f)):
			return false
	if d.has("checks") and d.checks.size() != CHECKS.size():
		return false
	if d.has("wave") and (d.wave < 0 or d.wave >= WAVES.size()):
		return false
	for f in FIELDS:
		var v = d[f]
		set(f, v.duplicate(true) if v is Array else v)
	for f in NEW_FIELDS:
		var v = d[f] if d.has(f) else blank.get(f)
		set(f, v.duplicate(true) if v is Array else v)
	context = clampi(context, 0, MAX_CONTEXT)
	return true
