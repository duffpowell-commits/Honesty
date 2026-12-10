extends RefCounted
## Encounter rules for the Slop Wars episode. Pure state: no nodes, no clock, no dice.
## Three encounters share one team resource (Context, the prototype's Focus), a turn deadline and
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
const DEADLINES := {"patty": 8, "drift": 10, "scope": 14}
const SYNC_EVERY := 3      # every third point of chaos the mess calls a meeting: one Context gone
const OUTAGE_TURNS := 3
const REGROW_AFTER := 2    # turns an unverified fix lasts
const TAPE_TURNS := 3
const TRAY := 3            # tickets the tray shows (and holds without spilling)
const PATTIES := ["RAW", "COOKED"]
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
	match enc:
		"patty": message = "Printer: “We come in peace. Probably.” Its proof sheet calls both gray patties Tuesday."
		"drift": message = "Torque: “It’s us.”"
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
		"patty": return "Give raw a glint and cooked sear marks. Torque needs Vig’s brief to verify either cue."
		"drift": return "Fix each head with the right fox, then have Torque verify it before the fix wears off."
		_: return "Build what must ship, clear the rest off the tray, then have Torque verify and ship."

## What the scan found, for the board. Empty until Torque has scanned.
func cues() -> Array:
	if not scanned and enc != "scope":
		return []
	match enc:
		"patty": return ["RAW needs a glint: Blitzo", "COOKED needs sear marks: Claude", "Torque signs against Vig’s brief"]
		"drift": return HEADS.map(func(h): return h.name + " needs " + h.needs)
	return []

## What the scan says about one job, for its button: [words, whether it is the right call].
## Empty when nothing has been scanned or the scan has nothing to say about that job.
func cue(fox: int, id: String, target: int) -> Array:
	match enc:
		"patty":
			if scanned and id in ["glint", "sear"]:
				var right: bool = target == (0 if id == "glint" else 1)
				return ["Scan: this one" if right else "Scan: not this one", right]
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
	var budget := [1500]
	return not _can_win(to_dict(), {}, budget) and budget[0] > 0

## The fewest turns any line needs from here: the jobs still to do, plus the coffee to pay for them.
func _least_turns() -> int:
	var jobs := 0
	var wait := 0
	match enc:
		"patty":
			jobs = int(not brief) + int(not made[0]) + int(not made[1]) + int(verified != [true, true])
		"drift":
			jobs = heads_in("drift") + int(heads_in("verified") < heads.size())
			if outage > 0 and heads[1].state == "drift":
				wait = outage + 2      # he has to come back, fix it, and have it verified
		_:
			jobs = int(musts_built() < MUSTS.size()) + 1
	var have: int = context + (PAYDAY_CONTEXT if enc == "drift" and not fable else 0)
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
		out.append(_a("coffee", -1, "Coffee break", 0, true, context < MAX_CONTEXT, "Context is full"))
		out[0]["gain"] = mini(MAX_CONTEXT, context + 2) - context
	else:
		match enc:
			"patty": _patty_actions(fox, out)
			"drift": _drift_actions(fox, out)
			"scope": _scope_actions(fox, out)
	for a in out:
		if over():
			a.enabled = false
			a.note = "Closed"
		elif enc == "patty" and not scanned and a.id != "scan":
			a.enabled = false
			a.note = "Scan first"
		elif a.enabled and context < a.cost:
			a.enabled = false
			a.note = "Need %d Context" % a.cost
	return out

func _a(id: String, target: int, label: String, cost: int, turn: bool, enabled := true, note := "") -> Dictionary:
	return {"id": id, "target": target, "label": label, "cost": cost, "turn": turn, "enabled": enabled,
		"note": "" if enabled else note}

