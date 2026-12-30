extends RefCounted
## The campaign run: who leads, who holds which role, levels, bonds, the studio, the items, where in
## the story and the field the crew stands. Saved whole to one file after every step. Rules only:
## the screens (campaign.gd) and the end-to-end test (tests/campaign_sim.gd) both drive it.

const D = preload("res://campaign/data.gd")
const Core = preload("res://campaign/battle_core.gd")
const Archive = preload("res://campaign/archive_events.gd")
const SaveFile = preload("res://save_file.gd")

static var save_path := "user://campaign_v1.cfg"
static var unsaved := false    # the last step did not reach the file (the menu says so); every save tries it all again

var data := {}

static func fresh(lead: String, difficulty := "normal") -> Dictionary:
	var foxes := {}
	for id in D.FOXES:
		foxes[id] = {"lv": 1, "xp": 0, "hp": -1, "sp": -1}
	var bonds := {}
	for a in D.FOXES:
		for b in D.FOXES:
			if a < b:
				bonds[a + "|" + b] = 0
	# The lead starts a little closer to everyone: they're who the crew looks to.
	for k in bonds:
		if lead in k.split("|"):
			bonds[k] = 1
	var roles := {"orchestrator": "vig", "builder": "claude", "reviewer": "torque", "playtester": "blitzo", "harness": "draper"}
	# The lead always starts on the front line, in the slot their usual holder had.
	if roles.harness == lead:
		roles.harness = roles.orchestrator
		roles.orchestrator = lead
	return {"version": 1, "lead": lead, "difficulty": difficulty, "foxes": foxes, "bonds": bonds, "roles": roles,
		"items": D.START_ITEMS.duplicate(), "cash": 60, "base": {}, "arc": 0, "step": "intro",
		"field": {}, "day": 0, "slot": 0, "tired": false, "known": {}, "seen": [], "ranks_seen": {},
		"stats": {"battles": 0, "losses": 0, "retries": 0, "weak_hits": 0, "all_outs": 0, "batons": 0, "duals": 0, "play": 0.0},
		"log": []}

func _init(d := {}) -> void:
	data = d

# ---------------------------------------------------------------- saving

## False if it didn't reach the file; the old save is then as it was.
func save() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "data", data)
	# A save that can't be read may still be somebody's run: a new one goes beside it, never over it.
	var old := ConfigFile.new()
	var clear := not FileAccess.file_exists(save_path) or (old.load(save_path) == OK and not run_in(old).is_empty()) or SaveFile.set_aside(save_path)
	unsaved = not clear or not SaveFile.write(cfg, save_path)
	return not unsaved

## A browser that won't take the quick copy of a save (web_save.gd).
static func slow_to_keep() -> bool:
	return SaveFile.WebSave.on() and SaveFile.WebSave.thin

static func load_run() -> Dictionary:
	var cfg := SaveFile.read(save_path, func(c): return not run_in(c).is_empty())
	return run_in(cfg) if cfg != null else {}

## The run in a save, or nothing if it doesn't hold one.
static func run_in(cfg: ConfigFile) -> Dictionary:
	var d = cfg.get_value("run", "data", {})
	# A save is only a text file: anything in it may be the wrong kind of thing.
	if not d is Dictionary or not d.get("version", 0) is int or d.get("version", 0) != 1 or not d.get("lead", "") in D.FOXES:
		return {}
	for k in ["foxes", "bonds", "roles", "items", "base", "field", "known", "stats", "ranks_seen"]:
		if not d.get(k) is Dictionary:
			return {}
	for id in D.FOXES:
		if not d.foxes.get(id) is Dictionary:
			return {}
	return d

static func erase() -> bool:
	return SaveFile.erase(save_path)

func snapshot() -> Dictionary:
	return data.duplicate(true)

# ---------------------------------------------------------------- foxes

static func xp_to_next(lv: int) -> int:
	return int(16 + lv * lv * 1.9 + lv * 7)

func stats_of(id: String) -> Dictionary:
	var f: Dictionary = D.FOX[id]
	var lv: int = data.foxes[id].lv
	var s := []
	for k in 5:
		s.append(f.base[k] + f.grow[k] * (lv - 1))
	var hp_k: float = 1.0 + [0.0, 0.05, 0.10, 0.16][clampi(data.base.get("kitchen", 0), 0, 3)]
	return {"mhp": int(s[0] * hp_k), "msp": int(s[1]), "atk": s[2], "def": s[3], "agi": s[4], "lv": lv}

