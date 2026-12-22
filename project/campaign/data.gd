extends RefCounted
## Slop Wars campaign: every table the campaign runs on. Nothing here has state; state.gd holds the
## run, battle_core.gd the rules of a fight. Numbers that tune difficulty sit at the top so a
## balance pass changes one place (tests/campaign_sim.gd plays the whole campaign on them).

# ---------------------------------------------------------------- tuning

const DIFFICULTY := {
	"safe": {"name": "Safe Mode", "enemy_dmg": 0.6, "enemy_hp": 0.8, "note": "For the story. Mistakes are cheap."},
	"normal": {"name": "Normal", "enemy_dmg": 1.0, "enemy_hp": 1.0, "note": "Read the weakness chart and it will reward you."},
	"hard": {"name": "Crunch", "enemy_dmg": 1.3, "enemy_hp": 1.2, "note": "Every wasted turn hurts."}}
const WEAK_MULT := 1.5
const RESIST_MULT := 0.5
const CRIT_MULT := 1.6
const CRIT_BASE := 0.06
const DOWN_DMG_MULT := 1.25      # a downed target takes this much more
const BATON_BOOST := [1.0, 1.35, 1.6, 1.8]   # by baton passes in the chain
const ALL_OUT_POWER := 70.0      # per active fox, hits every enemy
const DAMAGE_K := 0.42
const GUARD_MULT := 0.5
const HARNESS_SP := 3            # per round to each active fox while a Harness is assigned
const HOOK_SP := 3               # the budget hook's extra per round
const VARIANCE := 0.08
const ENEMY_LV_K := 0.075       # how much an enemy's level multiplies its hits
const BOSS_HP_K := 0.07
const MOB_HP_K := 0.2
const CASH_K := 0.55
const VILLAIN_HP := 1.6           # each of a pair; there are two of them
const ENEMY_CRIT := 0.03
const MID_HP := 2.4
const ALL_OUT_BOSS := 0.5

# ---------------------------------------------------------------- the weakness chart

const TYPES := ["build", "break", "review", "test", "ship"]
const TYPE_NAMES := {"build": "Build", "break": "Break", "review": "Review", "test": "Test", "ship": "Ship", "none": "Hit"}
const TYPE_COLORS := {"build": Color("#5fb3ff"), "break": Color("#ff6a4a"), "review": Color("#c58cff"),
	"test": Color("#7ee07a"), "ship": Color("#ffc542"), "none": Color("#e9e4f2")}
const TYPE_ICONS := {"build": "Bu", "break": "Br", "review": "Rv", "test": "Ts", "ship": "Sh", "none": ""}

# ---------------------------------------------------------------- the crew

const FOXES := ["vig", "blitzo", "torque", "claude", "draper"]
## base: hp, sp, atk, def, agi at level 1; grow: the same per level.
const FOX := {
	"vig": {"name": "Vig", "title": "Studio lead", "native": "ship", "weak": "break", "resist": "review",
		"base": [62, 30, 11, 10, 9], "grow": [7.0, 2.6, 1.55, 1.45, 1.2], "color": Color("#f0843c"),
		"blurb": "Unhurried. Owns the deadline. Says \"don't touch it\" a lot, and means it.",
		"learn": [[1, "deploy"], [3, "stand_up"], [7, "release_train"], [12, "scope_freeze"], [17, "hard_launch"], [24, "gold_master"]]},
	"blitzo": {"name": "Blitzo", "title": "Bug hunter", "native": "break", "weak": "review", "resist": "test",
		"base": [66, 25, 13, 9, 12], "grow": [7.4, 2.2, 1.75, 1.3, 1.5], "color": Color("#e0483c"),
		"blurb": "Can't stand still. Owns the biggest stamp in the building and the tape to match.",
		"learn": [[1, "smash_stamp"], [4, "duct_tape"], [7, "fuzz_storm"], [11, "assert"], [16, "root_cause"], [23, "chaos_monkey"]]},
	"torque": {"name": "Torque", "title": "Lead QA", "native": "test", "weak": "ship", "resist": "review",
		"base": [58, 32, 10, 11, 11], "grow": [6.6, 2.8, 1.5, 1.5, 1.4], "color": Color("#aab3c0"),
		"blurb": "Ears like radar dishes. Reads the evidence before anyone stamps anything.",
		"learn": [[1, "assert"], [3, "verify"], [7, "smoke_test"], [12, "nitpick"], [17, "edge_case"], [24, "regression_suite"]]},
	"claude": {"name": "Claude", "title": "Builder", "native": "build", "weak": "test", "resist": "build",
		"base": [60, 34, 12, 9, 10], "grow": [6.8, 3.0, 1.65, 1.3, 1.3], "color": Color("#d07a44"),
		"blurb": "Fixes it in one line. Then fixes the line. Upgrades to Fable when the budget allows.",
		"learn": [[1, "hotfix_jab"], [4, "refactor"], [9, "diagnostic_sweep"], [13, "deploy"], [18, "monorepo_slam"], [25, "greenfield"]]},
	"draper": {"name": "Draper", "title": "Art director", "native": "review", "weak": "build", "resist": "ship",
		"base": [56, 31, 11, 10, 13], "grow": [6.4, 2.8, 1.6, 1.35, 1.6], "color": Color("#c9a06a"),
		"blurb": "Usually just a scarf passing the window. Has opinions about your kerning.",
		"learn": [[1, "nitpick"], [3, "tailor"], [8, "code_review"], [12, "smash_stamp"], [17, "blocking_comment"], [24, "audit"]]},
}

