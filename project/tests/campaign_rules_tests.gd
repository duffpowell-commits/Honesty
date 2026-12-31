extends SceneTree
## The battle rules one at a time: a weakness knocks down and gives One More; hitting a downed enemy
## doesn't; all down opens SHIP IT; Baton Pass boosts and the Harness pass swaps roles; only the
## Reviewer scans, free once a turn; dual techs need the bond rank; a cut hook stops working; the
## run keeps a Harness swap; studio days run out after three. Last line CAMPAIGN RULES PASS/FAIL.

const D = preload("res://campaign/data.gd")
const State = preload("res://campaign/state.gd")
const Core = preload("res://campaign/battle_core.gd")

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func fresh_battle(foes: Array, bonds := {}) -> Core:
	var s := State.new(State.fresh("vig"))
	for id in D.FOXES:
		s.data.foxes[id].lv = 10
	var b := Core.new()
	var o := s.battle_opts(3)
	o.bonds = bonds if not bonds.is_empty() else s.bond_ranks()
	o.hooks = {"lint": true, "guard": true, "budget": true}
	b.setup(s.party(), foes, o)
	# Hand the turn to the first fox, whoever is fastest. Enemies are made tough enough that no
	# single hit here finishes them: these checks are about knockdowns, not kills.
	for i in b.alive(1):
		b.units[i].hp = 5000
		b.units[i].mhp = 5000
	while b.phase == "enemy":
		b.enemy_turn()
	return b

func fox_index(b: Core, id: String) -> int:
	for i in b.units.size():
		if b.units[i].side == 0 and b.units[i].id == id:
			return i
	return -1

## The rules tests save and reload a run. They do it in a file of their own, never the player's
## user://campaign_v1.cfg (Codex re-review of 1354923), and put the path back when done.
const TEST_SAVE := "user://campaign_rules_test.cfg"