func hp_of(id: String) -> int:
	var h: int = data.foxes[id].hp
	return stats_of(id).mhp if h < 0 else mini(h, stats_of(id).mhp)

func sp_of(id: String) -> int:
	var s: int = data.foxes[id].sp
	return stats_of(id).msp if s < 0 else mini(s, stats_of(id).msp)

func role_of(id: String) -> String:
	for r in data.roles:
		if data.roles[r] == id:
			return r
	return ""

func kit(id: String, role: String) -> Array:
	var lv: int = data.foxes[id].lv
	var out := []
	for l in D.FOX[id].learn:
		if lv >= l[0] and not l[1] in out:
			out.append(l[1])
	if D.ROLE.has(role):
		for l in D.ROLE[role].skills:
			if lv >= l[0] and not l[1] in out:
				out.append(l[1])
	return out

## Gives `n` XP to one fox. Returns {"levels": gained, "learned": [skill ids]}.
func add_xp(id: String, n: int) -> Dictionary:
	var f: Dictionary = data.foxes[id]
	var before := kit(id, "")
	var gained := 0
	f.xp += n
	while f.xp >= xp_to_next(f.lv) and f.lv < 99:
		f.xp -= xp_to_next(f.lv)
		f.lv += 1
		gained += 1
	var learned := []
	for s in kit(id, ""):
		if not s in before:
			learned.append(s)
	if gained > 0:
		# A level up tops a fox up, as it does in the games this borrows from.
		f.hp = -1
		f.sp = -1
	return {"levels": gained, "learned": learned}

func restore_all() -> void:
	for id in D.FOXES:
		data.foxes[id].hp = -1
		data.foxes[id].sp = -1

# ---------------------------------------------------------------- bonds

static func rank_for(points: int) -> int:
	var r := 0
	for k in D.BOND_POINTS.size():
		if points >= D.BOND_POINTS[k]:
			r = k
	return r

func bond_rank(a: String, b: String) -> int:
	return rank_for(data.bonds.get(Core.pair_key(a, b), 0))

## Adds bond points to a pair. Returns the new rank if it went up, else -1.
func add_bond(a: String, b: String, n: int) -> int:
	var k := Core.pair_key(a, b)
	var before := rank_for(data.bonds[k])
	data.bonds[k] = mini(D.BOND_POINTS[-1], data.bonds[k] + n)
	var after := rank_for(data.bonds[k])
	return after if after > before else -1

func bond_ranks() -> Dictionary:
	var out := {}
	for k in data.bonds:
		out[k] = rank_for(data.bonds[k])
	return out

# ---------------------------------------------------------------- roles

## True if giving `role` to `id` (a swap with its holder) would leave the lead on the front line.
func can_assign(role: String, id: String) -> bool:
	var lead: String = data.lead
	if role == "harness":
		return id != lead
	# The reverse swap: the lead holds `role` and `id` comes off the Harness, so the lead would go there.
	return not (data.roles[role] == lead and role_of(id) == "harness")

## Gives `role` to `id`; whoever held it takes the slot `id` held. Refuses (returns false) any swap
## that would put the lead on the Harness.
func assign(role: String, id: String) -> bool:
	if not can_assign(role, id):
		return false
	var old: String = data.roles[role]
	var other := role_of(id)
	data.roles[role] = id
	if other != "":
		data.roles[other] = old
	return true

## Which fox should sit this one out against `foes` ([[id, lv], ...]): the one whose attacks the foes
## shrug off and whose weakness they hit. The lead never sits out. Returns the fox id.
func suggest_bench(foes: Array) -> String:
	var worst := ""
	var worst_s := INF
	for id in D.FOXES:
		if id == data.lead:
			continue
		var sc := 0.0
		var types := {}
		for sk in kit(id, ""):
			if D.SKILL[sk].kind == "attack":
				types[D.SKILL[sk].type] = true
			if D.SKILL[sk].kind == "heal":
				sc += 0.6
		for f in foes:
			var e: Dictionary = D.ENEMY[f[0]]
			for t in types:
				match e.aff.get(t, ""):
					"weak":
						sc += 2.0
					"absorb", "null":
						sc -= 1.0
			for m in e.moves:
				if D.SKILL[m[0]].get("type", "") == D.FOX[id].weak:
					sc -= 1.2
			if e.get("big", "") != "" and D.SKILL[e.big].get("type", "") == D.FOX[id].weak:
				sc -= 1.5
		if sc < worst_s:
			worst_s = sc
			worst = id
	return worst