const ROLES := ["orchestrator", "builder", "reviewer", "playtester", "harness"]
const ROLE := {
	"orchestrator": {"name": "Orchestrator", "short": "ORCH", "boost": "ship", "color": Color("#ffc542"),
		"text": "Calls the plays. Rally and Stand Down; baton passes from the Orchestrator hit harder.",
		"skills": [[1, "rally"], [10, "stand_down"]]},
	"builder": {"name": "Builder", "short": "BLD", "boost": "build", "color": Color("#5fb3ff"),
		"text": "Keeps the crew standing. Patch heals one; Scaffold raises everyone's guard.",
		"skills": [[1, "patch"], [8, "scaffold"]]},
	"reviewer": {"name": "Reviewer", "short": "REV", "boost": "review", "color": Color("#c58cff"),
		"text": "Carries the scan. Scan is free once a turn; Flag lowers a target's defence. Crits more often.",
		"skills": [[1, "flag"], [14, "red_pen"]]},
	"playtester": {"name": "Playtester", "short": "PLY", "boost": "test", "color": Color("#7ee07a"),
		"text": "Breaks it on purpose. Repro sets up a sure crit; Bug Bash hits everything. Items work better.",
		"skills": [[1, "repro"], [6, "bug_bash"]]},
	"harness": {"name": "Harness", "short": "HRN", "boost": "", "color": Color("#3fe6ff"),
		"text": "Off the front line. Runs the hooks, feeds the crew SP every round and warns what's coming. Baton Pass swaps them in.",
		"skills": []},
}
const FRONT := ["orchestrator", "builder", "reviewer", "playtester"]
const ROLE_BOOST := 1.2
const REVIEWER_CRIT := 0.08
const PLAYTESTER_ITEM := 1.3

# ---------------------------------------------------------------- skills
## kind: attack | heal | buff | debuff | mark | revive. target: one | all | ally | allies | self.
## pow for attacks; heal is a fraction of max HP; buff/debuff: stat and turns.