func _patty_actions(fox: int, out: Array) -> void:
	match fox:
		VIG:
			out.append(_a("brief", -1, "Write the brief", 1, true, not brief, "Done"))
		BLITZO:
			for p in 2:
				out.append(_a("glint", p, "Glint the %s patty" % PATTIES[p], 1, true, not made[0], "Done"))
		CLAUDE:
			for p in 2:
				out.append(_a("sear", p, "Sear the %s patty" % PATTIES[p], 1, true, not made[1], "Done"))
		TORQUE:
			out.append(_a("scan", -1, "Scan the patties", 0, false, not scanned, "Scanned"))
			var free := not brief
			out.append(_a("verify", -1, "Verify both proofs", 0 if free else 1, not free,
				free or made != verified, "Nothing new to sign"))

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
			"drift": "Coffee break. The Hydra tries the decaf. All three heads regret it.",
			"scope": "Coffee break. The printer tries to expense the mug."}[enc]
		events.append({"t": "coffee"})
		_end_turn(events)
		return events
	context -= a.cost
	match enc:
		"patty": _patty_act(fox, id, target, events)
		"drift": _drift_act(fox, id, target, events)
		"scope": _scope_act(fox, id, target, events)
	if a.turn:
		_end_turn(events)
	return events

func _work(events: Array, fox: int, id: String, target: int, good: bool) -> void:
	events.append({"t": "work", "fox": fox, "id": id, "target": target, "good": good})
	if not good:
		mistakes += 1
		_mess(1, events)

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
			message = "Torque: “There’s our evidence. Same shape, same gray. Now we know who to call.”"
			events.append({"t": "scan"})
		"brief":
			brief = true
			message = "Vig: “One glint for raw. Three bars for cooked. That’s the whole menu.”"
			_work(events, fox, id, target, true)
		"glint":
			if target == 0:
				made[0] = true
				message = "Blitzo: “Found the bug! Lunch and food poisoning had the same thumbnail.” He adds a glint."
			else:
				message = "Blitzo: “Glinted the cooked one.” Now it looks wet. Nobody is hungry."
			_work(events, fox, id, target, target == 0)
		"sear":
			if target == 1:
				made[1] = true
				message = "Claude: “I drew up a rotating grill.” He inks three bars. “This fits on the patty.”"
			else:
				message = "Claude: “Seared the raw one. Technically it’s cooked now.” Technically it’s evidence now."
			_work(events, fox, id, target, target == 1)
		"verify":
			if not brief:
				# The lesson is free (Duff, Dec 10: "Make it free"): no Context, no turn.
				message = "Torque: “Verified against what?” Write the brief before the next proof."
				events.append({"t": "lesson"})
				return
			var before := quality()
			verified = made.duplicate()
			message = "Torque: “Same two samples. Same brief. I can sign for %d of 2 cues.”" % quality()
			events.append({"t": "verify", "count": quality() - before})
			if quality() == 2:
				outcome = "won"

func _drift_act(fox: int, id: String, target: int, events: Array) -> void:
	match id:
		"scan":
			scanned = true
			message = "Torque: “Three heads, three kinds of wrong. Logo wants the reference. Buttons want rewiring. The green one wants a real bug report.”"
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
				message = "Blitzo: “Oh, look at the punctures. Same bent prong!” %d extra%s, one staple." % [extras.size(), "" if extras.size() == 1 else "s"]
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
				message += "  •  Scheduled sync complete."
				events.append({"t": "sync"})
		"drift":
			if outcome == "":
				_drift_clock(events)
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
		"patty": return "PROOF ACCEPTED   /   Both cues read. The printer files a formal apology."
		"drift": return "DRIFT CLOSED   /   Three heads signed off against the real reference."
		_: return "SHIPPED"

func lose_line() -> String:
	match enc:
		"patty": return "The proof sheet went out with %d of 2 cues verified." % quality()
		"drift": return "The drift shipped. The store page now shows three foxes nobody approved."
		_: return "The release slip is unsigned. The stapler has booked a retrospective."

const FIELDS := ["enc", "turns", "context", "chaos", "scanned", "outcome", "message", "mistakes", "brief", "made",
	"verified", "heads", "outage", "fable", "tray", "deck", "built", "parked", "known", "freeze"]

func to_dict() -> Dictionary:
	var d := {}
	for f in FIELDS:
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
	for f in FIELDS:
		var v = d[f]
		set(f, v.duplicate(true) if v is Array else v)
	context = clampi(context, 0, MAX_CONTEXT)
	return true
