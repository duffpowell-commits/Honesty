extends SceneTree
## Plays the whole campaign on the rules alone, start to credits, with the autoplayer: every field
## floor, every hook, every mid-boss and villain pair, every studio day. Proves it can be finished,
## and checks the difficulty is Persona-shaped: the smart player gets through on Normal with a few
## retries and never needs more than three on one fight; the button-masher does not get past the
## first villain pair. Prints one line per arc and "CAMPAIGN SIM PASS" at the end.
##
##   godot --headless --path project --script res://tests/campaign_sim.gd

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Core = preload("res://campaign/battle_core.gd")
const Auto = preload("res://campaign/autoplayer.gd")

var fails := []
var actions := 0

var trace := false
var link_saves := {}      # lead -> the Normal run as it walks into the Dashboard's floor five room

func _init() -> void:
	State.save_path = "user://campaign_sim.cfg"
	if "quick" in OS.get_cmdline_user_args():
		trace = true
		var q := play("vig", "normal", "smart", true)
		print("QUICK: finished=%s battles=%d losses=%d max_retries=%d %s" % [q.finished, q.battles, q.losses, q.max_retries, q.why])
		quit(0)
		return
	for lead in D.FOXES:
		var r := play(lead, "normal", "smart", lead == "vig")
		if not r.finished:
			fails.append("smart %s did not finish: %s" % [lead, r.why])
		elif r.max_retries > 3:
			fails.append("smart %s needed %d retries on one fight (brick wall)" % [lead, r.max_retries])
		print("LEAD %s: finished=%s battles=%d losses=%d max_retries=%d final_lv=%s actions=%d" % [lead, r.finished, r.battles, r.losses, r.max_retries, r.levels, r.actions])
	dashboard_link()
	var mash := play("vig", "normal", "mash", false)
	print("MASH: finished=%s reached arc %d (%s)" % [mash.finished, mash.arc + 1, mash.why])
	if mash.finished or mash.arc > 0:
		fails.append("a player who only presses Attack got past the first villain pair: too easy")
	var safe := play("claude", "safe", "smart", false)
	if not safe.finished or safe.losses > 1:
		fails.append("Safe Mode should be finishable with at most one loss: losses=%d" % safe.losses)
	print("SAFE: finished=%s losses=%d" % [safe.finished, safe.losses])
	if fails.is_empty():
		print("CAMPAIGN SIM PASS")
	else:
		for f in fails:
			print("FAIL: " + f)
		print("CAMPAIGN SIM FAIL")
	quit(0 if fails.is_empty() else 1)

func play(lead: String, diff: String, style: String, verbose: bool) -> Dictionary:
	var s := State.new(State.fresh(lead, diff))
	var out := {"finished": false, "battles": 0, "losses": 0, "max_retries": 0, "levels": "", "arc": 0, "why": "", "actions": 0}
	var start_actions := actions
	# The first fight, in the cold open.
	if not fight(s, [["tick", 1], ["flaky", 1]], 1, style, out, false, true):
		out.why = "tutorial"
		return out
	for arc in D.ARCS.size():
		out.arc = arc
		s.start_arc(arc)
		if arc in [2, 4]:
			s.data.step = "field"  # Include the Dashboard's Baton Pass rule, the Scan checkpoint and opening order.
		var hooks_restored := 0
		while true:
			var n := s.here()
			var kind: String = n.kind
			var ok := true
			if arc == 2 and s.data.field.floor == State.FLOORS.size() and kind == "battle" and diff == "normal" and style == "smart":
				link_saves[lead] = s.snapshot()
			match kind:
				"battle", "hook", "mid", "boss":
					if kind in ["mid", "boss"] and style == "smart":
						s.bench(s.suggest_bench(s.node_foes(n)))     # line up for the boss, as a player would
					var opening := ""
					if s.pipeline_false_green(n):
						opening = "crew_first" if style == "smart" else "enemies_first"
					ok = fight(s, s.node_foes(n), n.seed + arc * 1000, style, out,
						opening.is_empty() and kind == "battle" and n.seed % 3 == 0, false, opening)
					if ok and kind == "hook":
						s.restore_hook(s.hook_at_floor())
						hooks_restored += 1
				"rest":
					s.rest()
				"cache":
					s.cache_reward(n)
			if not ok:
				out.why = "%s at arc %d floor %d" % [kind, arc + 1, s.data.field.floor + 1]
				return out
			if kind == "boss":
				break
			if kind in ["stairs", "mid"]:
				s.next_floor()
				continue
			s.move_to(pick_next(s))
		if verbose:
			var lv := []
			for id in D.FOXES:
				lv.append(s.data.foxes[id].lv)
			print("  arc %d %s: hooks %d/3, levels %s, cash %d, battles %d, losses %d" % [arc + 1, D.ARCS[arc].pair_name, hooks_restored, lv, s.data.cash, out.battles, out.losses])
		if arc < D.ARCS.size() - 1:
			days(s, style, out)
	out.finished = true
	var lv := []
	for id in D.FOXES:
		lv.append(s.data.foxes[id].lv)
	out.levels = str(lv)
	out.actions = actions - start_actions
	return out