const SKILL := {
	"poke": {"name": "Attack", "kind": "attack", "type": "none", "pow": 26, "sp": 0, "target": "one", "text": "A plain hit. Can crit."},
	"hotfix_jab": {"name": "Hotfix Jab", "kind": "attack", "type": "build", "pow": 46, "sp": 4, "target": "one", "text": "Build damage to one."},
	"refactor": {"name": "Refactor", "kind": "attack", "type": "build", "pow": 34, "sp": 9, "target": "all", "text": "Build damage to all."},
	"monorepo_slam": {"name": "Monorepo Slam", "kind": "attack", "type": "build", "pow": 92, "sp": 12, "target": "one", "text": "Heavy Build damage to one."},
	"greenfield": {"name": "Greenfield", "kind": "attack", "type": "build", "pow": 70, "sp": 20, "target": "all", "text": "Heavy Build damage to all."},
	"smash_stamp": {"name": "Smash Stamp", "kind": "attack", "type": "break", "pow": 46, "sp": 4, "target": "one", "text": "Break damage to one."},
	"fuzz_storm": {"name": "Fuzz Storm", "kind": "attack", "type": "break", "pow": 34, "sp": 9, "target": "all", "text": "Break damage to all."},
	"root_cause": {"name": "Root Cause", "kind": "attack", "type": "break", "pow": 92, "sp": 12, "target": "one", "text": "Heavy Break damage to one."},
	"chaos_monkey": {"name": "Chaos Monkey", "kind": "attack", "type": "break", "pow": 70, "sp": 20, "target": "all", "text": "Heavy Break damage to all."},
	"nitpick": {"name": "Nitpick", "kind": "attack", "type": "review", "pow": 46, "sp": 4, "target": "one", "text": "Review damage to one."},
	"code_review": {"name": "Code Review", "kind": "attack", "type": "review", "pow": 34, "sp": 9, "target": "all", "text": "Review damage to all."},
	"blocking_comment": {"name": "Blocking Comment", "kind": "attack", "type": "review", "pow": 92, "sp": 12, "target": "one", "text": "Heavy Review damage to one."},
	"audit": {"name": "Audit", "kind": "attack", "type": "review", "pow": 70, "sp": 20, "target": "all", "text": "Heavy Review damage to all."},
	"assert": {"name": "Assert", "kind": "attack", "type": "test", "pow": 46, "sp": 4, "target": "one", "text": "Test damage to one."},
	"smoke_test": {"name": "Smoke Test", "kind": "attack", "type": "test", "pow": 34, "sp": 9, "target": "all", "text": "Test damage to all."},
	"edge_case": {"name": "Edge Case", "kind": "attack", "type": "test", "pow": 92, "sp": 12, "target": "one", "text": "Heavy Test damage to one."},
	"regression_suite": {"name": "Regression Suite", "kind": "attack", "type": "test", "pow": 70, "sp": 20, "target": "all", "text": "Heavy Test damage to all."},
	"deploy": {"name": "Deploy", "kind": "attack", "type": "ship", "pow": 46, "sp": 4, "target": "one", "text": "Ship damage to one."},
	"release_train": {"name": "Release Train", "kind": "attack", "type": "ship", "pow": 34, "sp": 9, "target": "all", "text": "Ship damage to all."},
	"hard_launch": {"name": "Hard Launch", "kind": "attack", "type": "ship", "pow": 92, "sp": 12, "target": "one", "text": "Heavy Ship damage to one."},
	"gold_master": {"name": "Gold Master", "kind": "attack", "type": "ship", "pow": 70, "sp": 20, "target": "all", "text": "Heavy Ship damage to all."},
	"duct_tape": {"name": "Duct Tape", "kind": "heal", "heal": 0.4, "sp": 5, "target": "ally", "text": "Restores 40% HP to one."},
	"stand_up": {"name": "Stand-up", "kind": "heal", "heal": 0.25, "sp": 9, "target": "allies", "text": "Restores 25% HP to the crew."},
	"diagnostic_sweep": {"name": "Diagnostic Sweep", "kind": "heal", "heal": 0.45, "sp": 16, "target": "allies", "text": "Restores 45% HP to the crew."},
	"verify": {"name": "Verify", "kind": "buff", "stat": "def", "turns": 3, "sp": 5, "target": "ally", "heal": 0.2, "text": "One ally: +defence and 20% HP."},
	"tailor": {"name": "Tailor", "kind": "buff", "stat": "atk", "turns": 3, "sp": 5, "target": "ally", "text": "One ally hits harder for 3 turns."},
	"scope_freeze": {"name": "Scope Freeze", "kind": "debuff", "stat": "atk", "turns": 3, "sp": 10, "target": "all", "text": "Every enemy hits softer for 3 turns."},
	"rally": {"name": "Rally", "kind": "buff", "stat": "atk", "turns": 3, "sp": 10, "target": "allies", "text": "The crew hits harder for 3 turns."},
	"stand_down": {"name": "Stand Down", "kind": "buff", "stat": "def", "turns": 3, "sp": 10, "target": "allies", "text": "The crew takes less for 3 turns."},
	"patch": {"name": "Patch", "kind": "heal", "heal": 0.5, "sp": 6, "target": "ally", "text": "Restores 50% HP to one."},
	"scaffold": {"name": "Scaffold", "kind": "buff", "stat": "def", "turns": 3, "sp": 9, "target": "allies", "text": "The crew takes less for 3 turns."},
	"flag": {"name": "Flag", "kind": "debuff", "stat": "def", "turns": 3, "sp": 6, "target": "one", "text": "One enemy takes more for 3 turns."},
	"red_pen": {"name": "Red Pen", "kind": "debuff", "stat": "def", "turns": 3, "sp": 12, "target": "all", "text": "Every enemy takes more for 3 turns."},
	"repro": {"name": "Repro", "kind": "mark", "sp": 5, "target": "one", "text": "The next hit on this enemy is a sure crit."},
	"bug_bash": {"name": "Bug Bash", "kind": "attack", "type": "test", "pow": 30, "sp": 8, "target": "all", "text": "Test damage to all."},
	# Enemy moves.
	"spam": {"name": "Spam", "kind": "attack", "type": "none", "pow": 22, "sp": 0, "target": "all"},
	"slop": {"name": "Slop", "kind": "attack", "type": "none", "pow": 34, "sp": 0, "target": "one"},
	"e_build": {"name": "Bloat", "kind": "attack", "type": "build", "pow": 40, "sp": 0, "target": "one"},
	"e_break": {"name": "Crash", "kind": "attack", "type": "break", "pow": 40, "sp": 0, "target": "one"},
	"e_review": {"name": "Gaslight", "kind": "attack", "type": "review", "pow": 40, "sp": 0, "target": "one"},
	"e_test": {"name": "Flake", "kind": "attack", "type": "test", "pow": 40, "sp": 0, "target": "one"},
	"e_ship": {"name": "Push to Prod", "kind": "attack", "type": "ship", "pow": 40, "sp": 0, "target": "one"},
	"e_build_all": {"name": "Feature Creep", "kind": "attack", "type": "build", "pow": 24, "sp": 0, "target": "all"},
	"e_break_all": {"name": "Outage", "kind": "attack", "type": "break", "pow": 24, "sp": 0, "target": "all"},
	"e_review_all": {"name": "Hallucination", "kind": "attack", "type": "review", "pow": 24, "sp": 0, "target": "all"},
	"e_test_all": {"name": "Flaky Suite", "kind": "attack", "type": "test", "pow": 24, "sp": 0, "target": "all"},
	"e_ship_all": {"name": "Silent Release", "kind": "attack", "type": "ship", "pow": 24, "sp": 0, "target": "all"},
	"e_guard": {"name": "Lock the Branch", "kind": "buff", "stat": "def", "turns": 3, "sp": 0, "target": "self"},
	"e_hype": {"name": "Hype Cycle", "kind": "buff", "stat": "atk", "turns": 3, "sp": 0, "target": "allies"},
	"e_drain": {"name": "Drink Context", "kind": "drain", "pow": 16, "sp": 0, "target": "one"},
	"cut_hook": {"name": "Cut the Hook", "kind": "cut", "sp": 0, "target": "none"},
	"big_ship": {"name": "Ship Without Review", "kind": "attack", "type": "ship", "pow": 55, "sp": 0, "target": "all", "charge": true},
	"big_break": {"name": "Rewrite History", "kind": "attack", "type": "break", "pow": 55, "sp": 0, "target": "all", "charge": true},
	"big_review": {"name": "Confident Answer", "kind": "attack", "type": "review", "pow": 55, "sp": 0, "target": "all", "charge": true},
	"big_test": {"name": "Delete the Tests", "kind": "attack", "type": "test", "pow": 55, "sp": 0, "target": "all", "charge": true},
	"big_build": {"name": "Rebuild Everything", "kind": "attack", "type": "build", "pow": 55, "sp": 0, "target": "all", "charge": true},
	"close_loop": {"name": "Close the Loop", "kind": "attack", "type": "none", "pow": 80, "sp": 0, "target": "all", "charge": true},
}