## Puts `id` on the bench (Harness); the old Harness takes their role.
func bench(id: String) -> void:
	assign("harness", id)

func _kits(id: String) -> Dictionary:
	var out := {}
	for r in D.ROLES:
		out[r] = kit(id, r)
	return out

## The fight's party, in role order, Harness last.
func party() -> Array:
	var out := []
	for r in D.ROLES:
		var id: String = data.roles[r]
		var s := stats_of(id)
		var sp := sp_of(id)
		if r != "harness":
			sp = mini(s.msp, sp + [0, 2, 4, 7][clampi(data.base.get("server", 0), 0, 3)])
		out.append({"id": id, "lv": s.lv, "hp": hp_of(id), "sp": sp, "role": r, "mhp": s.mhp, "msp": s.msp,
			"atk": s.atk, "def": s.def, "agi": s.agi, "skills": kit(id, r), "kits": _kits(id)})
	return out

# ---------------------------------------------------------------- battles

## Only the ordinary room on History's final floor uses a private notebook.
func history_room() -> bool:
	return data.step == "field" and data.arc == 3 and data.field.get("floor", -1) == FLOORS.size() \
		and here().kind in ["start", "battle"]

func history_facts() -> Dictionary:
	var facts := {}
	for foe in node_foes(node(1)):
		var id: String = foe[0]
		var learned = data.known.get(id, {})
		for type in D.TYPES:
			var key: String = id + "/" + type
			var affinity: String = D.ENEMY[id].aff.get(type, "normal")
			facts[key] = {"id": id, "type": type, "label": "%s · %s: %s" % [
				D.ENEMY[id].name, D.TYPE_NAMES[type], affinity],
				"priority": 0 if affinity == "weak" else (2 if affinity == "normal" else 1),
				"hint": not (learned is Dictionary and learned.get(type) == true)}
	return facts

## Offer hints only once all relevant learned facts have been selected.
func history_choices(picks: Array) -> Dictionary:
	var facts := history_facts()
	var choices := {}
	var hints := {}
	for key in facts:
		if key in picks:
			continue
		if facts[key].hint:
			hints[key] = facts[key]
		else:
			choices[key] = facts[key]
	if not choices.is_empty():
		return choices
	# Reveal only the missing facts. Prefer a weakness over a neutral match.
	var keys := hints.keys()
	keys.sort_custom(func(a, b): return hints[a].priority < hints[b].priority)
	for key in keys.slice(0, 3 - picks.size()):
		choices[key] = hints[key]
	return choices

func history_notes() -> Dictionary:
	var picks = data.field.get("history_notes")
	if not picks is Array or picks.size() != 3:
		return {}
	var notes := {}
	var seen := []
	for key in picks:
		var facts := history_choices(seen)
		if not key is String or not facts.has(key):
			return {}
		var fact: Dictionary = facts[key]
		if not notes.has(fact.id):
			notes[fact.id] = {}
		notes[fact.id][fact.type] = true
		seen.append(key)
	return notes

## Both routes end with an ordinary battle, rest, then stairs. A saved
## fourth-floor boss map predates the rule and must not record a Scan.
func foundry_scan_room() -> bool:
	if data.step != "field" or data.arc != 4 or data.field.get("floor", -1) != FLOORS.size() - 1:
		return false
	var map: Dictionary = data.field.map
	return map.nodes.back().kind == "stairs" and here().kind == "battle" and here().row == map.rows - 3

func foundry_opening() -> String:
	var scanned = data.field.get("foundry_scanned")
	if not scanned is bool or data.step != "field" or data.arc != 4 \
			or data.field.get("floor", -1) != FLOORS.size() or here().kind != "battle":
		return ""
	return "crew_first" if scanned else "enemies_first"