## Duff, Dec 30: "Make Dashboard floor 5 tougher." The crews that really get there (every lead, Normal) fight the room
## over and over, then walk into the Optimizers as the room left them: there is no rest between. "smart" passes only
## when it has to; "passer" hands every One More along, which is what the room's rule is about.
func dashboard_link() -> void:
	const N := 100
	if link_saves.size() != D.FOXES.size():
		fails.append("only %d of %d leads reached the Dashboard's floor five" % [link_saves.size(), D.FOXES.size()])
		return
	for style in ["smart", "passer"]:
		var all := {"won": 0, "one": 0, "two": 0, "def": 0, "boss": 0}
		var worst_boss := N
		for lead in link_saves:
			var boss := 0
			for k in N:
				var s := State.new(link_saves[lead].duplicate(true))
				var n := s.here()
				var b := s.new_battle(s.node_foes(n), n.seed + 2000 + k * 31, n.seed % 3 == 0, false, "", "battle")
				drive(b, style)
				all.won += int(b.phase == "won")
				all.one += int(b.phase == "won" and b.round_no == 1)
				all.two += int(b.stats.batons >= Core.DASHBOARD_BATON_LIMIT)
				all.def += int(b.dashboard_def_used)
				if b.phase != "won":
					continue
				s.finish_battle(b)
				s.move_to(s.next_nodes()[0])
				var pair := s.node_foes(s.here())
				s.bench(s.suggest_bench(pair))
				var after := s.new_battle(pair, s.here().seed + 2000 + k * 31, false, false, "", "boss")
				drive(after, "smart")
				boss += int(after.phase == "won")
			all.boss += boss
			worst_boss = mini(worst_boss, boss)
		var pct := {}
		for key in all:
			pct[key] = 100.0 * all[key] / (N * link_saves.size())
		print("DASHBOARD FLOOR 5 %s: won %.0f%%, in one round %.0f%%, second pass %.0f%%, DEF Up %.0f%%, boss first try %.0f%% (worst lead %d%%)" % [
			style, pct.won, pct.one, pct.two, pct.def, pct.boss, worst_boss])
		if pct.won < 95:
			fails.append("Dashboard floor 5 is a brick wall for a %s crew" % style)
		if pct.one > 15:
			fails.append("a %s crew clears Dashboard floor 5 in one round too often" % style)
		if style == "passer" and pct.def < 60:
			fails.append("the second Baton Pass's DEF Up hardly ever shows on Dashboard floor 5")
		if pct.boss < 70 or worst_boss < 45:
			fails.append("Dashboard floor 5 leaves a %s crew too worn out for the Optimizers" % style)

func drive(b: Core, style: String) -> void:
	var steps := 0
	while b.phase in ["input", "enemy"] and steps < 3000:
		steps += 1
		if b.phase == "enemy":
			b.enemy_turn()
			continue
		var a := {}
		if style == "passer" and b.extra and not b.all_down():
			for x in b.legal():
				if x.kind == "baton" and x.to != b.bench:
					a = x
					break
		b.act(a if not a.is_empty() else Auto.choose(b, "smart"))

func pick_next(s: State) -> int:
	var opts: Array = s.next_nodes()
	var hp := 0.0
	for id in D.FOXES:
		hp += float(s.hp_of(id)) / s.stats_of(id).mhp
	hp /= D.FOXES.size()
	var pref := ["hook", "rest", "battle", "cache", "event", "stairs", "mid", "boss"]
	if hp < 0.6:
		pref = ["rest", "cache", "event", "hook", "battle", "stairs", "mid", "boss"]
	for k in pref:
		for i in opts:
			if s.node(i).kind == k:
				return i
	return opts[0]

func fight(s: State, foes: Array, seed: int, style: String, out: Dictionary, ambush: bool, teach := false, opening := "") -> bool:
	var snap := s.snapshot()
	for attempt in 6:
		var kind: String = s.here().kind if s.data.arc in [2, 4] and s.data.step == "field" else ""
		var b := s.new_battle(foes, seed + attempt * 31, ambush, teach, opening, kind)
		var steps := 0
		while b.phase in ["input", "enemy"] and steps < 3000:
			steps += 1
			if b.phase == "input":
				var a := Auto.choose(b, style)
				b.act(a)
				actions += 1
			else:
				b.enemy_turn()
		out.battles += 1
		if trace:
			var hp := []
			for i in b.front:
				hp.append("%s %d/%d" % [b.units[i].id, b.units[i].hp, b.units[i].mhp])
			print("    fight %s -> %s in %d steps, rounds %d, %s" % [foes, b.phase, steps, b.round_no, hp])
		if b.phase == "won":
			out.last_reward = s.finish_battle(b)
			out.max_retries = maxi(out.max_retries, attempt)
			return true
		if steps >= 3000:
			fails.append("a fight never ended: %s" % [foes])
			return false
		out.losses += 1
		s.data = snap.duplicate(true)
		if style == "mash" and attempt >= 3:
			return false
	return false

func days(s: State, style: String, out: Dictionary) -> void:
	s.start_days()
	var pairs: Array = s.data.bonds.keys()
	var k := 0
	while not s.days_done():
		# Upgrade the base when it's affordable, otherwise build bonds; rest if tired on the last slot.
		var did := false
		for room in ["lab", "server", "kitchen", "dock", "wall"]:
			if s.can_upgrade(room) and s.data.cash > D.BASE[room].costs[s.data.base.get(room, 0)] + 80:
				s.do_activity("build_base", {"room": room})
				did = true
				break
		if did:
			continue
		if s.data.tired and s.days_left() == 1:
			s.do_activity("rest")
			continue
		for it in ["coffee", "duck"]:
			if s.data.items.get(it, 0) < 3 and s.data.cash >= D.ITEM[it].price + 60:
				s.do_activity("shop", {"buy": it})
		var p: PackedStringArray = pairs[(k * 3 + s.data.arc) % pairs.size()].split("|")
		k += 1
		if s.is_evening() and s.can_do("arcade"):
			s.do_activity("arcade", {"a": p[0], "b": p[1]})
		elif s.can_do("lunch"):
			s.do_activity("lunch", {"a": p[0], "b": p[1]})
		else:
			s.do_activity("review_session", {"a": p[0], "b": p[1]})