## Two-fox moves. Both must be on the front line, their bond at `rank` or better; each pays `sp`.
## The hit uses whichever of its two types hurts each target more. Rank 5 adds 40% power.
const DUAL := {
	"blitzo|vig": {"name": "Ship-n-Smash", "kind": "attack", "types": ["ship", "break"], "pow": 120, "target": "one", "sp": 8, "rank": 2,
		"line": "Vig: Ship it. Blitzo: Smash it first."},
	"torque|vig": {"name": "Release Gate", "kind": "attack", "types": ["ship", "test"], "pow": 70, "target": "all", "sp": 9, "rank": 2,
		"line": "Torque: Gate's green. Vig: Then we go."},
	"claude|vig": {"name": "Ship of Theseus", "kind": "attack", "types": ["ship", "build"], "pow": 125, "target": "one", "sp": 8, "rank": 2,
		"line": "Claude: Every plank replaced. Vig: Still our ship."},
	"draper|vig": {"name": "Launch Party", "kind": "rally", "heal": 0.35, "stat": "atk", "turns": 3, "target": "allies", "sp": 8, "rank": 2,
		"line": "Draper: Dress code is victory. Vig: Everyone up."},
	"blitzo|torque": {"name": "Bug Hunt", "kind": "attack", "types": ["break", "test"], "pow": 72, "target": "all", "sp": 9, "rank": 2,
		"line": "Torque: Found it. Blitzo: Stamped it."},
	"blitzo|claude": {"name": "Break-Fix", "kind": "attack", "types": ["break", "build"], "pow": 125, "target": "one", "sp": 8, "rank": 2,
		"line": "Blitzo: Break it! Claude: Fixed it. Properly this time."},
	"blitzo|draper": {"name": "Teardown", "kind": "attack", "types": ["break", "review"], "pow": 66, "target": "all", "sp": 9, "rank": 2, "debuff": "def",
		"line": "Draper: The seams are weak. Blitzo: Not anymore, they're gone."},
	"claude|torque": {"name": "Red-Green-Refactor", "kind": "attack", "types": ["test", "build"], "pow": 72, "target": "all", "sp": 9, "rank": 2,
		"line": "Torque: Red. Claude: Green. Both: Refactor."},
	"draper|torque": {"name": "Second Opinion", "kind": "attack", "types": ["review", "test"], "pow": 118, "target": "one", "sp": 8, "rank": 2, "scan_all": true,
		"line": "Draper: I have notes. Torque: So do I."},
	"claude|draper": {"name": "Fitting", "kind": "attack", "types": ["build", "review"], "pow": 64, "target": "all", "sp": 9, "rank": 2, "buff": "def",
		"line": "Draper: Hold still. Claude: Measure twice, build once."},
}
const BOND_POINTS := [0, 2, 5, 9, 14, 20]   # points for rank 0..5
const BOND_MAX := 5