func battle_opts(seed: int) -> Dictionary:
	return {"difficulty": data.difficulty, "seed": seed, "hooks": data.field.get("hooks", {}), "base": data.base,
		"known": data.known, "bonds": bond_ranks(), "items": data.items, "lead": data.lead}

func new_battle(foes: Array, seed: int, ambush := false, teach := false, opening := "", kind := "") -> Core:
	var b := Core.new()
	var o := battle_opts(seed)
	o["ambush"] = ambush
	o["teach"] = teach
	o["opening"] = opening
	o["dashboard_baton"] = kind == "battle" and data.step == "field" and dashboard_link(here())
	if kind == "battle" and history_room() and here().kind == "battle":
		o.known = history_notes()
	if kind == "battle" and data.arc == 4 and data.field.get("floor", -1) == FLOORS.size():
		o.opening = foundry_opening()
	b.setup(party(), foes, o)
	return b

## After a won fight: HP/SP back to the run, XP to everyone, cash. Returns the level-up news.
func finish_battle(b: Core) -> Dictionary:
	# Save the winning attempt's Scan with the same checkpoint as its rewards.
	if b.phase == "won" and foundry_scan_room():
		data.field.foundry_scanned = b.stats.scans > 0
	var after := b.party_after()
	for id in after:
		data.foxes[id].hp = after[id].hp
		data.foxes[id].sp = after[id].sp
		# A Baton Pass to the Harness swapped roles: the swap stays.
		data.roles[after[id].role] = id
	var r := b.rewards()
	data.cash += r.cash
	var news := {}
	for id in D.FOXES:
		var got := add_xp(id, r.xp)
		if got.levels > 0 or not got.learned.is_empty():
			news[id] = got
	for k in ["weak_hits", "all_outs", "batons", "duals"]:
		data.stats[k] += b.stats[k]
	data.stats.battles += 1
	# Foxes who passed each other the baton, or pulled off a dual tech, grow a little closer.
	var ranked := []
	var seen := {}
	for e in b.events:
		var pair := ""
		if e.t == "baton":
			pair = Core.pair_key(b.units[e.from].id, b.units[e.to].id)
		elif e.t == "dual":
			pair = e.key
		if pair != "" and not seen.has(pair):
			seen[pair] = true
			var p := pair.split("|")
			var up := add_bond(p[0], p[1], 1)
			if up > 0:
				ranked.append([p[0], p[1], up])
	return {"xp": r.xp, "cash": r.cash, "news": news, "rank_up": ranked}

## Which fight this is, as long as the crew hasn't moved on from it.
func _where() -> String:
	return "%s %d %d %d %d %d" % [data.step, data.arc, data.field.get("floor", -1), data.field.get("at", -1), data.day, data.slot]

## The fight here is won and its rewards are in. Saved like this, the game can be closed on the CLEAR card, or in the
## scenes after it, and come back to that card instead of the fight (Vig, Dec 23).
func mark_won(res: Dictionary) -> void:
	data["won"] = {"at": _where(), "res": res, "read": false, "scenes": 0}

## Whether the save already holds this very win, whatever became of the saves since: the same run, to the last point of
## XP, with the same fight won. Another run's win in the same place is not this one (Vig, Dec 23).
func win_is_kept() -> bool:
	if won_here().is_empty():
		return false
	var cfg := SaveFile.read(save_path, func(c): return not run_in(c).is_empty(), false)
	var kept := run_in(cfg) if cfg != null else {}
	if not kept.get("won") is Dictionary:
		return false
	var mine: Dictionary = str_to_var(var_to_str(data))      # as a file would give it back
	for run in [mine, kept]:
		for k in ["read", "scenes"]:                         # how far past the card may differ
			run.won.erase(k)
		run.stats.erase("play")                              # and the clock runs on while the card is up
	return mine == kept

## The CLEAR card has been read, and so many of the bond scenes after it seen: closed now, none of them comes again.
func mark_read(scenes: int) -> void:
	if data.get("won") is Dictionary:
		data.won["read"] = true
		data.won["scenes"] = scenes

## How far the player got after the fight that was won here: -1 is not past the CLEAR card, otherwise bond scenes seen.
func read_here() -> int:
	if won_here().is_empty() or not data.won.get("read") is bool or not data.won.read:
		return -1
	return maxi(0, data.won.scenes) if data.won.get("scenes") is int else 0