func _init() -> void:
	var real_save := State.save_path
	State.save_path = TEST_SAVE
	_run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	State.save_path = real_save
	print("CAMPAIGN RULES PASS" if fails == 0 else "CAMPAIGN RULES FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)

func _run() -> void:
	check(State.save_path == TEST_SAVE, "the rules tests save to their own file")
	# Weakness: Lint Gremlin is weak to Build. Claude's Hotfix Jab knocks it down: One More.
	var b := fresh_battle([["lint", 3], ["lint", 3]])
	var claude := fox_index(b, "claude")
	b.cur = claude
	b.phase = "input"
	var foe: int = b.alive(1)[0]
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": foe})
	check(b.units[foe].down, "a Build hit on a Build-weak enemy knocks it down")
	check(b.extra and b.cur == claude, "knocking a standing enemy down gives One More to the same fox")
	# Knocked down in the middle of winding up a big move, it loses the move too, as the red warning says: "Guard, or knock
	# it down first." It used to get up and land it a round later (Vig's play of PR 46).
	var wound := fresh_battle([["creep", 3]])
	var creep: int = wound.alive(1)[0]
	wound.units[creep].charging = "big_build"
	wound.units[creep].hits = wound.units[creep].down_hits - 1
	wound.units[creep].hp = 9000
	wound.cur = fox_index(wound, "vig")
	wound.phase = "input"
	var stopper: String = wound.units[wound.cur].skills.filter(func(k): return D.SKILL[k].kind == "attack" and wound.units[creep].aff.get(D.SKILL[k].type, "") == "weak")[0]
	wound.act({"kind": "skill", "skill": stopper, "target": creep})
	check(wound.units[creep].down and wound.units[creep].charging == "", "a knock-down takes the wound-up move with it (down %s, still winding up '%s')" % [wound.units[creep].down, wound.units[creep].charging])
	var legal_kinds := b.legal().map(func(a): return a.kind)
	check("baton" in legal_kinds, "One More in hand offers Baton Pass")
	check(not "all_out" in legal_kinds, "SHIP IT is not offered while an enemy still stands")
	# Hitting the downed one again: no One More.
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": foe})
	check(not b.extra or b.cur != claude, "hitting an enemy that's already down gives no One More")

	# All down: SHIP IT.
	b = fresh_battle([["lint", 3], ["lint", 3]])
	claude = fox_index(b, "claude")
	b.cur = claude
	b.phase = "input"
	var foes := b.alive(1)
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": foes[0]})
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": foes[1]})
	check(b.all_down() and b.extra, "two knockdowns in a row: every enemy is down and a One More is in hand")
	check("all_out" in b.legal().map(func(a): return a.kind), "every enemy down offers SHIP IT")
	var hp_before := 0
	for i in foes:
		hp_before += b.units[i].hp
	b.act({"kind": "all_out"})
	var hp_after := 0
	for i in foes:
		hp_after += b.units[i].hp
	check(hp_after < hp_before and b.stats.all_outs == 1, "SHIP IT hits every enemy")

	# Baton Pass to a front-line fox: boost; to the Harness: they swap roles.
	b = fresh_battle([["lint", 3], ["lint", 3], ["lint", 3]])
	claude = fox_index(b, "claude")
	var draper := fox_index(b, "draper")
	check(b.bench == draper and b.units[draper].role == "harness", "Draper starts on the Harness")
	b.cur = claude
	b.phase = "input"
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": b.alive(1)[0]})
	b.act({"kind": "baton", "to": draper})
	check(b.cur == draper and b.units[draper].role == "builder" and b.units[claude].role == "harness" and b.bench == claude,
		"a Baton Pass to the Harness swaps them in, in the passer's role")
	check(b.baton_boost() > 1.0, "the baton receiver hits harder")
	var s := State.new(State.fresh("vig"))
	b = s.new_battle([["lint", 2]], 5)
	claude = fox_index(b, "claude")
	draper = fox_index(b, "draper")
	b.units[claude].role = "harness"
	b.units[draper].role = "builder"
	var last: int = b.alive(1)[0]
	b.units[last].hp = 0
	b.units[last].ko = true
	s.finish_battle(b)
	check(s.data.roles.builder == "draper" and s.data.roles.harness == "claude", "a swap made in a fight stays after it")

	# Scan: only the Reviewer, free, once a turn.
	b = fresh_battle([["halluc", 5]])
	var torque := fox_index(b, "torque")
	b.cur = claude
	b.phase = "input"
	check(not "scan" in b.legal().map(func(a): return a.kind), "only the Reviewer can scan")
	b.cur = torque
	b.known.clear()
	var target: int = b.alive(1)[0]
	b.act({"kind": "scan", "target": target})
	check(b.cur == torque and b.phase == "input", "scanning doesn't end the turn")
	check(b.known.has("halluc") and b.known.halluc.size() == 5, "a scan shows every type")
	check(not "scan" in b.legal().map(func(a): return a.kind), "one free scan a turn")

	# Dual techs need the bond rank.
	var low := fresh_battle([["lint", 3]], {"claude|vig": 1})
	var vig := fox_index(low, "vig")
	low.cur = vig
	low.phase = "input"
	check(low.duals_ready(vig).is_empty(), "no dual tech below its bond rank")
	var high := fresh_battle([["lint", 3]], {"claude|vig": 2})
	vig = fox_index(high, "vig")
	high.cur = vig
	high.phase = "input"
	var ready := high.duals_ready(vig).map(func(d): return d.key)
	check("claude|vig" in ready, "Ship of Theseus unlocks at bond rank 2")

	# Hooks: the guard hook holds a fox at 1 HP once; cut, it doesn't.
	b = fresh_battle([["brute", 20]])
	vig = fox_index(b, "vig")
	b.units[vig].hp = 1
	b._strike(b.alive(1)[0], vig, 200, "none")
	check(b.units[vig].hp == 1 and not b.units[vig].ko, "the guard hook keeps a fox standing once")
	b.hooks.guard = false
	b._strike(b.alive(1)[0], vig, 200, "none")
	check(b.units[vig].ko, "with the guard hook cut, the fox goes down")

	# Studio days: three days of two slots, then the next arc.
	s = State.new(State.fresh("torque"))
	s.start_arc(0)
	s.start_days()
	var n := 0
	while not s.days_done() and n < 20:
		s.do_activity("review_session", {"a": "vig", "b": "blitzo"})
		n += 1
	check(n == D.DAYS_BETWEEN * D.SLOTS.size(), "three studio days are %d slots (got %d)" % [D.DAYS_BETWEEN * 2, n])
	check(s.bond_rank("vig", "blitzo") >= 2, "spending the days together raises a bond")
	var cash: int = s.data.cash
	s.do_activity("shop", {"buy": "coffee"})
	check(s.data.cash == cash - D.ITEM.coffee.price, "the supply run is free of time but not of budget")

	# Nobody picks a leader (Duff, Dec 30: "Cut it"): a new run is Vig's, and a save from when they could still loads.
	check(State.fresh().lead == "vig", "a new run says its Lead lines as Vig")
	for who in D.FOXES:
		State.new(State.fresh(who)).save()
		var old := State.new(State.load_run())
		check(old.data.get("lead", "") == who, "a run begun with %s leading loads with %s leading" % [who, who])
		old.assign("harness", who)
		check(old.data.roles.harness == who and old.data.roles.values().size() == 5, "%s can sit out all the same" % who)
	State.erase()

	# A mood nobody has a picture for shows the resting one.
	var UI = load("res://campaign/ui.gd")
	for id in D.FOXES:
		check(UI.PORTRAITS.has(id), "%s has a painting for his lines, not a letter" % id)
	for id in UI.PORTRAITS:
		for mood in ["", "calm"] + UI.MOODS:
			var tex: Texture2D = UI.portrait_texture(id, mood)
			var own := "res://portraits/%s_%s.png" % [id, mood]
			var want: Texture2D = load(own) if mood in UI.MOODS and ResourceLoader.exists(own) else UI.PORTRAITS[id]
			check(tex == want, "portrait %s %s shows %s" % [id, mood if mood != "" else "neutral", "its own painting" if want != UI.PORTRAITS[id] else "the neutral painting"])
	# Every mood has its picture for every fox, and every line with a mood is still in the script.
	for id in D.FOXES:
		for mood in UI.MOODS:
			check(ResourceLoader.exists("res://portraits/%s_%s.png" % [id, mood]), "%s has a picture for %s" % [id, mood])
	check(UI.portrait_texture("duff") == UI.DOOR, "Duff has a picture, not a letter")
	var Moods = load("res://campaign/moods.gd")
	var script := FileAccess.get_file_as_string("res://campaign/story.gd") + FileAccess.get_file_as_string("res://campaign/archive_events.gd")
	for mood in Moods.LINES:
		check(mood in UI.MOODS, "%s is a mood" % mood)
		for words in Moods.LINES[mood]:
			check(": " + words in script, "a %s line is still said: %s" % [mood, words])
	# Codex review of 8d7fc12, finding 1: night shift sparring costs exactly the evening it's on, and
	# its opponents are tonight's, not tomorrow's.
	s = State.new(State.fresh("vig"))
	s.start_arc(0)
	s.start_days()
	s.do_activity("review_session", {"a": "vig", "b": "torque"})      # day 1 daytime
	check(s.is_evening() and s.data.day == 0, "day 1 evening before sparring")
	var tonight := s.spar_foes()
	var res := s.do_activity("spar")
	check(res.spar and s.data.day == 0 and s.is_evening(), "choosing to spar doesn't spend the slot before the fight")
	check(s.spar_foes() == tonight, "the sparring opponents are tonight's")
	s.finish_spar()                                                    # a win (a retry replays the same evening)
	check(s.data.day == 1 and not s.is_evening(), "a won spar spends exactly one slot: day 2 daytime is next (day %d slot %d)" % [s.data.day + 1, s.data.slot])
	while s.data.day < D.DAYS_BETWEEN - 1 or not s.is_evening():
		s.do_activity("review_session", {"a": "vig", "b": "torque"})
	s.do_activity("spar")
	check(not s.days_done(), "sparring on the last evening still leaves that evening for the fight")
	s.finish_spar()
	check(s.days_done() and s.data.day == D.DAYS_BETWEEN, "the last evening's spar ends the days, no slot lost or gained")

	# Codex re-review: a lost spar restored and retried, then won, still costs one slot in all.
	s = State.new(State.fresh("vig"))
	s.start_arc(0)
	s.start_days()
	s.do_activity("review_session", {"a": "vig", "b": "torque"})
	s.do_activity("spar")
	var before := [s.data.day, s.data.slot]
	var foes_tonight := s.spar_foes()
	var snap := s.snapshot()                                           # what campaign.fight() keeps
	var lost := s.new_battle(foes_tonight, 1)
	for i in lost.front:
		lost.units[i].hp = 0
		lost.units[i].ko = true
	lost._next()
	check(lost.phase == "lost", "the first sparring attempt is lost")
	s.data = snap.duplicate(true)                                      # a loss puts everything back
	check([s.data.day, s.data.slot] == before and s.spar_foes() == foes_tonight, "after the loss it's still the same evening, same opponents")
	var won := s.new_battle(s.spar_foes(), 32)
	for i in won.alive(1):
		won.units[i].hp = 0
		won.units[i].ko = true
	won._next()
	check(won.phase == "won", "the retry is won")
	s.finish_battle(won)
	s.finish_spar()
	check(s.data.day == before[0] + 1 and s.data.slot == 0, "loss, retry, win: exactly one slot charged across both attempts")

	# Any fox can take any job or go on the Harness, Vig too, by the roles screen's swap or by a Baton Pass.
	s = State.new(State.fresh("vig"))
	check(s.role_of("vig") == "orchestrator" and s.data.roles.harness == "draper", "Vig leads as Orchestrator, Draper on the Harness")
	s.assign("orchestrator", "draper")
	check(s.role_of("vig") == "harness" and s.data.roles.orchestrator == "draper", "giving Vig's job to Draper puts Vig on the Harness")
	s.assign("orchestrator", "vig")
	s.assign("builder", "draper")
	check(s.role_of("vig") == "orchestrator" and s.data.roles.harness == "claude", "and back again; Claude can go too")
	b = s.new_battle([["lint", 3], ["lint", 3]], 5)
	for i in b.alive(1):
		b.units[i].hp = 5000
	vig = fox_index(b, "vig")
	b.cur = vig
	b.phase = "input"
	b.extra = true
	b.chain = [vig]
	var to_bench := b.legal().filter(func(a): return a.kind == "baton" and a.to == b.bench)
	check(to_bench.size() == 1, "Vig is offered a Baton Pass to the Harness like anybody else")
	b.bench_stays = true
	check(not b.can_baton(b.bench), "but not to one who stays where he is")
	b.bench_stays = false
	var in_now: int = b.bench
	b.act({"kind": "baton", "to": b.bench})
	check(b.units[vig].role == "harness" and b.cur == in_now and b.units[in_now].role == "orchestrator", "a Baton Pass from Vig to the Harness swaps them")
	for i in b.alive(1):
		b.units[i].ko = true
		b.units[i].hp = 0
	s.finish_battle(b)
	s.save()
	var again := State.new(State.load_run())
	check(again.data.roles.builder == "draper" and again.data.roles.harness == "vig" and again.data.roles.orchestrator == "claude",
		"after the win and a reload both swaps hold: Draper builds, Claude calls the shots, Vig is on the Harness")

	# Finding 3: a Harness handoff rebuilds both kits at once.
	b = fresh_battle([["lint", 3], ["lint", 3]])
	claude = fox_index(b, "claude")
	draper = fox_index(b, "draper")
	check("patch" in b.units[claude].skills and not "patch" in b.units[draper].skills, "before the swap Claude (Builder) has Patch, Draper doesn't")
	b.cur = claude
	b.phase = "input"
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": b.alive(1)[0]})
	b.act({"kind": "baton", "to": draper})
	check(b.cur == draper and b.units[draper].role == "builder", "Draper swaps in as Builder")
	check("patch" in b.units[draper].skills, "Draper has Patch straight after the swap")
	check(b.legal().any(func(a): return a.kind == "skill" and a.skill == "patch"), "Patch is a legal action for Draper at once")
	check(not "patch" in b.units[claude].skills, "Claude, now on the Harness, loses the Builder-only Patch")
	check("hotfix_jab" in b.units[claude].skills, "Claude keeps his own skills")

	# Finding 4: a downed fox can't take the baton until it has stood up.
	b = fresh_battle([["lint", 3], ["lint", 3], ["lint", 3]])
	claude = fox_index(b, "claude")
	var blitzo := fox_index(b, "blitzo")
	b.units[blitzo].down = true
	b.cur = claude
	b.chain = [claude]           # as at the start of Claude's own turn
	b.phase = "input"
	b.act({"kind": "skill", "skill": "hotfix_jab", "target": b.alive(1)[0]})
	check(b.extra, "Claude has One More")
	check(not b.legal().any(func(a): return a.kind == "baton" and a.to == blitzo), "a downed fox isn't offered the baton")
	b.act({"kind": "baton", "to": blitzo})
	check(b.cur == claude and b.units[blitzo].down, "a pass to a downed fox does nothing")
	b.units[blitzo].down = false                                       # after its stand event
	check(b.legal().any(func(a): return a.kind == "baton" and a.to == blitzo), "once up, the fox can take the baton")
	b.act({"kind": "baton", "to": blitzo})
	check(b.cur == blitzo, "the pass goes through once the fox is up")