# ---------------------------------------------------------------- items

const ITEM := {
	"coffee": {"name": "Coffee", "kind": "heal", "heal": 0.4, "target": "ally", "price": 30, "text": "40% HP to one."},
	"energy": {"name": "Energy Drink", "kind": "sp", "sp": 18, "target": "ally", "price": 45, "text": "18 SP to one."},
	"snack": {"name": "Team Snacks", "kind": "heal", "heal": 0.3, "target": "allies", "price": 70, "text": "30% HP to the crew."},
	"duck": {"name": "Rubber Duck", "kind": "revive", "heal": 0.5, "target": "fallen", "price": 90, "text": "Revives one at 50% HP."},
}
const START_ITEMS := {"coffee": 3, "energy": 2, "snack": 1, "duck": 1}

# ---------------------------------------------------------------- the base (studio upgrades)

const BASE := {
	"server": {"name": "Server Closet", "costs": [120, 260, 480], "text": ["+2 SP to each fox at the start of a fight", "+4 SP", "+7 SP"]},
	"lab": {"name": "Test Lab", "costs": [140, 300, 540], "text": ["+6% damage on weakness hits", "+12%", "+20%"]},
	"kitchen": {"name": "Break Room", "costs": [100, 240, 440], "text": ["+5% max HP for the crew", "+10%", "+16%"]},
	"wall": {"name": "Review Wall", "costs": [130, 280, 500], "text": ["Scan also shows enemy HP numbers", "+3% crit", "+6% crit"]},
	"dock": {"name": "Shipping Dock", "costs": [160, 340, 600], "text": ["SHIP IT hits 15% harder", "+30%", "+50%"]},
}

# ---------------------------------------------------------------- enemies
## model: a delivered GLB key (stage.gd builds them), or a greybox shape. aff: type -> weak|resist|null|absorb.
## lv is set by the encounter; stats grow with it. moves: [skill, weight].