## What the CLEAR card says, if the fight here is already won; otherwise nothing.
func won_here() -> Dictionary:
	var w = data.get("won")
	if not w is Dictionary or not w.get("at") is String or w.at != _where():
		return {}
	# The save is only a text file: what isn't right in it is left off the card, and the fight stays won.
	var r = w.get("res")
	var out := {"xp": 0, "cash": 0, "news": {}, "rank_up": []}
	if not r is Dictionary:
		return out
	for k in ["xp", "cash"]:
		if r.get(k) is int:
			out[k] = r[k]
	if r.get("news") is Dictionary:
		for id in D.FOXES:           # in the card's own order: the file has them by name
			var n = r.news.get(id)
			if n is Dictionary and n.get("levels") is int and n.get("learned") is Array:
				out.news[id] = {"levels": n.levels, "learned": n.learned.filter(func(s): return s in D.SKILL)}
	if r.get("rank_up") is Array:
		out.rank_up = r.rank_up.filter(func(b): return b is Array and b.size() == 3 and b[0] in D.FOXES and b[1] in D.FOXES and b[2] is int)
	return out

# ---------------------------------------------------------------- the field

const FLOORS := [
	[["start"], ["battle", "cache"], ["battle", "hook", "battle"], ["rest", "battle"], ["battle", "event", "battle"], ["battle", "cache"], ["stairs"]],
	[["start"], ["battle", "battle"], ["event", "battle", "cache"], ["battle", "hook"], ["battle", "rest", "battle"], ["battle", "battle"], ["stairs"]],
	[["start"], ["battle", "cache"], ["battle", "hook", "battle"], ["event", "battle"], ["battle", "rest"], ["battle", "battle"], ["mid"]],
	[["start"], ["battle", "event"], ["battle", "cache", "battle"], ["battle", "battle"], ["rest"], ["boss"]],
]

const PIPELINE_LAST_FLOOR := [
	["start"], ["battle", "event"], ["battle", "cache"], ["event", "battle"], ["rest"], ["boss"],
]
const ARCHIVE_LAST_FLOOR := [
	["start"], ["battle", "cache"], ["rest", "battle"], ["battle", "battle"], ["rest"], ["boss"],
]
const SHORT_LAST_FLOOR := [["start"], ["battle"], ["boss"]]
const PIPELINE_EVENT_AT_ROW := [{4: 0}, {2: 1}, {1: 2, 3: 3}, {1: 4, 2: 5}, {1: 6, 3: 7}]