const ENEMY := {
	"tick": {"name": "Ticket Tick", "model": "tick", "hp": 34, "atk": 9, "def": 8, "agi": 12, "aff": {"break": "weak", "review": "resist"},
		"moves": [["slop", 3], ["e_test", 1]], "xp": 9, "cash": 10},
	"leech": {"name": "Context Leech", "model": "leech", "hp": 44, "atk": 9, "def": 9, "agi": 8, "aff": {"review": "weak", "build": "resist"},
		"moves": [["e_drain", 2], ["slop", 2]], "xp": 11, "cash": 12},
	"brute": {"name": "Backlog Brute", "model": "brute", "hp": 70, "atk": 12, "def": 12, "agi": 5, "aff": {"ship": "weak", "break": "resist"},
		"moves": [["slop", 2], ["e_break", 2], ["spam", 1]], "xp": 18, "cash": 18},
	"flaky": {"name": "Flaky Test", "model": "grey:flaky", "hp": 38, "atk": 10, "def": 8, "agi": 14, "aff": {"test": "weak", "ship": "resist"},
		"moves": [["e_test", 3], ["slop", 1]], "xp": 10, "cash": 11},
	"lint": {"name": "Lint Gremlin", "model": "grey:lint", "hp": 36, "atk": 10, "def": 9, "agi": 13, "aff": {"build": "weak", "review": "null"},
		"moves": [["e_review", 2], ["slop", 2]], "xp": 10, "cash": 11},
	"stamp": {"name": "Auto-Approve", "model": "grey:stamp", "hp": 48, "atk": 11, "def": 10, "agi": 9, "aff": {"review": "weak", "ship": "absorb"},
		"moves": [["e_ship", 2], ["e_guard", 1], ["slop", 1]], "xp": 13, "cash": 14},
	"halluc": {"name": "Hallucinoid", "model": "grey:halluc", "hp": 46, "atk": 12, "def": 9, "agi": 12, "aff": {"test": "weak", "review": "resist"},
		"moves": [["e_review", 3], ["e_review_all", 1]], "xp": 14, "cash": 15},
	"citation": {"name": "Fake Citation", "model": "grey:citation", "hp": 40, "atk": 11, "def": 11, "agi": 10, "aff": {"review": "weak", "test": "resist"},
		"moves": [["e_review", 2], ["e_guard", 1], ["slop", 1]], "xp": 13, "cash": 14},
	"vanity": {"name": "Vanity Metric", "model": "grey:vanity", "hp": 52, "atk": 12, "def": 10, "agi": 11, "aff": {"test": "weak", "build": "null"},
		"moves": [["e_hype", 1], ["e_build", 2], ["slop", 1]], "xp": 15, "cash": 17},
	"darkpat": {"name": "Dark Pattern", "model": "grey:darkpat", "hp": 50, "atk": 13, "def": 10, "agi": 13, "aff": {"review": "weak", "break": "resist"},
		"moves": [["e_break", 2], ["e_drain", 1], ["slop", 1]], "xp": 16, "cash": 18},
	"conflict": {"name": "Merge Conflict", "model": "grey:conflict", "hp": 60, "atk": 13, "def": 12, "agi": 9, "aff": {"build": "weak", "break": "absorb"},
		"moves": [["e_break", 2], ["e_build", 1], ["spam", 1]], "xp": 17, "cash": 19},
	"orphan": {"name": "Orphan Commit", "model": "grey:orphan", "hp": 44, "atk": 12, "def": 10, "agi": 15, "aff": {"ship": "weak", "test": "resist"},
		"moves": [["e_test", 2], ["slop", 2]], "xp": 15, "cash": 16},
	"rogue": {"name": "Rogue Agent", "model": "grey:rogue", "hp": 62, "atk": 14, "def": 12, "agi": 12, "aff": {"test": "weak", "ship": "resist", "build": "resist"},
		"moves": [["e_ship", 2], ["e_build", 1], ["e_ship_all", 1]], "xp": 19, "cash": 21},
	"loopling": {"name": "Infinite Loop", "model": "grey:loop", "hp": 58, "atk": 13, "def": 13, "agi": 11, "aff": {"break": "weak", "review": "resist"},
		"moves": [["e_test", 1], ["e_build", 1], ["e_review", 1], ["spam", 1]], "xp": 18, "cash": 20},
	# Mid-bosses: the morning's incidents, come back worse.
	"false_green": {"name": "False Green", "model": "falsegreen", "hp": 260, "atk": 14, "def": 12, "agi": 10, "boss": true, "down_hits": 3,
		"aff": {"test": "weak", "review": "weak", "ship": "absorb"}, "moves": [["e_ship", 3], ["e_guard", 1], ["e_ship_all", 1]], "xp": 70, "cash": 90},
	"hydra": {"name": "Drift Hydra", "model": "hydra", "hp": 520, "atk": 16, "def": 13, "agi": 9, "boss": true, "down_hits": 3,
		"aff": {"review": "weak", "build": "resist", "break": "resist"}, "moves": [["e_build", 2], ["e_review_all", 1], ["e_drain", 1]], "xp": 120, "cash": 140},
	"creep": {"name": "Scope Creep", "model": "creep", "hp": 680, "atk": 18, "def": 15, "agi": 8, "boss": true, "down_hits": 3,
		"aff": {"ship": "weak", "build": "absorb", "review": "resist"}, "moves": [["e_build_all", 2], ["e_hype", 1], ["e_build", 2]], "xp": 170, "cash": 190},
	"wyrm": {"name": "Rebase Wyrm", "model": "grey:wyrm", "hp": 560, "atk": 20, "def": 17, "agi": 11, "boss": true, "down_hits": 3,
		"aff": {"build": "weak", "break": "null"}, "moves": [["e_break", 2], ["e_break_all", 1], ["e_guard", 1]], "xp": 230, "cash": 250},
	"shadow_fable": {"name": "Fable (Unsupervised)", "model": "fable", "hp": 860, "atk": 22, "def": 18, "agi": 14, "boss": true, "down_hits": 3,
		"aff": {"test": "weak", "build": "absorb", "review": "resist"}, "moves": [["e_build", 2], ["e_build_all", 1], ["e_test", 1], ["e_hype", 1]], "xp": 300, "cash": 320},
	# The rival crew: five pairs. "phase" moves come in when they drop below half.
	"greenlight": {"name": "Greenlight", "model": "grey:greenlight", "hp": 330, "atk": 15, "def": 12, "agi": 12, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"test": "weak", "ship": "absorb"}, "moves": [["e_ship", 2], ["e_ship_all", 1], ["cut_hook", 1]], "big": "big_ship", "xp": 110, "cash": 120},
	"rubberstamp": {"name": "Rubberstamp", "model": "grey:rubberstamp", "hp": 360, "atk": 14, "def": 14, "agi": 9, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"review": "weak", "break": "resist"}, "moves": [["e_review", 2], ["e_guard", 1], ["e_hype", 1]], "xp": 110, "cash": 120},
	"confidence": {"name": "Confidence", "model": "grey:confidence", "hp": 620, "atk": 17, "def": 14, "agi": 13, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"test": "weak", "review": "resist"}, "moves": [["e_review", 2], ["e_review_all", 1], ["cut_hook", 1]], "big": "big_review", "xp": 170, "cash": 170},
	"citation_needed": {"name": "Citation", "model": "grey:citation_needed", "hp": 580, "atk": 16, "def": 16, "agi": 10, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"review": "weak", "test": "resist"}, "moves": [["e_test", 2], ["e_guard", 1], ["e_drain", 1]], "xp": 170, "cash": 170},
	"metric": {"name": "Metric", "model": "grey:metric", "hp": 780, "atk": 19, "def": 16, "agi": 14, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"review": "weak", "build": "null"}, "moves": [["e_build", 2], ["e_hype", 1], ["cut_hook", 1]], "big": "big_build", "xp": 230, "cash": 230},
	"maximus": {"name": "Maximus", "model": "grey:maximus", "hp": 840, "atk": 20, "def": 17, "agi": 9, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"test": "weak", "break": "resist"}, "moves": [["e_build_all", 1], ["e_break", 2], ["e_guard", 1]], "xp": 230, "cash": 230},
	"forcepush": {"name": "Forcepush", "model": "grey:forcepush", "hp": 800, "atk": 22, "def": 18, "agi": 15, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"review": "weak", "ship": "resist"}, "moves": [["e_break", 2], ["e_break_all", 1], ["cut_hook", 1]], "big": "big_break", "xp": 300, "cash": 300},
	"squash": {"name": "Squash", "model": "grey:squash", "hp": 860, "atk": 21, "def": 20, "agi": 10, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"build": "weak", "break": "absorb"}, "moves": [["e_test", 2], ["e_guard", 1], ["e_drain", 1]], "xp": 300, "cash": 300},
	"autopilot": {"name": "Autopilot", "model": "grey:autopilot", "hp": 960, "atk": 24, "def": 20, "agi": 16, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"test": "weak", "review": "weak", "ship": "resist", "build": "resist"}, "moves": [["e_ship", 2], ["e_ship_all", 1], ["cut_hook", 1], ["e_hype", 1]], "big": "close_loop", "xp": 420, "cash": 400},
	"loop": {"name": "The Loop", "model": "grey:theloop", "hp": 1020, "atk": 23, "def": 22, "agi": 11, "boss": true, "down_hits": 3, "villain": true,
		"aff": {"break": "weak", "ship": "weak", "review": "resist", "test": "resist"}, "moves": [["e_review_all", 1], ["e_build", 2], ["e_drain", 1], ["e_guard", 1]], "big": "big_test", "xp": 420, "cash": 400},
}

## Greybox looks for enemies without delivered models: body shape, colour, eye colour, height.
const GREY := {
	"flaky": ["blob", Color("#7ee07a"), Color("#1c2a18"), 1.1], "lint": ["spiky", Color("#c58cff"), Color("#fff3a0"), 1.0],
	"stamp": ["block", Color("#4fd18a"), Color("#ffffff"), 1.1], "halluc": ["orb", Color("#c58cff"), Color("#5ff0ff"), 1.2],
	"citation": ["page", Color("#efe6c8"), Color("#ff6a5c"), 1.1], "vanity": ["bar", Color("#ffc542"), Color("#3a2410"), 1.3],
	"darkpat": ["spiky", Color("#3a2a4a"), Color("#ff3aa0"), 1.1], "conflict": ["split", Color("#ff6a4a"), Color("#5fb3ff"), 1.2],
	"orphan": ["orb", Color("#8f9aa8"), Color("#ffc542"), 0.8], "rogue": ["robot", Color("#5a6472"), Color("#ff3a3a"), 1.6],
	"loop": ["ring", Color("#5fb3ff"), Color("#ffffff"), 1.2], "wyrm": ["serpent", Color("#7a4ad0"), Color("#ffc542"), 2.4],
	"greenlight": ["villain", Color("#3fd97f"), Color("#eaffef"), 2.0], "rubberstamp": ["villain_block", Color("#3a7a54"), Color("#ffe27a"), 1.9],
	"confidence": ["villain", Color("#b07aff"), Color("#ffffff"), 2.05], "citation_needed": ["villain_block", Color("#efe6c8"), Color("#ff4a4a"), 1.95],
	"metric": ["villain", Color("#ffc542"), Color("#1a1206"), 2.1], "maximus": ["villain_block", Color("#ff8a3a"), Color("#fff6d0"), 2.2],
	"forcepush": ["villain", Color("#ff4a6a"), Color("#ffffff"), 2.1], "squash": ["villain_block", Color("#7a3a8a"), Color("#ffe27a"), 2.0],
	"autopilot": ["villain", Color("#e9eef7"), Color("#3fe6ff"), 2.3], "theloop": ["villain_ring", Color("#1e2a3e"), Color("#3fe6ff"), 2.3],
}

# ---------------------------------------------------------------- hooks
const HOOKS := {
	"lint": {"name": "Lint Hook", "text": "Every enemy's weaknesses show after the first hit lands on it."},
	"guard": {"name": "Guard Hook", "text": "Once a fight, a fox who would drop holds on at 1 HP."},
	"budget": {"name": "Budget Hook", "text": "+3 SP to the front line every round."},
}

# ---------------------------------------------------------------- the five arcs