static func make_floor(arc: int, floor_i: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (arc + 1) + 104729 * (floor_i + 1)
	var rows: Array
	if floor_i == FLOORS.size():
		rows = [PIPELINE_LAST_FLOOR, ARCHIVE_LAST_FLOOR, SHORT_LAST_FLOOR, SHORT_LAST_FLOOR, SHORT_LAST_FLOOR][arc]
	else:
		rows = FLOORS[floor_i]
	var nodes := []
	var row_ids := []
	for r in rows.size():
		var kinds: Array = rows[r].duplicate()
		# Shuffle the row so the hook isn't always in the middle.
		for k in range(kinds.size() - 1, 0, -1):
			var j := rng.randi() % (k + 1)
			var t = kinds[k]
			kinds[k] = kinds[j]
			kinds[j] = t
		var ids := []
		for c in kinds.size():
			var x := 0.5 if kinds.size() == 1 else float(c) / (kinds.size() - 1)
			ids.append(nodes.size())
			nodes.append({"id": nodes.size(), "row": r, "x": x, "kind": kinds[c], "links": [], "seed": rng.randi() % 100000})
		row_ids.append(ids)
	for r in rows.size() - 1:
		for a in row_ids[r]:
			for b in row_ids[r + 1]:
				if absf(nodes[a].x - nodes[b].x) <= 0.51:
					nodes[a].links.append(b)
		# Every node in the next row has a way in.
		for b in row_ids[r + 1]:
			var has := false
			for a in row_ids[r]:
				if b in nodes[a].links:
					has = true
			if not has:
				nodes[row_ids[r][0]].links.append(b)
	if arc == 0:
		# Keep existing node IDs, encounter seeds and links on the first four floors.
		for room in nodes:
			if floor_i in [2, 3] and room.kind == "cache" and room.row in PIPELINE_EVENT_AT_ROW[floor_i]:
				room.kind = "event"
	if floor_i == FLOORS.size() - 1:
		nodes.back().kind = "stairs"
	return {"arc": arc, "floor": floor_i, "nodes": nodes, "rows": rows.size()}

func start_arc(arc: int) -> void:
	data.arc = arc
	var hooks := {}
	for h in D.ARCS[arc].hooks:
		hooks[h] = false        # the villains cut every hook on the way in
	data.field = {"floor": 0, "at": 0, "visited": [0], "hooks": hooks, "map": make_floor(arc, 0)}
	if data.tired:
		for id in D.FOXES:
			data.foxes[id].hp = int(stats_of(id).mhp * 0.8)
		data.tired = false

func node(i: int) -> Dictionary:
	return data.field.map.nodes[i]

func here() -> Dictionary:
	return node(data.field.at)

func next_nodes() -> Array:
	return here().links

func move_to(i: int) -> void:
	data.field.at = i
	data.field.visited.append(i)

func next_floor() -> void:
	var f: int = data.field.floor + 1
	data.field.floor = f
	data.field.map = make_floor(data.arc, f)
	data.field.at = 0
	data.field.visited = [0]
	data.field.erase("archive_checked")

func field_floor_count() -> int:
	# Continue an already-generated four-floor map where it left off.
	if data.field.floor == FLOORS.size() - 1 and data.field.map.nodes.back().kind == "boss":
		return FLOORS.size()
	return FLOORS.size() + 1

## The pilot's right-hand light stays put; the deeper floors mark their first battle.
func pipeline_false_green(n: Dictionary) -> bool:
	return data.arc == 0 and data.field.floor > 0 and n.kind == "battle" and n.row == 1 and (data.field.floor != 1 or n.x > 0.5)

## A shelf can mislabel an untested attack. The report is separate from verified battle knowledge.
func archive_report(n: Dictionary) -> Dictionary:
	if data.arc != 1 or data.field.floor == 0 or n.kind != "battle" or n.row != 1 or n.id in data.field.get("archive_checked", []):
		return {}
	for foe in node_foes(n):
		var id: String = foe[0]
		var affinities: Dictionary = D.ENEMY[id].aff
		var known: Dictionary = data.known.get(id, {})
		var disputed := ""
		var weakness := ""
		for type in D.TYPES:
			if type in known:
				continue
			if affinities.get(type, "") == "weak":
				weakness = type
			else:
				disputed = type
		if disputed != "" and weakness != "":
			return {"id": id, "disputed": disputed, "weakness": weakness}
	return {}

func verify_archive_report(room_id: int, report: Dictionary) -> bool:
	var id: String = report.id
	if not data.known.has(id):
		data.known[id] = {}
	data.known[id][report.disputed] = true
	data.known[id][report.weakness] = true
	var checked: Array = data.field.get("archive_checked", [])
	if room_id not in checked:
		checked.append(room_id)
	data.field["archive_checked"] = checked
	return save()

func pipeline_event_index(n: Dictionary) -> int:
	if data.arc != 0 or n.kind != "event":
		return -1
	return PIPELINE_EVENT_AT_ROW[data.field.floor].get(n.row, -1)

func mark_room_done(id: int) -> void:
	if not data.field.has("done"):
		data.field.done = []
	if id not in data.field.done:
		data.field.done.append(id)

func _field_bond_reward(room: int, first: String, second: String) -> Dictionary:
	var key := Core.pair_key(first, second)
	var previous: int = data.bonds[key]
	var rank := add_bond(first, second, 1)
	mark_room_done(room)
	return {"gained": data.bonds[key] > previous, "rank": rank}

## Save the choice's reward, room completion and any earned scene together.
func keep_pipeline_event(n: Dictionary, first: String, second: String) -> Dictionary:
	if n.id in data.field.get("done", []):
		return {"gained": false, "rank": -1}
	var reward := _field_bond_reward(n.id, first, second)
	if reward.rank > 0:
		data.field.pipeline_bond = {"room": n.id, "first": first, "second": second, "rank": reward.rank}
	save()
	return reward

## The lead is fixed for a run, so this seeded selection survives Continue and old map saves.
func archive_event_id(n: Dictionary) -> String:
	if data.arc != 1 or n.kind != "event" or data.field.floor >= Archive.BY_FLOOR.size():
		return ""
	var ids: Array = Archive.BY_FLOOR[data.field.floor]
	return ids[(n.seed + D.FOXES.find(data.lead)) % ids.size()]

func keep_archive_event(n: Dictionary, choice: String) -> bool:
	var id := archive_event_id(n)
	if id == "" or n != here() or n.id in data.field.get("done", []) or not Archive.EVENTS[id].options.has(choice):
		return false
	var pair: Array = Archive.EVENTS[id].options[choice].pair
	var reward := _field_bond_reward(n.id, pair[0], pair[1])
	data.field["archive_event"] = {"room": n.id, "id": id, "choice": choice,
		"stage": "reward", "rank": reward.rank, "gained": reward.gained}
	save()
	return true

## A paid choice resumes its current presentation without invoking the reward again.
func pending_archive_event() -> Dictionary:
	var pending = data.field.get("archive_event")
	if data.arc != 1 or not pending is Dictionary or pending.get("room", -1) != data.field.get("at", -2):
		return {}
	var id := archive_event_id(here())
	# Before the alternate was added, every floor-four choice was Event 07.
	# An already-earned reply must keep its original branch even on an 08 seed.
	if id == "ARCH_EVT_08" and pending.get("id") == "ARCH_EVT_07" and here().id in data.field.get("done", []):
		id = "ARCH_EVT_07"
	if id == "" or pending.get("id") != id or not Archive.EVENTS[id].options.has(pending.get("choice")):
		return {}
	if (pending.get("stage") not in ["reward", "reply", "bond"] or not pending.get("rank") is int
			or pending.rank < -1 or pending.rank == 0 or pending.rank > D.BOND_MAX or not pending.get("gained") is bool):
		return {}
	return pending

func archive_event_stage(stage: String) -> void:
	data.field.archive_event.stage = stage
	save()

func complete_archive_event() -> void:
	data.field.erase("archive_event")
	save()

## Only a saved event scene for the current room can be resumed.
func pending_pipeline_bond() -> Dictionary:
	var pending = data.field.get("pipeline_bond")
	if data.arc != 0 or not pending is Dictionary or pending.get("room", -1) != data.field.get("at", -2):
		return {}
	var first = pending.get("first")
	var second = pending.get("second")
	var rank = pending.get("rank")
	if not first in D.FOXES or not second in D.FOXES or first == second or not rank is int or rank < 1 or rank > D.BOND_MAX:
		return {}
	return pending

func complete_pipeline_bond() -> void:
	data.field.erase("pipeline_bond")
	save()

func play_time_label() -> String:
	var seconds := floori(maxf(0.0, float(data.stats.get("play", 0.0))))
	return "%d:%02d:%02d" % [floori(seconds / 3600.0), floori(seconds / 60.0) % 60, seconds % 60]

func node_level(n: Dictionary) -> int:
	var arc: Dictionary = D.ARCS[data.arc]
	var t := minf(1.0, float(data.field.floor * 7 + n.row) / 26.0)
	return int(round(lerpf(arc.lv[0], arc.lv[1], t)))

## Whether `n` is the Dashboard's floor five room, which has its own enemies and the Baton Pass rule.
func dashboard_link(n: Dictionary) -> bool:
	return data.arc == 2 and data.field.get("floor", -1) == FLOORS.size() and n.kind == "battle"

## The enemies a node holds: [[id, lv], ...].
func node_foes(n: Dictionary) -> Array:
	var arc: Dictionary = D.ARCS[data.arc]
	match n.kind:
		"mid":
			var out := [[arc.mid[0], arc.mid_lv]]
			return out
		"boss":
			return [[arc.pair[0], arc.boss_lv], [arc.pair[1], arc.boss_lv]]
	var group: Array = D.DASHBOARD_LINK.foes if dashboard_link(n) else arc.pool[(n.seed + data.field.floor) % arc.pool.size()]
	var lv := node_level(n)
	var out := []
	for k in group.size():
		out.append([group[k], lv + (k % 2)])
	return out

func hook_at_floor() -> String:
	var hooks: Array = D.ARCS[data.arc].hooks
	return hooks[mini(data.field.floor, hooks.size() - 1)]

func restore_hook(h: String) -> void:
	data.field.hooks[h] = true

func rest() -> void:
	restore_all()

func cache_reward(n: Dictionary) -> Dictionary:
	var items := ["coffee", "energy", "snack", "duck"]
	var it: String = items[n.seed % items.size()]
	var cash: int = 40 + data.arc * 30
	data.cash += cash
	data.items[it] = data.items.get(it, 0) + 1
	return {"cash": cash, "item": it}

# ---------------------------------------------------------------- studio days

func days_left() -> int:
	return D.DAYS_BETWEEN * D.SLOTS.size() - (data.day * D.SLOTS.size() + data.slot)

func start_days() -> void:
	data.day = 0
	data.slot = 0
	restore_all()

func is_evening() -> bool:
	return data.slot == 1

func can_do(act: String) -> bool:
	var a: Dictionary = D.ACTIVITY[act]
	if a.get("evening", false) and not is_evening():
		return false
	if data.cash < a.get("cost", 0):
		return false
	return true

## Does an activity. args: {"a": fox, "b": fox} or {"room": id} or {"buy": item}. Returns what happened:
## {"lines": [...], "rank_up": [[a, b, rank], ...], "spar": bool, "spends": bool}
func do_activity(act: String, args := {}) -> Dictionary:
	var a: Dictionary = D.ACTIVITY[act]
	var out := {"lines": [], "rank_up": [], "spar": false, "spends": not a.get("free", false)}
	data.cash -= a.get("cost", 0)
	match a.pick:
		"pair":
			var x: String = args.a
			var y: String = args.b
			var r := add_bond(x, y, a.bond)
			if r > 0:
				out.rank_up.append([x, y, r])
			if a.has("xp"):
				add_xp(x, a.xp)
				add_xp(y, a.xp)
			out.lines.append("%s and %s: +%d bond." % [D.FOX[x].name, D.FOX[y].name, a.bond])
		"one":
			var got := add_xp(args.a, a.xp)
			out.lines.append("%s trains. +%d XP%s." % [D.FOX[args.a].name, a.xp, " and a level" if got.levels > 0 else ""])
		"none":
			if act == "crunch":
				data.cash += a.cash
				data.tired = true
				out.lines.append("+%d budget. The crew is tired." % a.cash)
			elif act == "rest":
				data.tired = false
				for k in data.bonds.keys():
					var p: PackedStringArray = k.split("|")
					var r := add_bond(p[0], p[1], 1)
					if r > 0:
						out.rank_up.append([p[0], p[1], r])
				out.lines.append("Everyone rests. Tiredness cleared, +1 bond all round.")
		"base":
			var room: String = args.room
			var lvl: int = data.base.get(room, 0)
			var cost: int = D.BASE[room].costs[lvl]
			data.cash -= cost
			data.base[room] = lvl + 1
			out.lines.append("%s upgraded: %s." % [D.BASE[room].name, D.BASE[room].text[lvl]])
		"shop":
			var it: String = args.buy
			data.cash -= D.ITEM[it].price
			data.items[it] = data.items.get(it, 0) + 1
			out.lines.append("Bought %s." % D.ITEM[it].name)
		"spar":
			# The fight is tonight's: the slot is charged once, by finish_spar(), after it.
			out.spar = true
	if out.spends and not out.spar:
		_advance_slot()
	return out

func can_upgrade(room: String) -> bool:
	var lvl: int = data.base.get(room, 0)
	return lvl < 3 and data.cash >= D.BASE[room].costs[lvl]

func spar_foes() -> Array:
	var arc: Dictionary = D.ARCS[mini(data.arc, D.ARCS.size() - 1)]
	var lv: int = arc.lv[1]
	return [[arc.pool[data.day % arc.pool.size()][0], lv], [arc.pool[(data.day + 2) % arc.pool.size()][0], lv]]

## After a won sparring fight: the evening it took is spent (exactly one slot).
func finish_spar() -> void:
	_advance_slot()

func _advance_slot() -> void:
	data.slot += 1
	if data.slot >= D.SLOTS.size():
		data.slot = 0
		data.day += 1

func days_done() -> bool:
	return data.day >= D.DAYS_BETWEEN