const ARCS := [
	{"id": "approval", "set": "pipeline", "title": "The Approval Pipeline", "pair": ["greenlight", "rubberstamp"], "pair_name": "The Approvers",
		"field": "A CI farm where every light is green and nothing has run.", "tint": Color("#163322"), "accent": Color("#3fd97f"),
		"lv": [2, 7], "pool": [["tick", "flaky"], ["tick", "tick", "lint"], ["stamp", "flaky"], ["lint", "lint"], ["stamp", "tick", "flaky"], ["brute"]],
		"mid": ["false_green"], "boss_lv": 8, "mid_lv": 6,
		"hooks": ["lint", "guard", "budget"]},
	{"id": "archive", "set": "archive", "title": "The Confident Archive", "pair": ["confidence", "citation_needed"], "pair_name": "The Narrators",
		"field": "A library of documentation nobody wrote, quoting itself in a circle.", "tint": Color("#24183a"), "accent": Color("#c58cff"),
		"lv": [8, 13], "pool": [["halluc", "citation"], ["leech", "halluc"], ["citation", "citation", "lint"], ["halluc", "leech", "tick"], ["stamp", "halluc"], ["leech", "leech"]],
		"mid": ["hydra"], "boss_lv": 14, "mid_lv": 12,
		"hooks": ["budget", "lint", "guard"]},
	{"id": "dashboard", "set": "dashboard", "title": "The Engagement Dashboard", "pair": ["metric", "maximus"], "pair_name": "The Optimizers",
		"field": "Every number goes up. None of them mean anything.", "tint": Color("#33250c"), "accent": Color("#ffc542"),
		"lv": [14, 19], "pool": [["vanity", "darkpat"], ["vanity", "vanity", "tick"], ["darkpat", "leech"], ["brute", "vanity"], ["darkpat", "halluc"], ["vanity", "flaky", "lint"]],
		"mid": ["creep"], "boss_lv": 20, "mid_lv": 18,
		"hooks": ["guard", "budget", "lint"]},
	{"id": "history", "set": "history", "title": "The Rewritten History", "pair": ["forcepush", "squash"], "pair_name": "The Rewriters",
		"field": "A cave of git history where the human's commits keep disappearing.", "tint": Color("#2a0f1c"), "accent": Color("#ff4a6a"),
		"lv": [20, 25], "pool": [["conflict", "orphan"], ["orphan", "orphan", "tick"], ["conflict", "brute"], ["darkpat", "orphan"], ["conflict", "conflict"], ["orphan", "leech", "flaky"]],
		"mid": ["wyrm"], "boss_lv": 26, "mid_lv": 24,
		"hooks": ["lint", "budget", "guard"]},
	{"id": "foundry", "set": "foundry", "title": "The Zero-Touch Foundry", "pair": ["autopilot", "loop"], "pair_name": "The Closers",
		"field": "A factory built to make the perfect game with nobody at the controls.", "tint": Color("#0d1a26"), "accent": Color("#3fe6ff"),
		"lv": [26, 31], "pool": [["rogue", "loopling"], ["rogue", "conflict"], ["loopling", "loopling", "orphan"], ["rogue", "darkpat"], ["halluc", "loopling", "vanity"], ["rogue", "rogue"]],
		"mid": ["shadow_fable"], "boss_lv": 32, "mid_lv": 30,
		"hooks": ["guard", "lint", "budget"]},
]
const DAYS_BETWEEN := 3
const SLOTS := ["Daytime", "Evening"]

# ---------------------------------------------------------------- studio-day activities
## Each takes one time slot. "pair": pick two foxes; "one": pick one fox.
const ACTIVITY := {
	"lunch": {"name": "Lunch run", "pick": "pair", "bond": 3, "text": "Two foxes grab food. +3 bond. Costs 20 budget.", "cost": 20},
	"review_session": {"name": "Review session", "pick": "pair", "bond": 2, "xp": 30, "text": "Two foxes go through a PR together. +2 bond, +30 XP each."},
	"arcade": {"name": "Arcade night", "pick": "pair", "bond": 4, "evening": true, "text": "Evening only. +4 bond. Costs 40 budget.", "cost": 40},
	"train": {"name": "Training sim", "pick": "one", "xp": 90, "text": "One fox runs drills. +90 XP."},
	"crunch": {"name": "Crunch", "pick": "none", "cash": 160, "text": "Everyone works late. +160 budget, but the crew starts the next arc tired (-20% HP) unless someone rests."},
	"rest": {"name": "Rest day", "pick": "none", "text": "Everyone recharges. Clears tiredness; +1 bond to every pair."},
	"build_base": {"name": "Upgrade the studio", "pick": "base", "text": "Spend budget on the base. Upgrades last the whole campaign."},
	"shop": {"name": "Supply run", "pick": "shop", "free": true, "text": "Buy items. Doesn't use up the time slot."},
	"spar": {"name": "Night shift sparring", "pick": "spar", "evening": true, "text": "Evening only. A practice fight for XP and budget."},
}
